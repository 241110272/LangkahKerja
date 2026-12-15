import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:langkah_kerja/models/account.dart';
import 'package:langkah_kerja/models/job.dart';
import 'package:langkah_kerja/models/user_data.dart';
import 'package:langkah_kerja/services/auth.dart';
import 'package:langkah_kerja/services/job_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/services/pdf_documents.dart';
import 'package:langkah_kerja/services/persistence.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(SharedPreferences, LocalDatabase, JobStore, AuthController)>
  open() async {
    final prefs = await SharedPreferences.getInstance();
    final db = await LocalDatabase.open(
      prefs,
      persistence: AppPersistence(prefs),
    );
    final store = JobStore(prefs, db);
    final auth = AuthController(db, store);
    return (prefs, db, store, auth);
  }

  test('registrasi, login, hash kata sandi, dan email unik', () async {
    final (prefs, db, _, auth) = await open();
    expect(db.users.length, 2);
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    expect(auth.user?.role, UserRole.seeker);
    await auth.signOut();
    await expectLater(
      auth.signIn(LocalDatabase.demoSeekerEmail, 'salah'),
      throwsA(isA<AuthException>()),
    );
    await auth.register(
      name: 'Nadia Putri',
      email: 'Nadia@Example.com',
      password: 'rahasia123',
      role: UserRole.seeker,
    );
    expect(auth.user?.email, 'nadia@example.com');
    final persisted = prefs.getString(AppPersistence.stateKey) ?? '';
    expect(persisted, isNot(contains('rahasia123')));
    expect(persisted, contains('"hash"'));
    await auth.signOut();
    await expectLater(
      auth.register(
        name: 'Duplikat',
        email: 'nadia@example.com',
        password: 'rahasia123',
        role: UserRole.employer,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'perusahaan demo punya 10 lowongan dan pelamar nyata Alya Putri',
    () async {
      final (_, db, store, auth) = await open();
      await auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      expect(store.employerJobs.length, 10);
      expect(store.employerJobs.values.every((job) => job.applyInApp), isTrue);
      expect(
        store.employerJobs.values.every(
          (job) => job.company == 'Ruang Digital',
        ),
        isTrue,
      );
      expect(store.employerApplicants.length, 1);
      expect(store.employerApplicants.single['candidateName'], 'Alya Putri');
      expect(
        db
            .userById(
              store.employerApplicants.single['applicantUserId'] as String,
            )
            ?.email,
        LocalDatabase.demoSeekerEmail,
      );
      expect(store.jobs.length, 10);

      await auth.signOut();
      await auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      expect(
        store.applications['sample-employer-mobile'],
        ApplicationStatus.interview,
      );
      expect(
        store.applicantRecordFor('sample-employer-mobile')?['status'],
        'Wawancara',
      );
    },
  );

  test(
    'data tiap akun terpisah dan lowongan perusahaan tampil ke pencari kerja',
    () async {
      final (_, _, store, auth) = await open();
      await auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      await store.toggleSave(store.jobs.first);
      await store.saveProfile(
        newName: 'Alya',
        newPhone: '0812',
        newAddress: 'Jakarta',
        newSkills: 'Figma',
        newLocation: 'Bandung',
        newSummary: 'Ringkasan',
        newEducation: 'S1',
        newWorkHistory: [
          {
            'role': 'Developer',
            'company': 'Studio',
            'period': '2022',
            'description': 'Kerja',
          },
        ],
      );
      final savedId = store.jobs.first.id;
      await auth.signOut();
      await auth.register(
        name: 'Pencari Baru',
        email: 'baru@example.com',
        password: 'password123',
        role: UserRole.seeker,
      );
      expect(store.saved, isEmpty);
      expect(store.workHistory, isEmpty);
      await auth.signOut();

      await auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      const employerJob = Job(
        id: 'emp-flutter-lead',
        title: 'Lead Flutter Developer',
        company: 'Nusantara Digital',
        location: 'Bandung',
        remote: true,
        description: 'Membangun aplikasi mobile',
        url: 'https://nusantara.id/career',
        salary: 'Rp 18.000.000',
      );
      await store.postEmployerJob(employerJob);
      expect(store.employerJobs.length, 11);
      await auth.signOut();

      await auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      expect(store.saved[savedId], isNotNull);
      expect(store.workHistory.single['role'], 'Developer');
      expect(store.jobs.any((job) => job.id == employerJob.id), isTrue);
    },
  );

  test('alur lamaran nyata dan sinkronisasi status ke pelamar', () async {
    final (_, db, store, auth) = await open();
    await auth.register(
      name: 'PT Uji Karya',
      email: 'hr@ujikarya.id',
      password: 'password123',
      role: UserRole.employer,
    );
    const job = Job(
      id: 'job-in-app-test',
      title: 'Product Designer',
      company: 'PT Uji Karya',
      location: 'Jakarta',
      description: 'Mendesain produk digital.',
      url: '',
      applyInApp: true,
      source: 'Perusahaan di LangkahKerja',
    );
    await store.postEmployerJob(job);
    await auth.signOut();

    await auth.register(
      name: 'Budi Pelamar',
      email: 'budi@example.com',
      password: 'password123',
      role: UserRole.seeker,
    );
    expect(
      await store.applyToEmployerJob(
        job,
        phone: '08123456789',
        message: 'Halo',
      ),
      isTrue,
    );
    expect(store.applications[job.id], ApplicationStatus.applied);
    expect(store.applicantRecordFor(job.id)?['candidateName'], 'Budi Pelamar');
    expect(
      db.applicantForJob(job.id, auth.user!.id)?['candidatePhone'],
      '08123456789',
    );
    await auth.signOut();

    await auth.signIn('hr@ujikarya.id', 'password123');
    final applicant = store.employerApplicants.firstWhere(
      (item) => item['jobId'] == job.id,
    );
    expect(applicant['candidateEmail'], 'budi@example.com');
    expect(applicant['applicantUserId'], isNotNull);
    await store.updateApplicantStatus(applicant['id'] as String, 'Wawancara');
    await auth.signOut();

    await auth.signIn('budi@example.com', 'password123');
    expect(store.applications[job.id], ApplicationStatus.interview);
    expect(store.timeline[job.id]?.first.status, ApplicationStatus.interview);
  });

  test('pencarian dan preferensi bekerja pada lowongan lokal', () async {
    final (_, _, store, auth) = await open();
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    expect(
      store.search('flutter').map((job) => job.id),
      contains('sample-employer-mobile'),
    );
    expect(store.search('', remote: true).length, 3);
    await store.saveProfile(
      newName: 'Alya',
      newPhone: '',
      newAddress: '',
      newSkills: 'Figma',
      newLocation: 'Bandung',
      newSummary: '',
      newEducation: '',
      newWorkHistory: const [],
    );
    expect(store.search('', matching: true).single.id, 'ruangdigital-designer');
    expect(store.search('flutter', remote: true), isEmpty);
  });

  test(
    'profil, riwayat pekerjaan, foto, dan cadangan dapat dipulihkan',
    () async {
      final (prefs, _, store, auth) = await open();
      await auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      await store.saveProfile(
        newName: 'Alya Putri',
        newPhone: '0812999',
        newAddress: 'Bandung',
        newSkills: 'Flutter, Figma',
        newLocation: 'Bandung',
        newSummary: 'Ringkasan profil',
        newEducation: 'S1 Informatika',
        newWorkHistory: [
          {
            'role': 'Mobile Developer',
            'company': 'Studio',
            'period': '2022–2024',
            'description': 'Flutter',
          },
        ],
      );
      await store.saveProfilePhoto('ZmFrZQ==');
      await store.saveSearch(
        const SavedSearch(name: 'Bandung', query: 'flutter'),
      );
      final backup = store.exportBackup();
      expect(backup, contains('Mobile Developer'));

      final db2 = await LocalDatabase.open(
        prefs,
        persistence: AppPersistence(prefs),
      );
      final restored = JobStore(prefs, db2);
      final auth2 = AuthController(db2, restored);
      await auth2.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      expect(restored.phone, '0812999');
      expect(restored.workHistory.single['role'], 'Mobile Developer');
      expect(restored.profilePhoto, 'ZmFrZQ==');
      expect(restored.savedSearches.single.name, 'Bandung');

      final db3 = await LocalDatabase.open(
        prefs,
        persistence: AppPersistence(prefs),
      );
      final imported = JobStore(prefs, db3);
      final auth3 = AuthController(db3, imported);
      await auth3.signIn('pelamar@langkahkerja.id', 'demo1234');
      await imported.saveProfile(
        newName: 'Sementara',
        newPhone: '',
        newAddress: '',
        newSkills: '',
        newLocation: '',
        newSummary: '',
        newEducation: '',
        newWorkHistory: const [],
      );
      await imported.importBackup(backup);
      expect(imported.name, 'Alya Putri');
      expect(imported.workHistory.single['role'], 'Mobile Developer');
    },
  );

  test(
    'cadangan rusak ditolak dan pencarian terlalu panjang ditolak',
    () async {
      final (_, _, store, auth) = await open();
      await auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      final before = store.exportBackup();
      await expectLater(
        store.importBackup(
          '{"app":"LangkahKerja","schema":2,"saved":[{"slug":"bad"}]}',
        ),
        throwsFormatException,
      );
      expect(
        store.exportBackup().split('exportedAt').first,
        before.split('exportedAt').first,
      );
      await expectLater(
        store.saveSearch(
          SavedSearch(name: 'Uji', query: List.filled(251, 'x').join()),
        ),
        throwsFormatException,
      );
    },
  );

  test('hapus data akun mengosongkan data tanpa menghapus akun', () async {
    final (_, _, store, auth) = await open();
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await store.track(
      store.jobs.first,
      ApplicationStatus.interview,
      note: 'Rahasia',
    );
    await store.clearPersonal();
    expect(store.applicationJobs, isEmpty);
    expect(store.exportBackup(), isNot(contains('Rahasia')));
    expect(auth.user, isNotNull);
    await auth.signOut();
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    expect(store.applications, isEmpty);
  });

  test('CV dan surat lamaran otomatis menghasilkan PDF', () async {
    final (_, _, store, auth) = await open();
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    final cv = await buildCvPdf(store);
    expect(String.fromCharCodes(cv.take(5)), '%PDF-');
    final job = store.jobs.firstWhere(
      (item) => item.id == 'ruangdigital-designer',
    );
    final letter = await buildCoverLetterPdf(store, job);
    expect(String.fromCharCodes(letter.take(5)), '%PDF-');
    expect(letter.length, greaterThan(1000));
  });
}
