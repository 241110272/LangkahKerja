import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class JobFormPage extends StatefulWidget {
  const JobFormPage({super.key, required this.store, this.job});
  final JobStore store;
  final Job? job;

  @override
  State<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends State<JobFormPage> {
  late DateTime? deadline = widget.job?.deadline;
  Future<void> pickDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
      initialDate:
          deadline != null &&
              !deadline!.isBefore(today) &&
              deadline!.year <= today.year + 10
          ? deadline
          : today,
      helpText: 'Batas akhir melamar',
    );
    if (date != null && mounted) {
      setState(() {
        deadline = date;
        dirty = true;
      });
    }
  }

  final formKey = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.job?.title ?? '');
  late final company = TextEditingController(
    text:
        widget.job?.company ??
        (widget.store.companyProfile['name']?.isNotEmpty == true
            ? widget.store.companyProfile['name']!
            : widget.store.name),
  );
  late final location = TextEditingController(
    text: _cleanLocation(widget.job?.location ?? ''),
  );
  late final salary = TextEditingController(text: widget.job?.salary ?? '');
  late final tags = TextEditingController(
    text: widget.job?.tags.join(', ') ?? '',
  );
  late final description = TextEditingController();
  late final requirements = TextEditingController();
  late final apply = TextEditingController(
    text: widget.job?.validApplyEmail ?? widget.job?.url ?? '',
  );

  String selectedType = 'Penuh Waktu';
  String selectedWorkplace = 'Di kantor';
  String applyMode = 'in_app';
  bool busy = false, dirty = false, saved = false;

  bool get isEditing => widget.job != null;

  static const _jobTypes = [
    'Penuh Waktu',
    'Paruh Waktu',
    'Kontrak',
    'Magang',
    'Freelance',
  ];
  static const _workplaces = ['Di kantor', 'Hybrid', 'Remote'];

  static String _cleanLocation(String value) =>
      value.replaceAll(RegExp(r'\s*\((Remote|Hybrid)\)\s*$'), '').trim();

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    if (job != null) {
      selectedType = _jobTypes.contains(job.jobTypes.firstOrNull)
          ? job.jobTypes.first
          : _jobTypes.first;
      if (job.remote) {
        selectedWorkplace = 'Remote';
      } else if (job.location.contains('(Hybrid)')) {
        selectedWorkplace = 'Hybrid';
      }
      applyMode = job.applyInApp
          ? 'in_app'
          : (job.validApplyEmail != null ? 'email' : 'link');
      final plain = job.plainDescription;
      final marker = plain.indexOf('Persyaratan');
      var descText = marker >= 0 ? plain.substring(0, marker) : plain;
      descText = descText
          .replaceFirst(RegExp(r'^\s*Deskripsi pekerjaan\s*'), '')
          .trim();
      description.text = descText;
      requirements.text = marker >= 0
          ? plain.substring(marker + 'Persyaratan'.length).trim()
          : '';
    }
    for (final controller in [
      title,
      company,
      location,
      salary,
      tags,
      description,
      requirements,
      apply,
    ]) {
      controller.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!dirty && mounted) setState(() => dirty = true);
  }

  @override
  void dispose() {
    for (final controller in [
      title,
      company,
      location,
      salary,
      tags,
      description,
      requirements,
      apply,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _htmlSection(String title, String content) {
    final escaped = const HtmlEscape()
        .convert(content.trim())
        .replaceAll('\n', '<br>');
    return '<h3>$title</h3><p>$escaped</p>';
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate() || busy) return;
    setState(() => busy = true);
    final existing = widget.job;
    final place = location.text.trim();
    final isRemote = selectedWorkplace == 'Remote';
    final label = selectedWorkplace == 'Hybrid' ? '$place (Hybrid)' : place;
    final newJob = Job(
      deadline: deadline,
      id: existing?.id ?? 'job-${DateTime.now().microsecondsSinceEpoch}',
      title: title.text.trim(),
      company: company.text.trim(),
      location: label,
      remote: isRemote,
      salary: salary.text.trim().isEmpty ? null : salary.text.trim(),
      jobTypes: [selectedType],
      tags: tags.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .take(10)
          .toList(),
      description:
          '${_htmlSection('Deskripsi pekerjaan', description.text)}${_htmlSection('Persyaratan', requirements.text)}',
      url: applyMode == 'link' ? apply.text.trim() : '',
      applyEmail: applyMode == 'email' ? apply.text.trim() : null,
      applyInApp: applyMode == 'in_app',
      source: 'Perusahaan di LangkahKerja',
      createdAt:
          existing?.createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    if (isEditing) {
      await widget.store.updateEmployerJob(newJob);
    } else {
      await widget.store.postEmployerJob(newJob);
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (widget.store.storageError != null) {
      showSnack(context, widget.store.storageError!);
      return;
    }
    saved = true;
    Navigator.pop(context, true);
  }

  Future<void> _handleBack() async {
    if (!dirty || saved) {
      Navigator.pop(context);
      return;
    }
    final discard = await confirmAction(
      context,
      title: 'Buang perubahan?',
      message: 'Isian formulir yang belum disimpan akan hilang.',
      confirmLabel: 'Buang',
      destructive: true,
    );
    if (discard && mounted) Navigator.pop(context);
  }

  InputDecoration _decoration(String label, {String? hint, IconData? icon}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon),
        alignLabelWithHint: true,
      );

  Widget _choices({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onChanged,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options)
        ChoiceChip(
          label: Text(option),
          selected: option == selected,
          onSelected: (value) {
            if (value) {
              setState(() {
                onChanged(option);
                dirty = true;
              });
            }
          },
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty || saved,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _handleBack();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah lowongan' : 'Pasang lowongan'),
      ),
      body: Form(
        key: formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Isi informasi lowongan dengan jelas agar pencari kerja mudah memahaminya.',
                style: TextStyle(fontSize: 13, color: muted, height: 1.5),
              ),
              const SizedBox(height: 18),
              const _FormSection('Informasi lowongan'),
              TextFormField(
                key: const ValueKey('job-title'),
                controller: title,
                maxLength: 150,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Judul posisi',
                  hint: 'Contoh: Junior Flutter Developer',
                  icon: Icons.work_outline_rounded,
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Isi judul posisi.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('job-company'),
                controller: company,
                maxLength: 150,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Nama perusahaan',
                  icon: Icons.business_outlined,
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Isi nama perusahaan.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('job-location'),
                controller: location,
                maxLength: 150,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Kota atau lokasi',
                  hint: 'Contoh: Bandung, Jawa Barat',
                  icon: Icons.location_on_outlined,
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Isi kota atau lokasi.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Tipe pekerjaan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _choices(
                options: _jobTypes,
                selected: selectedType,
                onChanged: (value) => selectedType = value,
              ),
              const SizedBox(height: 16),
              const Text(
                'Cara kerja',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _choices(
                options: _workplaces,
                selected: selectedWorkplace,
                onChanged: (value) => selectedWorkplace = value,
              ),
              const SizedBox(height: 24),
              const _FormSection('Detail pekerjaan'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Batas akhir melamar'),
                subtitle: Text(
                  deadline == null
                      ? 'Tanpa batas tanggal'
                      : '${MaterialLocalizations.of(context).formatFullDate(deadline!)} · 23.59 waktu lokal',
                ),
                onTap: pickDeadline,
                trailing: deadline == null
                    ? const Icon(Icons.chevron_right)
                    : IconButton(
                        tooltip: 'Hapus batas tanggal',
                        onPressed: () => setState(() {
                          dirty = true;
                          deadline = null;
                        }),
                        icon: const Icon(Icons.close),
                      ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: salary,
                maxLength: 150,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Gaji (opsional)',
                  hint: 'Contoh: Rp 6.000.000 – Rp 8.000.000 / bulan',
                  icon: Icons.payments_outlined,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: tags,
                maxLength: 300,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Keahlian (opsional)',
                  hint: 'Flutter, Dart, Komunikasi',
                  icon: Icons.sell_outlined,
                ),
                // helperText is not supported by _decoration; shown below.
              ),
              const Padding(
                padding: EdgeInsets.only(left: 14, bottom: 6),
                child: Text(
                  'Pisahkan keahlian dengan koma.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
              TextFormField(
                key: const ValueKey('job-description'),
                controller: description,
                minLines: 4,
                maxLines: 8,
                maxLength: 5000,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoration(
                  'Deskripsi dan tanggung jawab',
                  hint: 'Jelaskan pekerjaan dan tanggung jawab utama.',
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Isi deskripsi pekerjaan.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('job-requirements'),
                controller: requirements,
                minLines: 4,
                maxLines: 8,
                maxLength: 5000,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoration(
                  'Persyaratan',
                  hint: 'Sebutkan pendidikan, pengalaman, dan keahlian.',
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Isi persyaratan.',
              ),
              const SizedBox(height: 24),
              const _FormSection('Cara melamar'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const [
                    (
                      'in_app',
                      'Di LangkahKerja',
                      Icons.chat_bubble_outline_rounded,
                    ),
                    ('link', 'Tautan lowongan', Icons.link_rounded),
                    ('email', 'Email', Icons.mail_outline_rounded),
                  ])
                    ChoiceChip(
                      avatar: Icon(option.$3, size: 17),
                      label: Text(option.$2),
                      selected: applyMode == option.$1,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            applyMode = option.$1;
                            dirty = true;
                          });
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (applyMode == 'in_app')
                const InfoNotice(
                  icon: Icons.auto_awesome_outlined,
                  text:
                      'Pencari kerja mengirim lamaran langsung dari aplikasi. Lamaran dan profil akunnya muncul di tab Pelamar, lalu kamu bisa mengubah statusnya.',
                )
              else
                TextFormField(
                  key: const ValueKey('job-apply'),
                  controller: apply,
                  keyboardType: applyMode == 'email'
                      ? TextInputType.emailAddress
                      : TextInputType.url,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: _decoration(
                    applyMode == 'email' ? 'Email lamaran' : 'Tautan lamaran',
                    hint: applyMode == 'email'
                        ? 'Contoh: rekrutmen@perusahaan.id'
                        : 'https://perusahaan.id/karier',
                    icon: applyMode == 'email'
                        ? Icons.alternate_email_rounded
                        : Icons.link_rounded,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return applyMode == 'email'
                          ? 'Isi email lamaran.'
                          : 'Isi tautan lamaran.';
                    }
                    if (applyMode == 'email' && !isValidEmail(text)) {
                      return 'Masukkan email yang valid.';
                    }
                    if (applyMode == 'link' && safeExternalUri(text) == null) {
                      return 'Gunakan tautan HTTPS yang valid (https://...).';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(context).bottom > 0 ? 10 : 16,
          ),
          child: FilledButton(
            key: const ValueKey('job-submit'),
            onPressed: busy ? null : _save,
            child: Text(
              busy
                  ? 'Menyimpan...'
                  : isEditing
                  ? 'Simpan perubahan'
                  : 'Terbitkan lowongan',
            ),
          ),
        ),
      ),
    ),
  );
}

class _FormSection extends StatelessWidget {
  const _FormSection(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: plum,
        letterSpacing: .6,
      ),
    ),
  );
}
