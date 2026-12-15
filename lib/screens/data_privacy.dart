import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../models/account.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../services/reminders.dart';
import '../theme.dart';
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
        showSnack(
          context,
          'Tindakan belum berhasil. Data tidak dihapus tanpa konfirmasi. Coba lagi.',
        );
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Data & privasi')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const PageTitle(
          'Datamu, kendalimu.',
          subtitle:
              'Cadangan memuat data akun yang sedang masuk. Berkas ekspor tidak dienkripsi, jadi simpan di tempat aman.',
        ),
        const SizedBox(height: 16),
        const InfoNotice(
          icon: Icons.lock_outline_rounded,
          text:
              'Data akun dan lowongan tersimpan di database lokal perangkat ini. Tidak ada sinkronisasi ke server.',
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text(
                  'Ekspor cadangan JSON',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Untuk memulihkan data akun di perangkat lain',
                  style: TextStyle(fontSize: 12),
                ),
                enabled: !busy,
                onTap: () => _run(
                  () => shareDocument(
                    context,
                    store.exportBackup(),
                    'langkahkerja-backup.json',
                    'application/json',
                  ),
                ),
              ),
              if (isSeeker) ...[
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: const Text(
                    'Ekspor lamaran CSV',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Dapat dibuka di aplikasi spreadsheet',
                    style: TextStyle(fontSize: 12),
                  ),
                  enabled: !busy,
                  onTap: () => _run(
                    () => shareDocument(
                      context,
                      applicationsCsv(store),
                      'langkahkerja-lamaran.csv',
                      'text/csv',
                    ),
                  ),
                ),
              ],
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: const Text(
                  'Pulihkan cadangan JSON',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Mengganti data akun ini setelah konfirmasi',
                  style: TextStyle(fontSize: 12),
                ),
                enabled: !busy,
                onTap: () => _run(_restore),
              ),
            ],
          ),
        ),
        if (isSeeker) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text(
                    'Hapus riwayat pencarian',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  enabled: !busy,
                  onTap: () => _run(() async {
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
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: dangerColor,
            ),
            title: const Text(
              'Hapus data akun',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: dangerColor,
              ),
            ),
            subtitle: const Text(
              'Mengosongkan data akun ini tanpa menghapus akun',
              style: TextStyle(fontSize: 12),
            ),
            enabled: !busy,
            onTap: () => _run(_clearData),
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 18),
          const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
        ],
      ],
    ),
  );
}
