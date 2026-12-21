import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../models/account.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

class DataPrivacyPage extends StatefulWidget {
  const DataPrivacyPage({super.key, required this.store});
  final JobStore store;

  @override
  State<DataPrivacyPage> createState() => _DataPrivacyPageState();
}

class _DataPrivacyPageState extends State<DataPrivacyPage> {
  bool busy = false;

  JobStore get store => widget.store;
  bool get isSeeker => store.currentUser?.role == UserRole.seeker;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } on FormatException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Tindakan gagal diproses. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Cadangan JSON',
          extensions: ['json'],
          mimeTypes: ['application/json'],
        ),
      ],
    );
    if (file == null) return;
    if (await file.length() > 8 * 1024 * 1024) {
      throw const FormatException('Berkas terlalu besar. Maksimal 8 MB.');
    }
    final raw = await file.readAsString();
    if (!mounted) return;
    final yes = await confirmAction(
      context,
      title: 'Ganti data akun dengan cadangan?',
      message:
          'Data akun saat ini akan diganti dengan isi cadangan. Ekspor cadangan terlebih dahulu bila ada catatan yang perlu disimpan.',
      confirmLabel: 'Pulihkan',
    );
    if (yes != true) return;
    await store.importBackup(raw);
    await ReminderService.instance.cancelAll();
    if (mounted) {
      showSnack(
        context,
        store.storageError ??
            'Data dipulihkan. Aktifkan ulang pengingat agenda bila diperlukan.',
      );
    }
  }

  Future<void> _clearData() async {
    final yes = await confirmAction(
      context,
      title: 'Hapus data akun?',
      message:
          'Data pribadi akun ini akan dikosongkan. Akun tetap bisa masuk kembali. Ekspor cadangan terlebih dahulu bila diperlukan.',
      confirmLabel: 'Hapus data',
      destructive: true,
    );
    if (yes != true) return;
    await ReminderService.instance.cancelAll();
    await store.clearPersonal();
    if (mounted) {
      showSnack(context, store.storageError ?? 'Data akun dihapus.');
    }
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    title: 'Data & privasi',
    children: [
      const InfoNotice(
        icon: Icons.lock_outline_rounded,
        text:
            'Data tersimpan di perangkat ini. Simpan berkas cadangan di tempat aman karena tidak dienkripsi.',
      ),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            MenuTile(
              icon: Icons.download_outlined,
              title: 'Ekspor cadangan JSON',
              subtitle: 'Untuk memulihkan data akun',
              onTap: busy
                  ? null
                  : () => _run(
                      () => shareDocument(
                        context,
                        store.exportBackup(),
                        'langkahkerja-backup.json',
                        'application/json',
                      ),
                    ),
            ),
            if (isSeeker) ...[
              const Divider(indent: 66, endIndent: 16),
              MenuTile(
                icon: Icons.table_view_outlined,
                title: 'Ekspor lamaran CSV',
                subtitle: 'Format spreadsheet',
                onTap: busy
                    ? null
                    : () => _run(
                        () => shareDocument(
                          context,
                          applicationsCsv(store),
                          'langkahkerja-lamaran.csv',
                          'text/csv',
                        ),
                      ),
              ),
            ],
            const Divider(indent: 66, endIndent: 16),
            MenuTile(
              icon: Icons.upload_file_outlined,
              title: 'Pulihkan cadangan JSON',
              subtitle: 'Mengganti data akun setelah konfirmasi',
              onTap: busy ? null : () => _run(_restore),
            ),
          ],
        ),
      ),
      if (isSeeker) ...[
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: MenuTile(
            icon: Icons.history_rounded,
            title: 'Hapus riwayat pencarian',
            onTap: busy
                ? null
                : () => _run(() async {
                    final yes = await confirmAction(
                      context,
                      title: 'Hapus riwayat pencarian?',
                      message:
                          'Pencarian tersimpan dan catatan lamaran tidak ikut dihapus.',
                      confirmLabel: 'Hapus riwayat',
                      destructive: true,
                    );
                    if (yes != true) return;
                    store.recentSearches.clear();
                    await store.persist();
                    if (context.mounted) {
                      showSnack(context, 'Riwayat pencarian dihapus.');
                    }
                  }),
          ),
        ),
      ],
      const SizedBox(height: 14),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: MenuTile(
          icon: Icons.delete_outline_rounded,
          iconBg: dangerSoft,
          iconColor: dangerColor,
          title: 'Hapus data akun',
          titleColor: dangerColor,
          subtitle: 'Kosongkan data tanpa menghapus akun',
          onTap: busy ? null : () => _run(_clearData),
        ),
      ),
      if (busy) ...[
        const SizedBox(height: 18),
        const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      ],
    ],
  );
}
