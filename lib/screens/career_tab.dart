import 'skills.dart';
import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'interest_test.dart';
import 'interview_simulation.dart';
import 'talent_search.dart';

/// Menu khusus pengembangan karier pelamar. Tidak mencampurkan alat karier
/// dengan formulir data profil.
class CareerTab extends StatelessWidget {
  const CareerTab({super.key, required this.store, this.onEvents});
  final VoidCallback? onEvents;
  final JobStore store;

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final pendingInvites = store.features.pendingTalentInviteCount;
      final card = store.features.myTalentCard;
      final cardVisible = card != null && card['visible'] == true;
      final latestInterest = store.features.latestInterestResult;
      return ListView(
        key: const PageStorageKey('karier-tab'),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const PageTitle(
            'Karier',
            subtitle: 'Latihan, kenali minatmu, dan bangun jaringan kerja.',
          ),
          const SizedBox(height: 16),
          if (pendingInvites > 0) ...[
            AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _open(context, TalentInvitationsPage(store: store)),
              child: Row(
                children: [
                  const Icon(Icons.mail_outline_rounded, color: plum),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$pendingInvites undangan melamar menunggu',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Perusahaan tertarik dengan kartu kandidatmu.',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SectionHeader(
            'Persiapan & pengembangan',
            subtitle:
                'Alat yang bisa dipakai kapan saja sebelum dan sesudah melamar.',
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _CareerTile(
                  icon: Icons.school_outlined,
                  title: 'Rencana belajar',
                  subtitle: 'Latihan dari keahlian yang kamu pilih',
                  onTap: () => _open(context, LearningPage(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _CareerTile(
                  icon: Icons.record_voice_over_outlined,
                  title: 'Simulasi Wawancara',
                  subtitle: 'Bank cerita STAR, latihan berwaktu, contekan PDF',
                  onTap: () =>
                      _open(context, InterviewSimulationPage(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _CareerTile(
                  icon: Icons.quiz_outlined,
                  title: 'Tes Minat Karier',
                  subtitle: latestInterest == null
                      ? 'Kenali minat dan lowongan yang mungkin sesuai'
                      : 'Hasil terakhir: ${latestInterest['topCode'] ?? '-'}',
                  onTap: () => _open(context, InterestTestPage(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _CareerTile(
                  icon: Icons.badge_outlined,
                  title: 'Kartu Kandidat',
                  subtitle: cardVisible
                      ? 'Tampil di Pencarian Kandidat'
                      : 'Tersembunyi — aktifkan agar perusahaan dapat mengundangmu',
                  onTap: () => _open(context, TalentCardPage(store: store)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (onEvents != null)
            AppCard(
              padding: EdgeInsets.zero,
              child: _CareerTile(
                icon: Icons.event_outlined,
                title: 'Acara rekrutmen',
                subtitle: 'Jelajahi bursa kerja dan webinar',
                onTap: onEvents!,
              ),
            ),
        ],
      );
    },
  );
}

class _CareerTile extends StatelessWidget {
  const _CareerTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(
      title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    trailing: const Icon(Icons.chevron_right, size: 20, color: muted),
    onTap: onTap,
  );
}
