import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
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
    'Nama, nomor telepon, dan alamat.',
  ),
  AutoChecklistItem(
    'photo_ready',
    'Tambahkan foto profil',
    'Dipakai untuk pasfoto 3×4.',
  ),
  AutoChecklistItem(
    'experience_ready',
    'Isi pendidikan atau pengalaman',
    'Masuk ke CV dan surat lamaran.',
  ),
  AutoChecklistItem(
    'job_saved',
    'Simpan minimal satu lowongan',
    'Memudahkan perbandingan dan surat lamaran.',
  ),
  AutoChecklistItem(
    'application_started',
    'Kirim atau catat satu lamaran',
    'Lewat aplikasi atau catatan pribadi.',
  ),
  AutoChecklistItem(
    'agenda_set',
    'Atur satu agenda lamaran',
    'Tindak lanjut atau jadwal wawancara.',
  ),
  AutoChecklistItem(
    'cv_generated',
    'Buat CV PDF',
    'Dari menu Dokumen lamaran di Profil.',
  ),
  AutoChecklistItem(
    'letter_generated',
    'Buat surat lamaran PDF',
    'Dari lowongan tersimpan atau detail lowongan.',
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
      return FeatureScaffold(
        title: 'Progres persiapan',
        children: [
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
                AppProgressBar(value: done / autoChecklist.length),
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
        ],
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
        color: done ? muted : ink,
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
