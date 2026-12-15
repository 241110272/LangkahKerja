import 'dart:convert';
import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class ManualApplication extends StatefulWidget {
  const ManualApplication({super.key, required this.store});
  final JobStore store;

  @override
  State<ManualApplication> createState() => _ManualApplicationState();
}

class _ManualApplicationState extends State<ManualApplication> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(),
      company = TextEditingController(),
      location = TextEditingController(),
      url = TextEditingController(),
      note = TextEditingController();
  ApplicationStatus status = ApplicationStatus.planned;
  bool busy = false;

  @override
  void dispose() {
    for (final controller in [title, company, location, url, note]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    final job = Job(
      id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
      title: title.text.trim(),
      company: company.text.trim(),
      location: location.text.trim().isEmpty
          ? 'Belum dicatat'
          : location.text.trim(),
      description:
          '<p>${const HtmlEscape().convert('Catatan pribadi dari sumber yang kamu tambahkan sendiri. Baca deskripsi lengkap pada tautan sumber bila tersedia.')}</p>',
      url: url.text.trim(),
      source: 'Catatan pribadi',
    );
    await widget.store.track(job, status, note: note.text.trim());
    if (!mounted) return;
    if (widget.store.storageError != null) {
      setState(() => busy = false);
      showSnack(context, widget.store.storageError!);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catat lamaran')),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Text(
            'Menemukan lowongan di luar aplikasi? Simpan catatannya di sini agar tetap terpantau. Catatan ini hanya terlihat olehmu.',
            style: TextStyle(fontSize: 13, color: muted, height: 1.55),
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const ValueKey('manual-title'),
            controller: title,
            maxLength: 200,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Posisi',
              prefixIcon: Icon(Icons.work_outline_rounded),
            ),
            validator: (value) =>
                value?.trim().isNotEmpty == true ? null : 'Isi nama posisi.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('manual-company'),
            controller: company,
            maxLength: 200,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Perusahaan',
              prefixIcon: Icon(Icons.business_outlined),
            ),
            validator: (value) => value?.trim().isNotEmpty == true
                ? null
                : 'Isi nama perusahaan.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('manual-location'),
            controller: location,
            maxLength: 150,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Lokasi (opsional)',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('manual-url'),
            controller: url,
            maxLength: 2000,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Tautan lowongan (opsional)',
              hintText: 'https://...',
              prefixIcon: Icon(Icons.link_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              return text.isEmpty || safeExternalUri(text) != null
                  ? null
                  : 'Gunakan tautan HTTPS yang valid.';
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ApplicationStatus>(
            initialValue: status,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status saat ini',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: ApplicationStatus.values
                .map(
                  (item) =>
                      DropdownMenuItem(value: item, child: Text(item.label)),
                )
                .toList(),
            onChanged: (value) => setState(() => status = value!),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('manual-note'),
            controller: note,
            maxLength: 10000,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan pribadi (opsional)',
              hintText: 'Contoh: lamaran dikirim lewat email HR.',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(busy ? 'Menyimpan...' : 'Simpan lamaran'),
          ),
        ],
      ),
    ),
  );
}
