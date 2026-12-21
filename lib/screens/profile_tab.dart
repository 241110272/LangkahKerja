import 'help.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../services/auth.dart';
import '../services/image_tools.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'career_tools.dart';
import 'jalur_sejahtera.dart';
import 'data_privacy.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.store, required this.auth});
  final JobStore store;
  final AuthController auth;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final nameController = TextEditingController(text: widget.store.name);
  late final phoneController = TextEditingController(text: widget.store.phone);
  late final addressController = TextEditingController(
    text: widget.store.address,
  );
  late final skillsController = TextEditingController(
    text: widget.store.skills,
  );
  late final locationController = TextEditingController(
    text: widget.store.location,
  );
  late final summaryController = TextEditingController(
    text: widget.store.summary,
  );
  late final educationController = TextEditingController(
    text: widget.store.education,
  );
  late List<Map<String, String>> workHistory = widget.store.workHistory
      .map((item) => Map<String, String>.from(item))
      .toList();
  bool saving = false, photoBusy = false;

  JobStore get store => widget.store;
  AuthController get auth => widget.auth;

  @override
  void dispose() {
    for (final controller in [
      nameController,
      phoneController,
      addressController,
      skillsController,
      locationController,
      summaryController,
      educationController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (saving) return;
    setState(() => saving = true);
    await store.saveProfile(
      newName: nameController.text,
      newPhone: phoneController.text,
      newAddress: addressController.text,
      newSkills: skillsController.text,
      newLocation: locationController.text,
      newSummary: summaryController.text,
      newEducation: educationController.text,
      newWorkHistory: workHistory,
    );
    if (!mounted) return;
    setState(() => saving = false);
    showSnack(context, store.storageError ?? 'Profil disimpan.');
  }

  Future<void> _pickPhoto() async {
    if (photoBusy) return;
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Foto', extensions: ['jpg', 'jpeg', 'png', 'webp']),
        ],
      );
      if (file == null) return;
      if (await file.length() > 10 * 1024 * 1024) {
        throw const FormatException('Ukuran foto maksimal 10 MB.');
      }
      setState(() => photoBusy = true);
      final square = await makeSquareProfilePng(await file.readAsBytes());
      if (square == null) {
        throw const FormatException(
          'Foto belum dapat diproses. Coba foto lain.',
        );
      }
      await store.saveProfilePhoto(base64Encode(square));
      if (mounted) showSnack(context, 'Foto profil 1:1 disimpan.');
    } on FormatException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Foto belum bisa dibuka. Coba foto lain.');
      }
    } finally {
      if (mounted) setState(() => photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    await store.saveProfilePhoto(null);
    if (mounted) showSnack(context, 'Foto profil dihapus.');
  }

  Future<void> _editWork({int? index}) async {
    final existing = index == null ? null : workHistory[index];
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WorkEntrySheet(initial: existing),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        workHistory.add(result);
      } else {
        workHistory[index] = result;
      }
    });
  }

  Uint8List? get _photoBytes {
    if (store.profilePhoto.trim().isEmpty) return null;
    try {
      return base64Decode(store.profilePhoto);
    } catch (_) {
      return null;
    }
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final photo = _photoBytes;
      final displayName = store.name.trim().isEmpty
          ? (auth.user?.name ?? 'Pencari Kerja')
          : store.name.trim();
      return ListView(
        key: const PageStorageKey('profil-tab'),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const PageTitle(
            'Profil',
            subtitle: 'Lengkapi datamu untuk CV, surat lamaran, dan pasfoto.',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: sage,
                      backgroundImage: photo == null
                          ? null
                          : MemoryImage(photo),
                      child: photo == null
                          ? Text(
                              displayName.characters.first.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: pine,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            auth.user?.email ?? '',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                          const SizedBox(height: 8),
                          const StatusBadge(
                            'Pencari Kerja',
                            tone: BadgeTone.neutral,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('pick-profile-photo'),
                        onPressed: photoBusy ? null : _pickPhoto,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: Text(
                          photoBusy ? 'Memproses...' : 'Foto profil 1:1',
                        ),
                      ),
                    ),
                    if (photo != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Hapus foto profil',
                        onPressed: _removePhoto,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Foto ini dipakai otomatis untuk membuat pasfoto 3×4.',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(
            'Data pelamar',
            subtitle: 'Dipakai otomatis untuk CV dan surat lamaran PDF.',
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                TextFormField(
                  key: const ValueKey('profile-name'),
                  controller: nameController,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama lengkap',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 30,
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon / WhatsApp',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: addressController,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Alamat domisili',
                    hintText: 'Jl. Contoh No. 1, Bandung',
                    prefixIcon: Icon(Icons.home_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: summaryController,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Ringkasan diri',
                    hintText: 'Ceritakan singkat kekuatan dan tujuan kariermu.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: educationController,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Pendidikan',
                    hintText: 'S1 Informatika, Universitas Contoh (2019–2023)',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: skillsController,
                  maxLines: 2,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Minat & keterampilan',
                    hintText: 'Flutter, Desain, Marketing',
                    helperText:
                        'Pisahkan dengan koma. Dipakai juga untuk filter lowongan.',
                    prefixIcon: Icon(Icons.auto_awesome_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: locationController,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi yang diminati',
                    hintText: 'Contoh: Jakarta, Bandung',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            'Riwayat pekerjaan',
            subtitle: 'Tampil di CV dan memperkuat surat lamaran.',
            action: TextButton.icon(
              onPressed: () => _editWork(),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Tambah'),
            ),
          ),
          const SizedBox(height: 8),
          if (workHistory.isEmpty)
            const InfoNotice(
              icon: Icons.work_outline_rounded,
              tone: BadgeTone.honey,
              text:
                  'Belum ada riwayat pekerjaan. Tambahkan pengalaman kerja atau magang agar CV lebih lengkap.',
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var index = 0; index < workHistory.length; index++) ...[
                    if (index > 0) const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      title: Text(
                        workHistory[index]['role'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        [
                          if ((workHistory[index]['company'] ?? '').isNotEmpty)
                            workHistory[index]['company']!,
                          if ((workHistory[index]['period'] ?? '').isNotEmpty)
                            workHistory[index]['period']!,
                        ].join(' · '),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => _editWork(index: index),
                      trailing: IconButton(
                        tooltip: 'Hapus riwayat pekerjaan',
                        onPressed: () =>
                            setState(() => workHistory.removeAt(index)),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('save-profile'),
              onPressed: saving ? null : _saveProfile,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(saving ? 'Menyimpan...' : 'Simpan profil'),
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(
            'Siapkan lamaran',
            subtitle: 'Otomatis dari data profil di atas.',
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _ToolTile(
                  icon: Icons.description_outlined,
                  title: 'Buat CV',
                  subtitle: 'PDF formal Times New Roman dari profil',
                  onTap: () => _open(ResumeBuilderPage(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _ToolTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Surat lamaran',
                  subtitle: 'Generate PDF untuk lowongan yang dipilih',
                  onTap: () => _open(CoverLetterBuilderPage(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _ToolTile(
                  icon: Icons.portrait_outlined,
                  title: 'Pasfoto 3×4',
                  subtitle: 'Otomatis dari foto profil 1:1',
                  onTap: () => _open(Photo3x4Page(store: store)),
                ),
                const Divider(indent: 16, endIndent: 16),
                _ToolTile(
                  icon: Icons.help_outline,
                  title: 'Pusat bantuan',
                  subtitle: 'Cari panduan dan pertanyaan umum',
                  onTap: () => _open(const HelpPage()),
                ),
                const Divider(indent: 16, endIndent: 16),
                _ToolTile(
                  icon: Icons.trending_up_rounded,
                  title: 'Jalur Sejahtera',
                  subtitle: 'Tujuan, rencana tumbuh, dan Dana Tenang',
                  onTap: () => _open(JalurSejahteraPage(store: store)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader('Data & akun'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.folder_copy_outlined),
              title: const Text(
                'Data & privasi',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Cadangan, ekspor, dan hapus data akun',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, size: 20, color: muted),
              onTap: () => _open(DataPrivacyPage(store: store)),
            ),
          ),
          const SizedBox(height: 10),
          const SupportTiles(),
          const SizedBox(height: 22),
          AccountActions(auth: widget.auth),
        ],
      );
    },
  );
}

class _WorkEntrySheet extends StatefulWidget {
  const _WorkEntrySheet({this.initial});
  final Map<String, String>? initial;

  @override
  State<_WorkEntrySheet> createState() => _WorkEntrySheetState();
}

class _WorkEntrySheetState extends State<_WorkEntrySheet> {
  final form = GlobalKey<FormState>();
  late final role = TextEditingController(text: widget.initial?['role'] ?? '');
  late final company = TextEditingController(
    text: widget.initial?['company'] ?? '',
  );
  late final period = TextEditingController(
    text: widget.initial?['period'] ?? '',
  );
  late final description = TextEditingController(
    text: widget.initial?['description'] ?? '',
  );

  @override
  void dispose() {
    role.dispose();
    company.dispose();
    period.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initial == null
                  ? 'Tambah riwayat pekerjaan'
                  : 'Ubah riwayat pekerjaan',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('work-role'),
              controller: role,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Posisi / peran'),
              validator: (value) => value?.trim().isNotEmpty == true
                  ? null
                  : 'Isi posisi atau peran.',
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: company,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Perusahaan'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: period,
              decoration: const InputDecoration(
                labelText: 'Periode',
                hintText: 'Contoh: 2022 – 2024',
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: description,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi singkat (opsional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('work-save'),
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(context, {
                  'role': role.text.trim(),
                  'company': company.text.trim(),
                  'period': period.text.trim(),
                  'description': description.text.trim(),
                });
              },
              child: const Text('Simpan riwayat'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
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
