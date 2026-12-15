import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:langkah_kerja/models/account.dart';
import 'package:langkah_kerja/models/job.dart';
import 'package:langkah_kerja/services/auth.dart';
import 'package:langkah_kerja/services/career_services.dart';
import 'package:langkah_kerja/services/job_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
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

  test('skor minat, pertanyaan wawancara, PDF, dan ICS dihasilkan', () async {
    final answers = List<int>.generate(
      interestQuestions.length,
      (i) => interestQuestions[i].dimension == 'I' ? 5 : 1,
    );
    final scores = scoreInterest(answers);
    expect(scores['I'], 100);
    expect(scores['R'], 0);
    expect(topInterestCode(scores).startsWith('I'), isTrue);
    expect(interestQuestions.length, 36);

    const job = Job(
      id: 'job-x',
      title: 'Flutter Developer',
      company: 'PT Contoh',
      location: 'Jakarta',
      description: 'Membangun aplikasi Flutter dengan SQL.',
      url: '',
      tags: ['Flutter'],
    );
    final questions = interviewQuestionsFor(job);
    expect(questions.length, greaterThanOrEqualTo(5));
    expect(questions.any((q) => q['category'] == 'Teknis'), isTrue);

    final ics = buildInterviewIcs(
      title: 'Wawancara Flutter',
      start: DateTime.utc(2026, 12, 20, 9),
      location: 'https://meet.example.com/a',
      description: 'Bawa portofolio',
      url: 'https://meet.example.com/a',
    );
    expect(ics, contains('BEGIN:VEVENT'));
    expect(ics, contains('DTSTART:20261220T090000Z'));

    final (_, _, store, auth) = await open();
    await auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    final jobObj = Job(
      id: 'sample-employer-mobile',
      title: 'Senior Mobile Engineer (Flutter)',
      company: 'Ruang Digital',
      location: 'Bandung',
      description: 'Flutter dan Dart.',
      url: '',
      tags: const ['Flutter'],
    );
    final prep = await buildInterviewPrepPdf(store, jobObj, const []);
    expect(prep.length, greaterThan(200));
    final interest = await buildInterestResultPdf(store, {
      'scores': scores,
      'topCode': topInterestCode(scores),
    });
    expect(interest.length, greaterThan(200));
    await store.features.saveInterestResult(answers: answers, scores: scores);
    expect(store.features.latestInterestResult?['topCode'], isNotEmpty);
    expect(
      recommendedJobsForInterest(store, store.features.latestInterestResult!),
      isNotEmpty,
    );
  });

  test(
    'alur tes seleksi, wawancara, pesan, dan penawaran tersinkron lintas akun',
    () async {
      final (_, _, store, auth) = await open();
      await auth.register(
        name: 'PT Uji',
        email: 'hr@uji.id',
        password: 'password123',
        role: UserRole.employer,
      );
      const job = Job(
        id: 'job-flow',
        title: 'Flutter Developer',
        company: 'PT Uji',
        location: 'Jakarta',
        description: 'Membangun aplikasi Flutter.',
        url: '',
        applyInApp: true,
        source: 'Perusahaan di LangkahKerja',
        tags: ['Flutter'],
      );
      await store.postEmployerJob(job);
      await store.features.saveAssessment({
        'jobId': job.id,
        'employerId': auth.user!.id,
        'title': 'Tes Flutter Dasar',
        'instructions': 'Kerjakan dalam 20 menit.',
        'durationMinutes': 20,
        'passScore': 60,
        'casePrompt': '',
        'deadlineDays': 3,
        'quiz': [
          {
            'prompt': 'Widget untuk tata letak vertikal?',
            'options': ['Row', 'Column', 'Stack', 'Container'],
            'correctIndex': 1,
          },
        ],
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      });
      await auth.signOut();

      await auth.register(
        name: 'Sari Pelamar',
        email: 'sari@example.com',
        password: 'password123',
        role: UserRole.seeker,
      );
      final seekerId = auth.user!.id;
      final appliedJob = store.jobs.firstWhere((j) => j.id == job.id);
      expect(await store.applyToEmployerJob(appliedJob), isTrue);
      expect(store.applications[job.id], ApplicationStatus.assessment);
      final attempt = await store.features.startAttempt(job.id);
      final submitted = await store.features.submitAttempt(
        '${attempt['id']}',
        answers: [1],
      );
      expect(submitted['score'], 100);
      expect(submitted['passed'], isTrue);
      await auth.signOut();

      await auth.signIn('hr@uji.id', 'password123');
      final applicantId = 'app-${job.id}-$seekerId';
      final applicant = store.employerApplicants.firstWhere(
        (a) => a['id'] == applicantId,
      );
      expect(applicant['status'], 'Tes');
      await store.features.setApplicantStatus(applicantId, 'Wawancara');
      expect(
        store.employerApplicants.firstWhere(
          (a) => a['id'] == applicantId,
        )['status'],
        'Wawancara',
      );
      final now = DateTime.now();
      final invite = await store.features.createInterview(
        jobId: job.id,
        applicantId: applicantId,
        seekerId: seekerId,
        jobTitle: job.title,
        candidateName: 'Sari Pelamar',
        slots: [
          now.add(const Duration(days: 2)),
          now.add(const Duration(days: 3)),
        ],
        mode: 'Video',
        location: '',
        link: 'https://meet.example.com/sari',
        interviewer: 'Rina',
        message: 'Siapkan portofolio.',
      );
      expect(invite['status'], 'pending');
      await store.features.sendMessage(
        applicantId,
        text: 'Halo Sari, sampai jumpa.',
      );
      final offer = await store.features.createOffer(
        jobId: job.id,
        applicantId: applicantId,
        seekerId: seekerId,
        jobTitle: job.title,
        candidateName: 'Sari Pelamar',
        position: 'Flutter Developer',
        baseSalary: 10000000,
        allowance: 1000000,
        bonusAnnual: 12000000,
        benefits: const ['BPJS', 'Asuransi'],
        workMode: 'Hybrid',
        startDate: now.add(const Duration(days: 14)),
        expiresAt: now.add(const Duration(days: 7)),
        notes: 'Menunggu konfirmasi.',
      );
      expect(offer['status'], 'sent');
      await auth.signOut();

      await auth.signIn('sari@example.com', 'password123');
      expect(store.applications[job.id], ApplicationStatus.interview);
      final seekerInvite = store.features.interviewForJob(job.id)!;
      await store.features.seekerRespondInterview(
        '${seekerInvite['id']}',
        action: 'accept',
        slotIndex: 0,
      );
      expect(store.features.interviewForJob(job.id)!['status'], 'confirmed');
      expect(store.features.unreadMessages(applicantId), 1);
      expect(
        store.features.messagesForApplicant(applicantId).length,
        greaterThanOrEqualTo(2),
      );
      await store.features.markThreadRead(applicantId);
      expect(store.features.unreadMessages(applicantId), 0);

      final seekerOffer = store.features.offers.single;
      await store.features.seekerRespondOffer(
        '${seekerOffer['id']}',
        action: 'counter',
        counterSalary: 12000000,
        counterStartDate: now.add(const Duration(days: 21)),
        counterNote: 'Saya mengusulkan penyesuaian gaji.',
      );
      expect(store.features.offers.single['status'], 'countered');
      await auth.signOut();

      await auth.signIn('hr@uji.id', 'password123');
      await store.features.employerRespondToCounter(
        '${seekerOffer['id']}',
        accept: true,
      );
      final updated = store.features.offersForApplicant(applicantId).single;
      expect(updated['status'], 'sent');
      expect(updated['baseSalary'], 12000000);
      await auth.signOut();

      await auth.signIn('sari@example.com', 'password123');
      await store.features.seekerRespondOffer(
        '${seekerOffer['id']}',
        action: 'accept',
      );
      expect(store.features.offers.single['status'], 'accepted');
      expect(store.applications[job.id], ApplicationStatus.accepted);
      final pdf = await buildOfferSummaryPdf(store.features.offers.single);
      expect(pdf.length, greaterThan(200));
      expect(store.features.practiceSessions, isEmpty);
      await store.features.addPracticeSession(
        jobId: job.id,
        scores: const {
          'clarity': 4,
          'structure': 4,
          'evidence': 3,
          'relevance': 5,
        },
        seconds: 180,
      );
      expect(store.features.practiceSessions.length, 1);
    },
  );

  test(
    'pencarian kandidat, acara, forum, dan pencadangan fitur bekerja',
    () async {
      final (_, db, store, auth) = await open();
      await auth.register(
        name: 'PT Radar',
        email: 'hr@radar.id',
        password: 'password123',
        role: UserRole.employer,
      );
      const job = Job(
        id: 'job-radar',
        title: 'UI Designer',
        company: 'PT Radar',
        location: 'Bandung',
        description: 'Mendesain antarmuka.',
        url: '',
        applyInApp: true,
        source: 'Perusahaan di LangkahKerja',
      );
      await store.postEmployerJob(job);
      await auth.signOut();

      await auth.register(
        name: 'Dewi Lestari',
        email: 'dewi@example.com',
        password: 'password123',
        role: UserRole.seeker,
      );
      final dewiId = auth.user!.id;
      await store.features.saveTalentCard({
        'headline': 'UI Designer & Flutter Enthusiast',
        'summary': 'Senang merancang pengalaman digital.',
        'skills': ['Figma', 'Flutter'],
        'roles': ['UI Designer'],
        'locations': ['Bandung'],
        'modes': ['Hybrid', 'Remote'],
        'availability': 'Segera',
        'links': ['https://portofolio.example.com'],
        'visible': true,
      });
      await auth.signOut();

      await auth.register(
        name: 'Eka Pratama',
        email: 'eka@example.com',
        password: 'password123',
        role: UserRole.seeker,
      );
      await auth.signOut();

      await auth.signIn('hr@radar.id', 'password123');
      final cards = store.features.visibleTalentCards(query: 'Figma');
      expect(cards.any((c) => c['_seekerId'] == dewiId), isTrue);
      final card = cards.firstWhere((c) => c['_seekerId'] == dewiId);
      expect(card['_name'], 'Dewi L.');
      expect(card.containsKey('email'), isFalse);
      final invite = await store.features.sendTalentInvite(
        seekerId: dewiId,
        jobId: job.id,
        message: 'Kami tertarik dengan portofoliomu.',
      );
      await expectLater(
        store.features.sendTalentInvite(
          seekerId: dewiId,
          jobId: job.id,
          message: 'Undangan kedua.',
        ),
        throwsFormatException,
      );
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      expect(store.features.pendingTalentInviteCount, 1);
      await store.features.declineTalentInvite(
        '${invite['id']}',
        'Belum sesuai.',
      );
      expect(store.features.pendingTalentInviteCount, 0);
      await auth.signOut();

      await auth.signIn('hr@radar.id', 'password123');
      await store.features.sendTalentInvite(
        seekerId: dewiId,
        jobId: job.id,
        message: 'Kesempatan kedua.',
      );
      final event = await store.features.saveEvent({
        'title': 'Webinar Desain Produk',
        'type': 'Webinar',
        'description': 'Belajar desain produk.',
        'startAt': DateTime.now().add(const Duration(days: 2)),
        'mode': 'Online',
        'link': 'https://meet.example.com/webinar',
        'capacity': 1,
        'jobIds': [job.id],
      });
      expect(event['status'], 'published');
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      await store.features.saveTalentCard({
        ...store.features.myTalentCard!,
        'visible': false,
      });
      expect(
        store.features.talentInvitesForSeeker.first['status'],
        'withdrawn',
      );
      final reg = await store.features.registerForEvent('${event['id']}');
      expect(reg['status'], 'registered');
      await auth.signOut();

      await auth.signIn('eka@example.com', 'password123');
      final wait = await store.features.registerForEvent('${event['id']}');
      expect(wait['status'], 'waitlisted');
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      await store.features.cancelRegistration('${event['id']}');
      await auth.signOut();

      await auth.signIn('hr@radar.id', 'password123');
      final registrations = store.features.registrationsForEvent(
        '${event['id']}',
      );
      final promoted = registrations.firstWhere((r) => r['seekerId'] != dewiId);
      expect(promoted['status'], 'registered');
      await store.features.checkInRegistration('${promoted['id']}');
      expect(
        store.features
            .registrationsForEvent('${event['id']}')
            .firstWhere((r) => r['id'] == promoted['id'])['checkedInAt'],
        isNotNull,
      );
      expect(eventAttendeesCsv(registrations), contains('Eka Pratama'));
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      final thread = await store.features.createThread(
        category: 'Wawancara & Lamaran',
        title: 'Tips menghadapi wawancara teknis',
        body: 'Bagaimana cara menjawab pertanyaan teknis dengan percaya diri?',
        anonymous: false,
      );
      expect(
        store.features.forumThreads().any((t) => t['id'] == thread['id']),
        isTrue,
      );
      await auth.signOut();

      await auth.signIn('hr@radar.id', 'password123');
      final reply = await store.features.addReply(
        threadId: '${thread['id']}',
        body: 'Gunakan cerita STAR dan latihan berulang.',
      );
      await expectLater(
        store.features.markBestAnswer('${thread['id']}', '${reply['id']}'),
        throwsFormatException,
      );
      expect(
        store.exportBackup(),
        isNot(contains('Menyelesaikan proyek tepat waktu')),
      );
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      await store.features.markBestAnswer('${thread['id']}', '${reply['id']}');
      expect(
        store.features.forumThreads().firstWhere(
          (t) => t['id'] == thread['id'],
        )['bestReplyId'],
        reply['id'],
      );
      await store.features.toggleFollowThread('${thread['id']}');
      expect(store.features.isFollowingThread('${thread['id']}'), isTrue);

      await store.features.saveStory({
        'title': 'Menyelesaikan proyek tepat waktu',
        'situation': 'Tenggat ketat.',
        'task': 'Menyelesaikan fitur.',
        'action': 'Membagi tugas.',
        'result': 'Rilis tepat waktu.',
        'tags': ['Kerja sama'],
      });
      final backup = store.exportBackup();
      expect(backup, contains('"schema": 3'));
      expect(backup, contains('Menyelesaikan proyek tepat waktu'));
      await auth.signOut();

      await auth.signIn('hr@radar.id', 'password123');
      expect(
        store.exportBackup(),
        isNot(contains('Menyelesaikan proyek tepat waktu')),
      );
      await auth.signOut();

      await auth.signIn('dewi@example.com', 'password123');
      final backupAgain = store.exportBackup();
      await store.clearPersonal();
      expect(store.features.stories, isEmpty);
      await store.importBackup(backupAgain);
      expect(
        store.features.stories.single['title'],
        'Menyelesaikan proyek tepat waktu',
      );
      final dewi = db.userById(dewiId);
      expect(dewi, isNotNull);
    },
  );
}
