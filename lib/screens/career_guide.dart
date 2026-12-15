import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class AutoChecklistItem {
  const AutoChecklistItem(this.id, this.title, this.description);
  final String id;
  final String title;
  final String description;
}

const autoChecklist = <AutoChecklistItem>[
  AutoChecklistItem(
    'profile_complete',
    'Lengkapi profil dan kontak',
    'Nama, nomor telepon, dan alamat sudah terisi di Profil.',
  ),
  AutoChecklistItem(
    'photo_ready',
    'Tambahkan foto profil 1:1',
    'Foto profil dipakai otomatis untuk pasfoto 3×4.',
  ),
  AutoChecklistItem(
    'experience_ready',
    'Tulis pendidikan atau riwayat pekerjaan',
    'Data ini otomatis masuk ke CV dan surat lamaran.',
  ),
  AutoChecklistItem(
    'job_saved',
    'Simpan minimal satu lowongan',
    'Lowongan tersimpan memudahkanmu membuat surat lamaran.',
  ),
  AutoChecklistItem(
    'application_started',
    'Kirim atau catat satu lamaran',
    'Lamaran bisa dikirim langsung atau dicatat manual.',
  ),
  AutoChecklistItem(
    'agenda_set',
    'Atur satu agenda lamaran',
    'Agenda membantu mengingat tindak lanjut dan wawancara.',
  ),
  AutoChecklistItem(
    'cv_generated',
    'Buat CV PDF dari profil',
    'Otomatis tercentang setelah CV berhasil dibuat.',
  ),
  AutoChecklistItem(
    'letter_generated',
    'Buat surat lamaran PDF',
    'Otomatis tercentang setelah surat lamaran dibuat.',
  ),
];

bool isAutoChecklistDone(JobStore store, String id) => switch (id) {
  'profile_complete' =>
    store.name.trim().isNotEmpty &&
        store.phone.trim().isNotEmpty &&
        store.address.trim().isNotEmpty,
  'photo_ready' => store.profilePhoto.trim().isNotEmpty,
  'experience_ready' =>
    store.education.trim().isNotEmpty || store.workHistory.isNotEmpty,
  'job_saved' => store.saved.isNotEmpty,
  'application_started' => store.applications.isNotEmpty,
  'agenda_set' => store.followUps.isNotEmpty,
  'cv_generated' => store.completedChecklist.contains('cv_generated'),
  'letter_generated' => store.completedChecklist.contains('letter_generated'),
  _ => false,
};

class CareerGuide extends StatelessWidget {
  const CareerGuide({super.key, required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final done = autoChecklist
          .where((item) => isAutoChecklistDone(store, item.id))
          .length;
      return Scaffold(
        appBar: AppBar(title: const Text('Progres persiapan')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const PageTitle(
              'Progres persiapanmu.',
              subtitle:
                  'Semua langkah tercentang otomatis dari aktivitasmu di aplikasi. Tidak perlu mencentang manual.',
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Persiapan kerja',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(
                        '$done dari ${autoChecklist.length}',
                        tone: done == autoChecklist.length
                            ? BadgeTone.success
                            : BadgeTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: done / autoChecklist.length,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: lavender,
                    color: plum,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < autoChecklist.length;
                    index++
                  ) ...[
                    if (index > 0) const Divider(indent: 16, endIndent: 16),
                    _AutoChecklistTile(
                      item: autoChecklist[index],
                      done: isAutoChecklistDone(store, autoChecklist[index].id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            const InfoNotice(
              icon: Icons.auto_awesome_outlined,
              text:
                  'Centang muncul sendiri saat kamu melengkapi profil, menyimpan lowongan, melamar, mengatur agenda, atau membuat CV dan surat lamaran.',
            ),
          ],
        ),
      );
    },
  );
}

class _AutoChecklistTile extends StatelessWidget {
  const _AutoChecklistTile({required this.item, required this.done});
  final AutoChecklistItem item;
  final bool done;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: done ? successSoft : canvas,
        shape: BoxShape.circle,
        border: Border.all(color: done ? successSoft : line),
      ),
      child: Icon(
        done ? Icons.check_rounded : Icons.radio_button_unchecked_rounded,
        size: 19,
        color: done ? successColor : muted,
      ),
    ),
    title: Text(
      item.title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: done ? ink : muted,
      ),
    ),
    subtitle: Text(
      item.description,
      style: const TextStyle(fontSize: 12, height: 1.4),
    ),
    trailing: done
        ? const StatusBadge('Selesai', tone: BadgeTone.success)
        : null,
  );
}
