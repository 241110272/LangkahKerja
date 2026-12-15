import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/job.dart';
import '../services/career_services.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

String _interviewStatusLabel(String status) => switch (status) {
  'pending' => 'Menunggu konfirmasi',
  'confirmed' => 'Terkonfirmasi',
  'change_requested' => 'Minta jadwal ulang',
  'declined' => 'Ditolak pelamar',
  'cancelled' => 'Dibatalkan',
  _ => status,
};

BadgeTone _tone(String status) => switch (status) {
  'confirmed' => BadgeTone.success,
  'pending' || 'change_requested' => BadgeTone.warning,
  'declined' || 'cancelled' => BadgeTone.danger,
  _ => BadgeTone.neutral,
};

String interviewLocationLine(Map<String, dynamic> invite) {
  final mode = '${invite['mode'] ?? ''}';
  if (mode == 'Video') return '${invite['link'] ?? ''}';
  return '${invite['location'] ?? ''}';
}

Future<void> shareInterviewIcs(
  BuildContext context,
  Map<String, dynamic> invite,
) async {
  final start = DateTime.tryParse('${invite['chosenStart'] ?? ''}')?.toLocal();
  if (start == null) {
    showSnack(context, 'Jadwal wawancara belum dikonfirmasi.');
    return;
  }
  final mode = '${invite['mode'] ?? ''}';
  final ics = buildInterviewIcs(
    title: 'Wawancara ${invite['jobTitle'] ?? ''} - ${invite['company'] ?? ''}',
    start: start,
    location: mode == 'Video' ? 'Video call' : '${invite['location'] ?? ''}',
    description:
        'Mode: $mode\nPewawancara: ${invite['interviewer'] ?? '-'}\n${mode == 'Video' ? 'Tautan: ${invite['link'] ?? ''}' : ''}\n${invite['message'] ?? ''}',
    url: mode == 'Video' ? '${invite['link'] ?? ''}' : null,
  );
  try {
    await shareDocument(
      context,
      ics,
      'Wawancara-${'${invite['company'] ?? 'Perusahaan'}'.replaceAll(' ', '-')}.ics',
      'text/calendar',
    );
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Berkas kalender belum dapat dibagikan.');
    }
  }
}

class InterviewSchedulePage extends StatefulWidget {
  const InterviewSchedulePage({
    super.key,
    required this.store,
    required this.applicant,
    this.existing,
  });
  final JobStore store;
  final Map<String, dynamic> applicant;
  final Map<String, dynamic>? existing;

  @override
  State<InterviewSchedulePage> createState() => _InterviewSchedulePageState();
}

class _InterviewSchedulePageState extends State<InterviewSchedulePage> {
  final form = GlobalKey<FormState>();
  final List<DateTime> slots = [];
  late final location = TextEditingController(
    text: '${widget.existing?['location'] ?? ''}',
  );
  late final link = TextEditingController(
    text: '${widget.existing?['link'] ?? ''}',
  );
  late final interviewer = TextEditingController(
    text: '${widget.existing?['interviewer'] ?? ''}',
  );
  late final message = TextEditingController(
    text: '${widget.existing?['message'] ?? ''}',
  );
  String mode = 'Video';
  bool busy = false;
  bool dirty = false;

  bool get isReschedule => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existingMode = '${widget.existing?['mode'] ?? ''}';
    if (['Di kantor', 'Telepon', 'Video'].contains(existingMode)) {
      mode = existingMode;
    }
  }

  @override
  void dispose() {
    for (final c in [location, link, interviewer, message]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addSlot() async {
    if (slots.length >= 3) {
      showSnack(context, 'Maksimal 3 opsi jadwal.');
      return;
    }
    final picked = await pickFutureDateTime(context);
    if (picked == null || !mounted) return;
    if (slots.any(
      (s) => s.difference(picked).abs() < const Duration(minutes: 30),
    )) {
      showSnack(context, 'Opsi jadwal terlalu mirip dengan slot lain.');
      return;
    }
    setState(() {
      slots.add(picked);
      dirty = true;
    });
  }

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    if (slots.isEmpty) {
      showSnack(context, 'Tambahkan minimal satu opsi jadwal.');
      return;
    }
    final seekerId = widget.applicant['applicantUserId'] as String?;
    if (seekerId == null || seekerId.isEmpty) {
      showSnack(
        context,
        'Jadwal dua arah hanya tersedia untuk pelamar akun LangkahKerja.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      if (isReschedule) {
        await widget.store.features.employerRescheduleInterview(
          '${widget.existing!['id']}',
          slots: slots,
          mode: mode,
          location: location.text,
          link: link.text,
          interviewer: interviewer.text,
          message: message.text,
        );
      } else {
        await widget.store.features.createInterview(
          jobId: '${widget.applicant['jobId'] ?? ''}',
          applicantId: '${widget.applicant['id'] ?? ''}',
          seekerId: seekerId,
          jobTitle: '${widget.applicant['jobTitle'] ?? ''}',
          candidateName: '${widget.applicant['candidateName'] ?? 'Pelamar'}',
          slots: slots,
          mode: mode,
          location: location.text,
          link: link.text,
          interviewer: interviewer.text,
          message: message.text,
        );
      }
      if (!mounted) return;
      setState(() => busy = false);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isReschedule
                  ? 'Opsi jadwal baru dikirim.'
                  : 'Undangan wawancara dikirim.',
            ),
          ),
        );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Jadwal belum dapat dikirim. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final navigator = Navigator.of(context);
      final discard = await confirmAction(
        context,
        title: 'Buang perubahan?',
        message: 'Opsi jadwal yang belum dikirim akan hilang.',
        confirmLabel: 'Buang',
        destructive: true,
      );
      if (discard && mounted) navigator.pop();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(isReschedule ? 'Ubah Opsi Jadwal' : 'Jadwalkan Wawancara'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                PageTitle(
                  isReschedule
                      ? 'Kirim opsi jadwal baru'
                      : 'Jadwalkan wawancara',
                  subtitle:
                      'Untuk ${widget.applicant['candidateName'] ?? 'pelamar'} · ${widget.applicant['jobTitle'] ?? ''}. Pelamar memilih salah satu slot.',
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Opsi jadwal (1–3)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            key: const ValueKey('add-slot'),
                            onPressed: _addSlot,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah slot'),
                          ),
                        ],
                      ),
                      if (slots.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Belum ada slot. Tambahkan tanggal dan waktu yang kamu usulkan.',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ),
                      for (var i = 0; i < slots.length; i++)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.event_outlined,
                            color: plum,
                          ),
                          title: Text(
                            formatIdDate(slots[i]),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Hapus slot',
                            onPressed: () => setState(() {
                              slots.removeAt(i);
                              dirty = true;
                            }),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mode wawancara',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'Di kantor',
                            label: Text('Kantor'),
                          ),
                          ButtonSegment(
                            value: 'Telepon',
                            label: Text('Telepon'),
                          ),
                          ButtonSegment(value: 'Video', label: Text('Video')),
                        ],
                        selected: {mode},
                        onSelectionChanged: (value) => setState(() {
                          mode = value.first;
                          dirty = true;
                        }),
                      ),
                      const SizedBox(height: 12),
                      if (mode == 'Video')
                        TextFormField(
                          controller: link,
                          keyboardType: TextInputType.url,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: const InputDecoration(
                            labelText: 'Tautan video (HTTPS)',
                            hintText: 'https://meet.example.com/abc',
                          ),
                          validator: (v) {
                            if (mode != 'Video') return null;
                            return safeExternalUri(v ?? '') == null
                                ? 'Gunakan tautan HTTPS yang valid.'
                                : null;
                          },
                        )
                      else
                        TextFormField(
                          controller: location,
                          maxLength: 250,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: InputDecoration(
                            labelText: mode == 'Di kantor'
                                ? 'Alamat / lokasi wawancara'
                                : 'Nomor telepon (opsional)',
                            prefixIcon: Icon(
                              mode == 'Di kantor'
                                  ? Icons.location_on_outlined
                                  : Icons.phone_outlined,
                            ),
                          ),
                          keyboardType: mode == 'Telepon'
                              ? TextInputType.phone
                              : TextInputType.text,
                          validator: (v) {
                            if (mode == 'Di kantor' &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Isi lokasi wawancara.';
                            }
                            return null;
                          },
                        ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: interviewer,
                        maxLength: 100,
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Nama pewawancara (opsional)',
                        ),
                      ),
                      TextFormField(
                        controller: message,
                        maxLines: 3,
                        maxLength: 500,
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Pesan untuk pelamar (opsional)',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const InfoNotice(
                        icon: Icons.info_outline_rounded,
                        text:
                            'Status lamaran berubah menjadi Wawancara setelah pelamar mengonfirmasi salah satu slot.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: FilledButton(
                key: const ValueKey('send-schedule'),
                onPressed: busy ? null : _save,
                child: Text(
                  busy
                      ? 'Mengirim...'
                      : (isReschedule
                            ? 'Kirim opsi baru'
                            : 'Kirim undangan wawancara'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class EmployerInterviewSection extends StatelessWidget {
  const EmployerInterviewSection({
    super.key,
    required this.store,
    required this.applicant,
  });
  final JobStore store;
  final Map<String, dynamic> applicant;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final invites = store.features.interviewsForApplicant(
        '${applicant['id']}',
      );
      final latest = invites.firstOrNull;
      final linked =
          (applicant['applicantUserId'] as String?)?.isNotEmpty == true;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Wawancara',
            subtitle: linked
                ? 'Kirim opsi jadwal dan pantau konfirmasi pelamar.'
                : 'Jadwal dua arah hanya untuk pelamar akun LangkahKerja.',
            action: linked
                ? TextButton(
                    onPressed: () => pushFeature(
                      context,
                      InterviewSchedulePage(store: store, applicant: applicant),
                    ),
                    child: Text(
                      latest == null ? 'Atur jadwal' : 'Kirim opsi baru',
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          if (latest == null)
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                linked
                    ? 'Belum ada undangan wawancara untuk pelamar ini.'
                    : 'Tambahkan pelamar ini melalui akun LangkahKerja agar ia dapat menerima dan mengonfirmasi jadwal.',
                style: const TextStyle(fontSize: 12, color: muted, height: 1.5),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${latest['mode']} · ${latest['interviewer'] == null || '${latest['interviewer']}'.isEmpty ? 'Pewawancara belum diisi' : latest['interviewer']}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(
                        _interviewStatusLabel('${latest['status']}'),
                        tone: _tone('${latest['status']}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (latest['status'] == 'confirmed' &&
                      latest['chosenStart'] != null)
                    LabelValue(
                      'Jadwal terkonfirmasi',
                      formatIdDateFromString('${latest['chosenStart']}'),
                    )
                  else if (latest['status'] == 'change_requested' &&
                      latest['proposedStart'] != null) ...[
                    LabelValue(
                      'Usulan pelamar',
                      formatIdDateFromString('${latest['proposedStart']}'),
                    ),
                    if ('${latest['proposalNote'] ?? ''}'.isNotEmpty)
                      LabelValue('Alasan', '${latest['proposalNote']}'),
                  ] else ...[
                    LabelValue(
                      'Opsi dikirim',
                      (latest['slots'] as List? ?? const [])
                          .map((s) => formatIdDateFromString('$s'))
                          .join('\n'),
                    ),
                  ],
                  LabelValue('Lokasi / tautan', interviewLocationLine(latest)),
                  if ('${latest['message'] ?? ''}'.isNotEmpty)
                    LabelValue('Pesan', '${latest['message']}'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (latest['status'] == 'change_requested') ...[
                        FilledButton(
                          onPressed: () async {
                            try {
                              await store.features
                                  .employerRespondInterviewProposal(
                                    '${latest['id']}',
                                    accept: true,
                                  );
                              if (context.mounted) {
                                showSnack(context, 'Usulan jadwal diterima.');
                              }
                            } on FormatException catch (e) {
                              if (context.mounted) {
                                showSnack(context, e.message);
                              }
                            }
                          },
                          child: const Text('Setujui usulan'),
                        ),
                        OutlinedButton(
                          onPressed: () async {
                            try {
                              await store.features
                                  .employerRespondInterviewProposal(
                                    '${latest['id']}',
                                    accept: false,
                                  );
                              if (context.mounted) {
                                showSnack(
                                  context,
                                  'Usulan ditolak. Kirim opsi baru bila perlu.',
                                );
                              }
                            } on FormatException catch (e) {
                              if (context.mounted) {
                                showSnack(context, e.message);
                              }
                            }
                          },
                          child: const Text('Tolak usulan'),
                        ),
                      ],
                      if ([
                        'pending',
                        'confirmed',
                        'change_requested',
                      ].contains(latest['status'])) ...[
                        OutlinedButton.icon(
                          onPressed: () => pushFeature(
                            context,
                            InterviewSchedulePage(
                              store: store,
                              applicant: applicant,
                              existing: latest,
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit_calendar_outlined,
                            size: 17,
                          ),
                          label: const Text('Ubah jadwal'),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final ok = await confirmAction(
                              context,
                              title: 'Batalkan wawancara?',
                              message:
                                  'Pelamar akan melihat status wawancara dibatalkan.',
                              confirmLabel: 'Batalkan',
                              destructive: true,
                            );
                            if (ok) {
                              await store.features.cancelInterview(
                                '${latest['id']}',
                                'Dibatalkan perusahaan',
                              );
                            }
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: dangerColor,
                          ),
                          icon: const Icon(Icons.event_busy_outlined, size: 17),
                          label: const Text('Batalkan'),
                        ),
                      ],
                      if (latest['status'] == 'confirmed')
                        OutlinedButton.icon(
                          onPressed: () => shareInterviewIcs(context, latest),
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                            size: 17,
                          ),
                          label: const Text('Simpan .ics'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class SeekerInterviewCard extends StatelessWidget {
  const SeekerInterviewCard({
    super.key,
    required this.store,
    required this.job,
  });
  final JobStore store;
  final Job job;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final invite = store.features.interviewForJob(job.id);
      if (invite == null) return const SizedBox.shrink();
      final status = '${invite['status']}';
      final history = (invite['history'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      final finalHistory = history.reversed.take(3).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Undangan wawancara',
            subtitle: 'Jadwal dari ${invite['company'] ?? job.company}.',
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${invite['mode']} · ${invite['interviewer'] == null || '${invite['interviewer']}'.isEmpty ? 'Pewawancara belum diisi' : invite['interviewer']}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      _interviewStatusLabel(status),
                      tone: _tone(status),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (status == 'confirmed' && invite['chosenStart'] != null) ...[
                  LabelValue(
                    'Jadwal',
                    formatIdDateFromString('${invite['chosenStart']}'),
                  ),
                  LabelValue('Lokasi / tautan', interviewLocationLine(invite)),
                  _CountdownCard(invite: invite),
                ] else if (status == 'pending')
                  LabelValue(
                    'Opsi jadwal',
                    (invite['slots'] as List? ?? const [])
                        .map((s) => formatIdDateFromString('$s'))
                        .join('\n'),
                  )
                else if (status == 'change_requested')
                  LabelValue(
                    'Usulanmu',
                    '${formatIdDateFromString('${invite['proposedStart']}')} — menunggu perusahaan',
                  )
                else if (status == 'declined')
                  const Text(
                    'Kamu menolak undangan wawancara ini.',
                    style: TextStyle(fontSize: 12, color: dangerColor),
                  )
                else if (status == 'cancelled')
                  const Text(
                    'Wawancara ini dibatalkan oleh perusahaan.',
                    style: TextStyle(fontSize: 12, color: dangerColor),
                  ),
                if ('${invite['message'] ?? ''}'.isNotEmpty)
                  LabelValue('Pesan', '${invite['message']}'),
                for (final h in finalHistory)
                  Text(
                    '${_historyLabel('${h['type']}')} · ${formatIdDateFromString('${h['at']}')}',
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (['pending', 'change_requested'].contains(status))
                      FilledButton(
                        key: const ValueKey('interview-respond'),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => InterviewResponseSheet(
                            store: store,
                            invite: invite,
                          ),
                        ),
                        child: Text(
                          status == 'pending'
                              ? 'Tanggapi undangan'
                              : 'Ubah usulan',
                        ),
                      ),
                    if (status == 'confirmed') ...[
                      OutlinedButton.icon(
                        onPressed: () => shareInterviewIcs(context, invite),
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 17,
                        ),
                        label: const Text('Simpan .ics'),
                      ),
                      OutlinedButton(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => InterviewResponseSheet(
                            store: store,
                            invite: invite,
                            proposeOnly: true,
                          ),
                        ),
                        child: const Text('Ajukan ubah jadwal'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  String _historyLabel(String type) => switch (type) {
    'sent' => 'Undangan dikirim',
    'confirmed' => 'Jadwal dikonfirmasi',
    'change_requested' => 'Perubahan jadwal diajukan',
    'proposal_rejected' => 'Usulan jadwal ditolak',
    'rescheduled' => 'Opsi jadwal baru dikirim',
    'declined' => 'Undangan ditolak',
    'cancelled' => 'Wawancara dibatalkan',
    _ => type,
  };
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.invite});
  final Map<String, dynamic> invite;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(
      '${invite['chosenStart'] ?? ''}',
    )?.toLocal();
    if (start == null) return const SizedBox.shrink();
    final diff = start.difference(DateTime.now());
    if (diff.isNegative || diff > const Duration(hours: 24)) {
      return const SizedBox.shrink();
    }
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: lavender,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: plum),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Wawancara dalam ${hours > 0 ? '$hours jam ' : ''}$minutes menit. Siapkan contekan di Simulasi Wawancara.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: plum,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class InterviewResponseSheet extends StatefulWidget {
  const InterviewResponseSheet({
    super.key,
    required this.store,
    required this.invite,
    this.proposeOnly = false,
  });
  final JobStore store;
  final Map<String, dynamic> invite;
  final bool proposeOnly;

  @override
  State<InterviewResponseSheet> createState() => _InterviewResponseSheetState();
}

class _InterviewResponseSheetState extends State<InterviewResponseSheet> {
  int? selectedSlot;
  DateTime? proposedStart;
  final note = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _submit(String action) async {
    if (busy) return;
    if (action == 'accept' && selectedSlot == null) {
      showSnack(context, 'Pilih salah satu jadwal terlebih dahulu.');
      return;
    }
    if (action == 'propose' && proposedStart == null) {
      showSnack(context, 'Pilih tanggal dan waktu usulan.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.features.seekerRespondInterview(
        '${widget.invite['id']}',
        action: action,
        slotIndex: selectedSlot,
        proposedStart: proposedStart,
        note: note.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              action == 'accept'
                  ? 'Jadwal wawancara dikonfirmasi.'
                  : action == 'propose'
                  ? 'Usulan jadwal dikirim ke perusahaan.'
                  : 'Undangan wawancara ditolak.',
            ),
          ),
        );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Respons belum dapat dikirim. Coba lagi.');
    }
  }

  Future<void> _decline() async {
    final ok = await confirmAction(
      context,
      title: 'Tolak undangan wawancara?',
      message: 'Perusahaan akan melihat bahwa kamu menolak undangan ini.',
      confirmLabel: 'Tolak',
      destructive: true,
    );
    if (ok == true) await _submit('decline');
  }

  @override
  Widget build(BuildContext context) {
    final slots = (widget.invite['slots'] as List? ?? const [])
        .whereType<String>()
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.proposeOnly
                    ? 'Ajukan ubah jadwal'
                    : 'Tanggapi undangan wawancara',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.invite['jobTitle'] ?? ''} · ${widget.invite['company'] ?? ''}',
                style: const TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 12),
              if (!widget.proposeOnly && slots.isNotEmpty) ...[
                const Text(
                  'Pilih salah satu jadwal',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                RadioGroup<int>(
                  groupValue: selectedSlot,
                  onChanged: (value) => setState(() => selectedSlot = value),
                  child: Column(
                    children: [
                      for (var i = 0; i < slots.length; i++)
                        RadioListTile<int>(
                          contentPadding: EdgeInsets.zero,
                          value: i,
                          title: Text(
                            formatIdDateFromString(slots[i]),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
                FilledButton(
                  key: const ValueKey('interview-accept'),
                  onPressed: busy ? null : () => _submit('accept'),
                  child: const Text('Konfirmasi jadwal terpilih'),
                ),
                const SizedBox(height: 14),
              ],
              const Divider(),
              const SizedBox(height: 10),
              const Text(
                'Tidak bisa di jam tersebut?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                key: const ValueKey('interview-pick-proposal'),
                onPressed: () async {
                  final picked = await pickFutureDateTime(context);
                  if (picked != null) setState(() => proposedStart = picked);
                },
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text(
                  proposedStart == null
                      ? 'Pilih jadwal usulan'
                      : formatIdDate(proposedStart),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: note,
                maxLines: 2,
                maxLength: 400,
                decoration: const InputDecoration(
                  labelText: 'Alasan / catatan (opsional)',
                  alignLabelWithHint: true,
                ),
              ),
              FilledButton.tonal(
                key: const ValueKey('interview-propose'),
                onPressed: busy ? null : () => _submit('propose'),
                child: const Text('Ajukan jadwal ini'),
              ),
              const SizedBox(height: 10),
              if (!widget.proposeOnly)
                TextButton(
                  onPressed: busy ? null : _decline,
                  style: TextButton.styleFrom(foregroundColor: dangerColor),
                  child: const Text('Tolak undangan'),
                ),
              if (widget.invite['mode'] == 'Video') ...[
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () async {
                    final link = '${widget.invite['link'] ?? ''}';
                    await Clipboard.setData(ClipboardData(text: link));
                    if (context.mounted) {
                      showSnack(context, 'Tautan video disalin.');
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Salin tautan video'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
