import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../services/feature_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/feature_ui.dart';

class ReportButton extends StatelessWidget {
  const ReportButton({super.key, required this.store, required this.item});
  final JobStore store;
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Laporkan atau blokir',
    icon: const Icon(Icons.flag_outlined),
    onPressed: () async {
      final choice = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader('Laporkan konten'),
                  const SizedBox(height: 6),
                  for (final reason in [
                    'Spam atau promosi',
                    'Penipuan',
                    'Pelecehan',
                    'Informasi pribadi',
                  ])
                    ListTile(
                      title: Text(reason),
                      onTap: () => Navigator.pop(ctx, reason),
                    ),
                  const Divider(),
                  ListTile(
                    title: const Text('Blokir penulis'),
                    subtitle: const Text(
                      'Sembunyikan semua tulisannya untuk akunmu.',
                    ),
                    onTap: () => Navigator.pop(ctx, 'block'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (choice == null || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      if (choice == 'block') {
        await store.features.blockAuthor('${item['authorId']}');
      } else {
        await store.features.reportPost('${item['id']}', choice);
      }
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              choice == 'block'
                  ? 'Penulis diblokir.'
                  : 'Laporan masuk ke antrean moderator.',
            ),
          ),
        );
      }
    },
  );
}

class ModerationPage extends StatelessWidget {
  const ModerationPage({super.key, required this.store});
  final JobStore store;
  @override
  Widget build(BuildContext context) {
    final f = store.features;
    return ListenableBuilder(
      listenable: f,
      builder: (context, _) {
        final queue = f.reviewQueue;
        return FeatureScaffold(
          title: 'Tinjau laporan',
          children: [
            SectionHeader(
              '${queue.where((r) => r['state'] == 'pending').length} laporan menunggu',
            ),
            const SizedBox(height: 10),
            if (queue.isEmpty)
              const EmptyState(
                icon: Icons.verified_user_outlined,
                title: 'Belum ada laporan',
                message: 'Laporan forum dan lowongan akan tampil di sini.',
              ),
            for (final r in queue) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          switch (r['state']) {
                            'hidden' => 'Disembunyikan',
                            'approved' => 'Diizinkan',
                            _ => 'Menunggu',
                          },
                          tone: switch (r['state']) {
                            'hidden' => BadgeTone.danger,
                            'approved' => BadgeTone.success,
                            _ => BadgeTone.warning,
                          },
                        ),
                        Text(
                          '${r['kind']} · ${r['reason']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${r['title']}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${r['body']}',
                      style: const TextStyle(fontSize: 13, height: 1.45),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (r['state'] != 'hidden')
                          TextButton(
                            onPressed: () => f.moderate(r['id'], hide: true),
                            child: const Text('Sembunyikan'),
                          ),
                        if (r['state'] != 'approved')
                          TextButton(
                            onPressed: () => f.moderate(r['id'], hide: false),
                            child: Text(
                              r['state'] == 'hidden' ? 'Pulihkan' : 'Izinkan',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}
