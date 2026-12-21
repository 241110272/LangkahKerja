import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/job.dart';
import '../services/career_services.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';
import 'detail.dart';

IconData eventTypeIcon(String type) => switch (type) {
  'Webinar' => Icons.laptop_mac_rounded,
  'Open House' => Icons.apartment_rounded,
  'Walk-in Interview' => Icons.handshake_outlined,
  _ => Icons.campaign_outlined,
};

class SeekerEventsView extends StatefulWidget {
  const SeekerEventsView({super.key, required this.store});
  final JobStore store;

  @override
  State<SeekerEventsView> createState() => _SeekerEventsViewState();
}

class _SeekerEventsViewState extends State<SeekerEventsView> {
  String type = '';
  JobStore get store => widget.store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final all = store.features.events;
      final events = all
          .where((e) => type.isEmpty || e['type'] == type)
          .toList();
      final mine = store.features.myRegistrations;
      return ListView(
        key: const PageStorageKey('events-tab'),
        padding: const EdgeInsets.fromLTRB(pageGutter, 12, pageGutter, 28),
        children: [
          const PageTitle(
            'Acara Rekrutmen',
            subtitle:
                'Ikuti job fair, webinar, open house, dan walk-in interview dari perusahaan.',
          ),
          const SizedBox(height: 12),
          if (mine.isNotEmpty) ...[
            const SectionHeader('Acara yang kamu ikuti'),
            const SizedBox(height: 8),
            for (final reg in mine) ...[
              _MyRegistrationCard(store: store, registration: reg),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
          ],
          const SectionHeader('Acara mendatang'),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in const [
                  '',
                  'Job Fair',
                  'Webinar',
                  'Open House',
                  'Walk-in Interview',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(option.isEmpty ? 'Semua' : option),
                      selected: type == option,
                      onSelected: (_) => setState(() => type = option),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (events.isEmpty)
            const EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Belum ada acara',
              message:
                  'Perusahaan yang memasang acara rekrutmen akan menampilkannya di sini.',
            )
          else
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EventCard(store: store, event: event),
              ),
        ],
      );
    },
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.store, required this.event});
  final JobStore store;
  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final registered = store.features.registrationFor('${event['id']}');
    final start = DateTime.tryParse('${event['startAt'] ?? ''}')?.toLocal();
    final capacity = (event['capacity'] as num?)?.toInt() ?? 0;
    final count = store.features.eventRegisteredCount('${event['id']}');
    return AppCard(
      padding: const EdgeInsets.all(15),
      onTap: () => pushFeature(
        context,
        EventDetailPage(store: store, eventId: '${event['id']}'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sage,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  eventTypeIcon('${event['type']}'),
                  color: pine,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${event['title']}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${event['company']} · ${event['type']}',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
              if (registered != null)
                StatusBadge(
                  '${registered['status']}' == 'registered'
                      ? 'Terdaftar'
                      : 'Waitlist',
                  tone: '${registered['status']}' == 'registered'
                      ? BadgeTone.success
                      : BadgeTone.warning,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _EventMeta(icon: Icons.event_outlined, text: formatIdDate(start)),
              _EventMeta(
                icon: Icons.location_on_outlined,
                text: '${event['mode']}',
              ),
              _EventMeta(
                icon: Icons.people_outline_rounded,
                text: capacity > 0
                    ? '$count / $capacity peserta'
                    : '$count peserta',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventMeta extends StatelessWidget {
  const _EventMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: muted),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _MyRegistrationCard extends StatelessWidget {
  const _MyRegistrationCard({required this.store, required this.registration});
  final JobStore store;
  final Map<String, dynamic> registration;

  @override
  Widget build(BuildContext context) {
    final event = store.features.eventById('${registration['eventId']}');
    if (event == null || event['status'] == 'cancelled') {
      return const SizedBox.shrink();
    }
    final checked = registration['checkedInAt'] != null;
    final waitlisted = registration['status'] == 'waitlisted';
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${event['title']}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusBadge(
                checked
                    ? 'Sudah check-in'
                    : waitlisted
                    ? 'Waitlist'
                    : 'Terdaftar',
                tone: checked
                    ? BadgeTone.success
                    : waitlisted
                    ? BadgeTone.warning
                    : BadgeTone.info,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatIdDateFromString('${event['startAt']}')} · Kode tiket: ${registration['code']}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: pine,
            ),
          ),
          if (waitlisted)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Kamu di daftar tunggu. Jika ada peserta batal, kamu otomatis dipromosikan.',
                style: TextStyle(
                  fontSize: 11,
                  color: warningColor,
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TextButton(
                onPressed: () => pushFeature(
                  context,
                  EventDetailPage(store: store, eventId: '${event['id']}'),
                ),
                child: const Text('Lihat acara'),
              ),
              TextButton(
                onPressed: () => _confirmCancel(context),
                style: TextButton.styleFrom(foregroundColor: dangerColor),
                child: const Text('Batalkan pendaftaran'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final ok = await confirmAction(
      context,
      title: 'Batalkan pendaftaran?',
      message:
          'Kursimu akan dilepas dan peserta di daftar tunggu dapat dipromosikan.',
      confirmLabel: 'Batalkan',
      destructive: true,
    );
    if (ok) {
      await store.features.cancelRegistration('${registration['eventId']}');
      if (context.mounted) showSnack(context, 'Pendaftaran acara dibatalkan.');
    }
  }
}

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({
    super.key,
    required this.store,
    required this.eventId,
  });
  final JobStore store;
  final String eventId;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  bool busy = false;
  JobStore get store => widget.store;

  Future<void> _register() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final reg = await store.features.registerForEvent(widget.eventId);
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(
        context,
        reg['status'] == 'registered'
            ? 'Pendaftaran berhasil. Kode tiket: ${reg['code']}'
            : 'Kuota penuh. Kamu masuk daftar tunggu.',
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Pendaftaran belum berhasil. Coba lagi.');
    }
  }

  Future<void> _cancel() async {
    final ok = await confirmAction(
      context,
      title: 'Batalkan pendaftaran?',
      message: 'Kursimu akan dilepas ke peserta lain.',
      confirmLabel: 'Batalkan',
      destructive: true,
    );
    if (ok == true) {
      await store.features.cancelRegistration(widget.eventId);
      if (mounted) showSnack(context, 'Pendaftaran dibatalkan.');
    }
  }

  Future<void> _addToCalendar(Map<String, dynamic> event) async {
    final start = DateTime.tryParse('${event['startAt'] ?? ''}')?.toLocal();
    if (start == null) return;
    final ics = buildInterviewIcs(
      title: 'Acara ${event['title']}',
      start: start,
      location: '${event['mode']}' == 'Online'
          ? 'Online'
          : '${event['location']}',
      description:
          '${event['type']} oleh ${event['company']}\n${event['description'] ?? ''}',
      url: '${event['link'] ?? ''}'.isEmpty ? null : '${event['link']}',
    );
    try {
      await shareDocument(
        context,
        ics,
        'Acara-${'${event['title']}'.replaceAll(' ', '-')}.ics',
        'text/calendar',
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Berkas kalender belum dapat dibagikan.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final event = store.features.eventById(widget.eventId);
      if (event == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Acara Rekrutmen')),
          body: const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Acara tidak ditemukan',
            message: 'Acara ini mungkin sudah dihapus.',
          ),
        );
      }
      final cancelled = event['status'] == 'cancelled';
      final reg = store.features.registrationFor(widget.eventId);
      final registeredCount = store.features.eventRegisteredCount(
        widget.eventId,
      );
      final waitlistCount = store.features.eventWaitlistCount(widget.eventId);
      final capacity = (event['capacity'] as num?)?.toInt() ?? 0;
      final jobs = store.jobs
          .where((j) => (event['jobIds'] as List? ?? const []).contains(j.id))
          .toList();
      final deadline = DateTime.tryParse(
        '${event['registrationDeadline'] ?? ''}',
      )?.toLocal();
      final closed =
          cancelled || (deadline != null && deadline.isBefore(DateTime.now()));
      return FeatureScaffold(
        title: 'Detail Acara',
        children: [
          if (cancelled) ...[
            const InfoNotice(
              icon: Icons.event_busy_outlined,
              tone: BadgeTone.danger,
              text: 'Acara ini telah dibatalkan oleh penyelenggara.',
            ),
            const SizedBox(height: 10),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge('${event['type']}'),
                    StatusBadge('${event['mode']}', tone: BadgeTone.neutral),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${event['title']}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${event['company']}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pine,
                  ),
                ),
                const SizedBox(height: 12),
                LabelValue(
                  'Waktu',
                  formatIdDateFromString('${event['startAt']}'),
                ),
                if ('${event['endAt'] ?? ''}'.isNotEmpty)
                  LabelValue(
                    'Selesai',
                    formatIdDateFromString('${event['endAt']}'),
                  ),
                LabelValue(
                  'Lokasi / kanal',
                  '${event['mode']}' == 'Online'
                      ? '${event['link']}'
                      : '${event['location']}',
                ),
                LabelValue(
                  'Peserta',
                  capacity > 0
                      ? '$registeredCount / $capacity terdaftar${waitlistCount > 0 ? ' · $waitlistCount waitlist' : ''}'
                      : '$registeredCount terdaftar${waitlistCount > 0 ? ' · $waitlistCount waitlist' : ''}',
                ),
                if (deadline != null)
                  LabelValue('Batas pendaftaran', formatIdDate(deadline)),
                if ('${event['description'] ?? ''}'.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${event['description']}',
                    style: const TextStyle(fontSize: 13, height: 1.55),
                  ),
                ],
              ],
            ),
          ),
          if (reg != null) ...[
            const SizedBox(height: 12),
            AppCard(
              color: '${reg['status']}' == 'registered'
                  ? successSoft
                  : warningSoft,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${reg['status']}' == 'registered'
                        ? 'Kamu terdaftar'
                        : 'Kamu di daftar tunggu',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kode tiket: ${reg['code']}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Tunjukkan kode ini kepada penyelenggara saat check-in acara.',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!cancelled) ...[
            if (reg == null)
              FilledButton.icon(
                key: const ValueKey('event-register'),
                onPressed: busy || closed ? null : _register,
                icon: const Icon(Icons.how_to_reg_outlined, size: 18),
                label: Text(
                  closed
                      ? 'Pendaftaran ditutup'
                      : busy
                      ? 'Mendaftar...'
                      : 'Daftar acara',
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _cancel,
                style: OutlinedButton.styleFrom(foregroundColor: dangerColor),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Batalkan pendaftaran'),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _addToCalendar(event),
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text('Simpan ke kalender (.ics)'),
                ),
                OutlinedButton.icon(
                  onPressed: () => shareJob(
                    context,
                    '${event['title']}',
                    '${event['type']} oleh ${event['company']} · ${formatIdDateFromString('${event['startAt']}')}',
                    '${event['mode']}' == 'Online'
                        ? '${event['link']}'
                        : '${event['location']}',
                  ),
                  icon: const Icon(Icons.ios_share_outlined, size: 18),
                  label: const Text('Bagikan acara'),
                ),
                if ('${event['mode']}' == 'Online' &&
                    safeExternalUri('${event['link']}') != null)
                  OutlinedButton.icon(
                    onPressed: () => openJobLink(context, '${event['link']}'),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Buka tautan acara'),
                  ),
              ],
            ),
          ],
          if (jobs.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionHeader('Lowongan terkait acara'),
            const SizedBox(height: 8),
            for (final job in jobs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () =>
                      pushFeature(context, JobDetail(job: job, store: store)),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.work_outline_rounded,
                        color: pine,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${job.company} · ${job.location}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: muted,
                              ),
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
              ),
          ],
        ],
      );
    },
  );
}

class EmployerEventsView extends StatelessWidget {
  const EmployerEventsView({super.key, required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final own = store.features.eventsForEmployer();
      return ListView(
        key: const PageStorageKey('employer-events-tab'),
        padding: const EdgeInsets.fromLTRB(pageGutter, 12, pageGutter, 28),
        children: [
          PageTitle(
            'Acara Rekrutmen',
            subtitle:
                'Selenggarakan job fair, webinar, open house, atau walk-in interview.',
            trailing: FilledButton.icon(
              key: const ValueKey('create-event'),
              onPressed: () =>
                  pushFeature(context, EventFormPage(store: store)),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat'),
            ),
          ),
          const SizedBox(height: 12),
          if (own.isEmpty)
            EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Belum ada acara',
              message:
                  'Buat acara rekrutmen agar pencari kerja dapat mendaftar, mendapat tiket, dan check-in.',
              actionLabel: 'Buat acara',
              onAction: () => pushFeature(context, EventFormPage(store: store)),
            )
          else
            for (final event in own)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(15),
                  onTap: () => pushFeature(
                    context,
                    EventManagePage(store: store, eventId: '${event['id']}'),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${event['title']}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusBadge(
                            event['status'] == 'cancelled'
                                ? 'Dibatalkan'
                                : 'Terbit',
                            tone: event['status'] == 'cancelled'
                                ? BadgeTone.danger
                                : BadgeTone.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${event['type']} · ${formatIdDateFromString('${event['startAt']}')} · ${event['mode']}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        children: [
                          Text(
                            '${store.features.eventRegisteredCount('${event['id']}')} terdaftar',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pine,
                            ),
                          ),
                          if (store.features.eventWaitlistCount(
                                '${event['id']}',
                              ) >
                              0)
                            Text(
                              '${store.features.eventWaitlistCount('${event['id']}')} waitlist',
                              style: const TextStyle(
                                fontSize: 12,
                                color: warningColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      );
    },
  );
}

class EventFormPage extends StatefulWidget {
  const EventFormPage({super.key, required this.store, this.existing});
  final JobStore store;
  final Map<String, dynamic>? existing;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(
    text: '${widget.existing?['title'] ?? ''}',
  );
  late final description = TextEditingController(
    text: '${widget.existing?['description'] ?? ''}',
  );
  late final location = TextEditingController(
    text: '${widget.existing?['location'] ?? ''}',
  );
  late final link = TextEditingController(
    text: '${widget.existing?['link'] ?? ''}',
  );
  late final capacity = TextEditingController(
    text: '${widget.existing?['capacity'] ?? 0}',
  );
  String type = 'Job Fair';
  String mode = 'Online';
  DateTime? startAt;
  DateTime? endAt;
  DateTime? deadline;
  final Set<String> jobIds = {};
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      if ([
        'Job Fair',
        'Webinar',
        'Open House',
        'Walk-in Interview',
      ].contains(e['type'])) {
        type = '${e['type']}';
      }
      if (['Online', 'Di kantor'].contains(e['mode'])) mode = '${e['mode']}';
      startAt = DateTime.tryParse('${e['startAt'] ?? ''}')?.toLocal();
      endAt = DateTime.tryParse('${e['endAt'] ?? ''}')?.toLocal();
      deadline = DateTime.tryParse(
        '${e['registrationDeadline'] ?? ''}',
      )?.toLocal();
      jobIds.addAll((e['jobIds'] as List? ?? const []).whereType<String>());
    }
  }

  @override
  void dispose() {
    for (final c in [title, description, location, link, capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    if (startAt == null) {
      showSnack(context, 'Pilih tanggal dan waktu mulai acara.');
      return;
    }
    if (startAt!.isBefore(DateTime.now())) {
      showSnack(context, 'Waktu acara harus di masa depan.');
      return;
    }
    if (endAt != null && endAt!.isBefore(startAt!)) {
      showSnack(context, 'Waktu selesai tidak boleh sebelum waktu mulai.');
      return;
    }
    if (deadline != null && deadline!.isAfter(startAt!)) {
      showSnack(context, 'Batas pendaftaran harus sebelum acara dimulai.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.features.saveEvent({
        if (widget.existing != null) 'id': widget.existing!['id'],
        'title': title.text.trim(),
        'type': type,
        'description': description.text.trim(),
        'startAt': startAt,
        'endAt': endAt,
        'mode': mode,
        'location': location.text.trim(),
        'link': link.text.trim(),
        'capacity': int.tryParse(capacity.text.trim()) ?? 0,
        'registrationDeadline': deadline,
        'jobIds': jobIds.toList(),
      });
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Acara diterbitkan.'
                  : 'Perubahan acara disimpan.',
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
      showSnack(context, 'Acara belum dapat disimpan. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = widget.store.employerJobs.values.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Buat Acara' : 'Ubah Acara'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: form,
            child: ListView(
              padding: pagePadding,
              children: [
                AppCard(
                  child: Column(
                    children: [
                      TextFormField(
                        key: const ValueKey('event-title'),
                        controller: title,
                        maxLength: 120,
                        decoration: const InputDecoration(
                          labelText: 'Nama acara',
                        ),
                        validator: (v) => v?.trim().isNotEmpty == true
                            ? null
                            : 'Isi nama acara.',
                      ),
                      const SizedBox(height: 8),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Jenis acara',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in const [
                              'Job Fair',
                              'Webinar',
                              'Open House',
                              'Walk-in Interview',
                            ])
                              ChoiceChip(
                                label: Text(t),
                                selected: type == t,
                                onSelected: (_) => setState(() => type = t),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: description,
                        maxLines: 4,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi acara',
                          alignLabelWithHint: true,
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
                        'Waktu',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('event-start'),
                            onPressed: () async {
                              final picked = await pickFutureDateTime(
                                context,
                                initial: startAt,
                              );
                              if (picked != null) {
                                setState(() => startAt = picked);
                              }
                            },
                            icon: const Icon(Icons.event_outlined, size: 18),
                            label: Text(
                              startAt == null
                                  ? 'Mulai acara'
                                  : formatIdDate(startAt),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await pickFutureDateTime(
                                context,
                                initial: endAt ?? startAt,
                              );
                              if (picked != null) {
                                setState(() => endAt = picked);
                              }
                            },
                            icon: const Icon(
                              Icons.event_available_outlined,
                              size: 18,
                            ),
                            label: Text(
                              endAt == null
                                  ? 'Selesai (opsional)'
                                  : formatIdDate(endAt),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await pickFutureDateTime(
                                context,
                                initial: deadline ?? startAt,
                              );
                              if (picked != null) {
                                setState(() => deadline = picked);
                              }
                            },
                            icon: const Icon(Icons.timer_outlined, size: 18),
                            label: Text(
                              deadline == null
                                  ? 'Batas pendaftaran (opsional)'
                                  : formatIdDate(deadline),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppSegmentedControl<String>(
                        key: const ValueKey('event-mode-switch'),
                        segments: const [
                          ButtonSegment(value: 'Online', label: Text('Online')),
                          ButtonSegment(
                            value: 'Di kantor',
                            label: Text('Di kantor'),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (value) =>
                            setState(() => mode = value.first),
                      ),
                      const SizedBox(height: 10),
                      if (mode == 'Online')
                        TextFormField(
                          controller: link,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Tautan acara (HTTPS)',
                            hintText: 'https://meet.example.com/acara',
                          ),
                          validator: (v) {
                            if (mode != 'Online') return null;
                            if ((v ?? '').trim().isEmpty) {
                              return 'Isi tautan acara.';
                            }
                            return safeExternalUri(v ?? '') == null
                                ? 'Gunakan tautan HTTPS yang valid.'
                                : null;
                          },
                        )
                      else
                        TextFormField(
                          controller: location,
                          maxLength: 250,
                          decoration: const InputDecoration(
                            labelText: 'Lokasi acara',
                          ),
                          validator: (v) {
                            if (mode != 'Di kantor') return null;
                            return (v ?? '').trim().isEmpty
                                ? 'Isi lokasi acara.'
                                : null;
                          },
                        ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: capacity,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Kapasitas peserta (0 = tanpa batas)',
                          prefixIcon: Icon(Icons.people_outline_rounded),
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n < 0 || n > 10000) {
                            return 'Isi angka 0–10000.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                if (jobs.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lowongan terkait (opsional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final job in jobs)
                              FilterChip(
                                label: Text(job.title),
                                selected: jobIds.contains(job.id),
                                onSelected: (value) => setState(() {
                                  value
                                      ? jobIds.add(job.id)
                                      : jobIds.remove(job.id);
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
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
                key: const ValueKey('event-save'),
                onPressed: busy ? null : _save,
                child: Text(
                  busy
                      ? 'Menyimpan...'
                      : (widget.existing == null
                            ? 'Terbitkan acara'
                            : 'Simpan perubahan'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EventManagePage extends StatelessWidget {
  const EventManagePage({
    super.key,
    required this.store,
    required this.eventId,
  });
  final JobStore store;
  final String eventId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final event = store.features.eventById(eventId);
      if (event == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Kelola Acara')),
          body: const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Acara tidak ditemukan',
            message: 'Acara ini mungkin sudah dihapus.',
          ),
        );
      }
      final regs = store.features.registrationsForEvent(eventId);
      final cancelled = event['status'] == 'cancelled';
      return FeatureScaffold(
        title: 'Kelola Acara',
        children: [
          PageTitle(
            '${event['title']}',
            subtitle:
                '${event['type']} · ${formatIdDateFromString('${event['startAt']}')} · ${event['mode']}',
            trailing: StatusBadge(
              cancelled ? 'Dibatalkan' : 'Terbit',
              tone: cancelled ? BadgeTone.danger : BadgeTone.success,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => pushFeature(
                  context,
                  EventFormPage(store: store, existing: event),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ubah acara'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('event-export'),
                onPressed: regs.isEmpty
                    ? null
                    : () async {
                        try {
                          await shareDocument(
                            context,
                            eventAttendeesCsv(regs),
                            'Peserta-${'${event['title']}'.replaceAll(' ', '-')}.csv',
                            'text/csv',
                          );
                        } catch (_) {
                          if (context.mounted) {
                            showSnack(
                              context,
                              'CSV peserta belum dapat dibagikan.',
                            );
                          }
                        }
                      },
                icon: const Icon(Icons.table_view_outlined, size: 18),
                label: const Text('Ekspor CSV peserta'),
              ),
              if (!cancelled)
                TextButton.icon(
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: 'Batalkan acara?',
                      message:
                          'Acara tidak lagi tampil untuk pencari kerja. Peserta yang sudah mendaftar tetap melihat status dibatalkan.',
                      confirmLabel: 'Batalkan acara',
                      destructive: true,
                    );
                    if (ok) {
                      await store.features.cancelEvent(eventId);
                      if (context.mounted) {
                        showSnack(context, 'Acara dibatalkan.');
                      }
                    }
                  },
                  style: TextButton.styleFrom(foregroundColor: dangerColor),
                  icon: const Icon(Icons.event_busy_outlined, size: 18),
                  label: const Text('Batalkan acara'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SectionHeader(
            'Peserta (${regs.where((r) => r['status'] != 'cancelled').length})',
            subtitle:
                'Check-in dengan mencocokkan kode tiket atau nama peserta.',
          ),
          const SizedBox(height: 8),
          if (regs.isEmpty)
            const EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Belum ada peserta',
              message:
                  'Peserta yang mendaftar dari akun pelamar akan muncul di sini beserta kode tiketnya.',
            )
          else
            for (final reg in regs) ...[
              AppCard(
                padding: const EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${reg['name'] ?? 'Peserta'}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${reg['code']} · ${reg['email'] ?? ''}',
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusBadge(
                                switch ('${reg['status']}') {
                                  'registered' => 'Terdaftar',
                                  'waitlisted' => 'Waitlist',
                                  'cancelled' => 'Batal',
                                  _ => '${reg['status']}',
                                },
                                tone: switch ('${reg['status']}') {
                                  'registered' => BadgeTone.success,
                                  'waitlisted' => BadgeTone.warning,
                                  _ => BadgeTone.neutral,
                                },
                              ),
                              if (reg['checkedInAt'] != null)
                                const StatusBadge(
                                  'Sudah check-in',
                                  tone: BadgeTone.info,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (reg['status'] == 'registered' &&
                        reg['checkedInAt'] == null &&
                        !cancelled)
                      OutlinedButton(
                        onPressed: () async {
                          try {
                            await store.features.checkInRegistration(
                              '${reg['id']}',
                            );
                            if (context.mounted) {
                              showSnack(
                                context,
                                '${reg['name']} berhasil check-in.',
                              );
                            }
                          } on FormatException catch (e) {
                            if (context.mounted) showSnack(context, e.message);
                          }
                        },
                        child: const Text('Check-in'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      );
    },
  );
}
