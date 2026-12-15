import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/career_services.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

String _offerStatusLabel(String status) => switch (status) {
  'sent' => 'Menunggu jawabanmu',
  'countered' => 'Usulan sedang ditinjau',
  'accepted' => 'Diterima',
  'declined' => 'Ditolak',
  'withdrawn' => 'Ditarik perusahaan',
  'expired' => 'Kedaluwarsa',
  'external' => 'Catatan pribadi',
  _ => status,
};

class OffersPage extends StatefulWidget {
  const OffersPage({super.key, required this.store});
  final JobStore store;

  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> {
  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final offers = features.offers as List<Map<String, dynamic>>;
      final active = offers
          .where((o) => o['status'] != 'withdrawn' && o['status'] != 'expired')
          .toList();
      return FeatureScaffold(
        title: 'Penawaran Kerja',
        children: [
          PageTitle(
            'Penawaran Kerja',
            subtitle: 'Bandingkan penawaran dan siapkan langkah negosiasi.',
            trailing: TextButton.icon(
              onPressed: () => pushFeature(
                context,
                OfferFormPage(store: store, external: true),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Catat'),
            ),
          ),
          const SizedBox(height: 12),
          if (active.length >= 2) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    pushFeature(context, OfferComparisonPage(store: store)),
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: Text('Bandingkan penawaran (${active.length})'),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (offers.isEmpty)
            EmptyState(
              icon: Icons.request_quote_outlined,
              title: 'Belum ada penawaran kerja',
              message:
                  'Penawaran dari perusahaan lewat LangkahKerja akan muncul di sini. Kamu juga bisa mencatat penawaran dari luar aplikasi untuk dibandingkan.',
              actionLabel: 'Catat penawaran luar',
              onAction: () => pushFeature(
                context,
                OfferFormPage(store: store, external: true),
              ),
            )
          else
            for (final offer in active) ...[
              _OfferCardMini(offer: offer, store: store),
              const SizedBox(height: 10),
            ],
          if (offers.any(
            (o) => o['status'] == 'withdrawn' || o['status'] == 'expired',
          )) ...[
            const SizedBox(height: 8),
            const SectionHeader('Tidak aktif'),
            const SizedBox(height: 8),
            for (final offer in offers.where(
              (o) => o['status'] == 'withdrawn' || o['status'] == 'expired',
            )) ...[
              _OfferCardMini(offer: offer, store: store),
              const SizedBox(height: 10),
            ],
          ],
          const SizedBox(height: 6),
          const InfoNotice(
            icon: Icons.info_outline_rounded,
            text:
                'Nilai yang dihitung adalah perkiraan kotor sebelum pajak. Bandingkan juga benefit dan prospek kerja, bukan hanya angka.',
          ),
        ],
      );
    },
  );
}

class _OfferCardMini extends StatelessWidget {
  const _OfferCardMini({required this.offer, required this.store});
  final Map<String, dynamic> offer;
  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final status = '${offer['status'] ?? ''}';
    final accepted = status == 'accepted';
    return AppCard(
      padding: const EdgeInsets.all(15),
      onTap: () => pushFeature(
        context,
        OfferDetailPage(store: store, offerId: '${offer['id']}'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${offer['position'] ?? '-'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${offer['company'] ?? '-'} · ${offer['workMode'] ?? '-'}',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                _offerStatusLabel(status),
                tone: accepted
                    ? BadgeTone.success
                    : status == 'declined' ||
                          status == 'expired' ||
                          status == 'withdrawn'
                    ? BadgeTone.danger
                    : status == 'sent' || status == 'countered'
                    ? BadgeTone.warning
                    : BadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${formatRupiah(offerMonthly(offer))} / bulan',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: plum,
                ),
              ),
              Text(
                '${formatRupiah(offerAnnual(offer))} / tahun',
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
          if (offer['expiresAt'] != null &&
              '${offer['expiresAt']}'.isNotEmpty &&
              ['sent', 'countered'].contains(status))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Batas respons ${formatIdDateFromString('${offer['expiresAt']}')}',
                style: const TextStyle(
                  fontSize: 11,
                  color: warningColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class OfferFormPage extends StatefulWidget {
  const OfferFormPage({
    super.key,
    required this.store,
    this.applicant,
    this.external = false,
  });
  final JobStore store;
  final Map<String, dynamic>? applicant;
  final bool external;

  @override
  State<OfferFormPage> createState() => _OfferFormPageState();
}

class _OfferFormPageState extends State<OfferFormPage> {
  final form = GlobalKey<FormState>();
  late final position = TextEditingController(
    text: widget.external ? '' : '${widget.applicant?['jobTitle'] ?? ''}',
  );
  late final company = TextEditingController();
  late final baseSalary = TextEditingController();
  final allowance = TextEditingController(text: '0');
  final bonusAnnual = TextEditingController(text: '0');
  final benefits = TextEditingController();
  final notes = TextEditingController();
  String workMode = 'Di kantor';
  DateTime? startDate;
  DateTime? expiresAt;
  int growthRating = 3;
  int locationRating = 3;
  bool busy = false;
  bool dirty = false;

  @override
  void dispose() {
    for (final c in [
      position,
      company,
      baseSalary,
      allowance,
      bonusAnnual,
      benefits,
      notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate({required bool expiry}) async {
    final now = DateTime.now();
    final initial = expiry
        ? (expiresAt ?? now.add(const Duration(days: 7)))
        : (startDate ?? now.add(const Duration(days: 14)));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null) return;
    setState(() {
      if (expiry) {
        expiresAt = DateTime(date.year, date.month, date.day, 23, 59);
      } else {
        startDate = date;
      }
      dirty = true;
    });
  }

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    if (expiresAt == null) {
      showSnack(context, 'Pilih batas respons penawaran.');
      return;
    }
    setState(() => busy = true);
    try {
      final benefitList = benefits.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(10)
          .toList();
      if (widget.external) {
        await widget.store.features.addExternalOffer(
          position: position.text.trim(),
          company: company.text.trim(),
          baseSalary: parseRupiah(baseSalary.text),
          allowance: parseRupiah(allowance.text),
          bonusAnnual: parseRupiah(bonusAnnual.text),
          benefits: benefitList,
          workMode: workMode,
          startDate: startDate,
          expiresAt: expiresAt,
          notes: notes.text.trim(),
          growthRating: growthRating,
          locationRating: locationRating,
        );
      } else {
        final applicant = widget.applicant!;
        await widget.store.features.createOffer(
          jobId: '${applicant['jobId'] ?? ''}',
          applicantId: '${applicant['id'] ?? ''}',
          seekerId: applicant['applicantUserId'] as String?,
          jobTitle: '${applicant['jobTitle'] ?? position.text.trim()}',
          candidateName: '${applicant['candidateName'] ?? 'Pelamar'}',
          position: position.text.trim(),
          baseSalary: parseRupiah(baseSalary.text),
          allowance: parseRupiah(allowance.text),
          bonusAnnual: parseRupiah(bonusAnnual.text),
          benefits: benefitList,
          workMode: workMode,
          startDate: startDate ?? DateTime.now().add(const Duration(days: 14)),
          expiresAt: expiresAt!,
          notes: notes.text.trim(),
          growthRating: growthRating,
          locationRating: locationRating,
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
              widget.external
                  ? 'Penawaran luar dicatat.'
                  : 'Penawaran kerja dikirim.',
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
      showSnack(context, 'Penawaran belum dapat disimpan. Coba lagi.');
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
        message: 'Isian penawaran yang belum disimpan akan hilang.',
        confirmLabel: 'Buang',
        destructive: true,
      );
      if (discard && mounted) navigator.pop();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.external ? 'Catat Penawaran Luar' : 'Kirim Penawaran Kerja',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                if (widget.external)
                  const InfoNotice(
                    icon: Icons.lock_outline_rounded,
                    text:
                        'Penawaran luar hanya tersimpan untukmu dan dipakai sebagai pembanding. Perusahaan tidak dapat melihatnya.',
                  )
                else
                  InfoNotice(
                    icon: Icons.person_outline_rounded,
                    text:
                        'Dikirim kepada ${widget.applicant?['candidateName'] ?? 'pelamar'} untuk posisi ${widget.applicant?['jobTitle'] ?? ''}.',
                  ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    children: [
                      TextFormField(
                        key: const ValueKey('offer-position'),
                        controller: position,
                        maxLength: 120,
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Posisi yang ditawarkan',
                        ),
                        validator: (v) =>
                            v?.trim().isNotEmpty == true ? null : 'Isi posisi.',
                      ),
                      if (widget.external)
                        TextFormField(
                          key: const ValueKey('offer-company'),
                          controller: company,
                          maxLength: 120,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: const InputDecoration(
                            labelText: 'Nama perusahaan',
                          ),
                          validator: (v) => v?.trim().isNotEmpty == true
                              ? null
                              : 'Isi nama perusahaan.',
                        ),
                      TextFormField(
                        key: const ValueKey('offer-base'),
                        controller: baseSalary,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Gaji pokok per bulan (Rp)',
                          prefixText: 'Rp ',
                        ),
                        validator: (v) {
                          final n = parseRupiah(v ?? '');
                          return n > 0
                              ? null
                              : 'Masukkan gaji pokok lebih dari nol.';
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: allowance,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() => dirty = true),
                              decoration: const InputDecoration(
                                labelText: 'Tunjangan / bulan',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: bonusAnnual,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() => dirty = true),
                              decoration: const InputDecoration(
                                labelText: 'Bonus / tahun',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: benefits,
                        maxLength: 400,
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Benefit (pisahkan dengan koma)',
                          hintText: 'Asuransi kesehatan, BPJS, Laptop',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final mode in const [
                              'Di kantor',
                              'Hybrid',
                              'Remote',
                            ])
                              ChoiceChip(
                                label: Text(mode),
                                selected: workMode == mode,
                                onSelected: (_) => setState(() {
                                  workMode = mode;
                                  dirty = true;
                                }),
                              ),
                          ],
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
                        'Tanggal',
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
                            onPressed: () => _pickDate(expiry: false),
                            icon: const Icon(
                              Icons.event_available_outlined,
                              size: 18,
                            ),
                            label: Text(
                              startDate == null
                                  ? 'Tanggal mulai'
                                  : formatIdDate(startDate, withTime: false),
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('offer-expiry'),
                            onPressed: () => _pickDate(expiry: true),
                            icon: const Icon(Icons.timer_outlined, size: 18),
                            label: Text(
                              expiresAt == null
                                  ? 'Batas respons'
                                  : formatIdDate(expiresAt, withTime: false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Penilaian pribadi (untuk perbandingan)',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      const SizedBox(height: 6),
                      RatingSelector(
                        label: 'Prospek pengembangan karier',
                        value: growthRating,
                        onChanged: (v) => setState(() {
                          growthRating = v;
                          dirty = true;
                        }),
                      ),
                      RatingSelector(
                        label: 'Kenyamanan lokasi / komuter',
                        value: locationRating,
                        onChanged: (v) => setState(() {
                          locationRating = v;
                          dirty = true;
                        }),
                      ),
                      TextFormField(
                        controller: notes,
                        maxLines: 3,
                        maxLength: 1000,
                        onChanged: (_) => setState(() => dirty = true),
                        decoration: const InputDecoration(
                          labelText: 'Catatan (opsional)',
                          alignLabelWithHint: true,
                        ),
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
                key: const ValueKey('offer-save'),
                onPressed: busy ? null : _save,
                child: Text(
                  busy
                      ? 'Menyimpan...'
                      : (widget.external
                            ? 'Simpan penawaran'
                            : 'Kirim penawaran'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class OfferDetailPage extends StatefulWidget {
  const OfferDetailPage({
    super.key,
    required this.store,
    required this.offerId,
  });
  final JobStore store;
  final String offerId;

  @override
  State<OfferDetailPage> createState() => _OfferDetailPageState();
}

class _OfferDetailPageState extends State<OfferDetailPage> {
  JobStore get store => widget.store;
  dynamic get features => store.features;
  bool busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) showSnack(context, success);
    } on FormatException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Tindakan belum berhasil. Coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _accept(Map<String, dynamic> offer) async {
    final ok = await confirmAction(
      context,
      title: 'Terima penawaran ini?',
      message:
          'Status lamaran akan diperbarui menjadi Diterima. Pastikan kamu sudah mempertimbangkan isinya.',
      confirmLabel: 'Terima',
    );
    if (ok == true) {
      await _run(
        () => features.seekerRespondOffer('${offer['id']}', action: 'accept'),
        'Penawaran diterima.',
      );
    }
  }

  Future<void> _decline(Map<String, dynamic> offer) async {
    final ok = await confirmAction(
      context,
      title: 'Tolak penawaran?',
      message:
          'Perusahaan akan melihat bahwa kamu menolak penawaran ini. Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Tolak',
      destructive: true,
    );
    if (ok == true) {
      await _run(
        () => features.seekerRespondOffer('${offer['id']}', action: 'decline'),
        'Penawaran ditolak.',
      );
    }
  }

  Future<void> _counter(Map<String, dynamic> offer) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CounterSheet(offer: offer),
    );
    if (result == null) return;
    await _run(
      () => features.seekerRespondOffer(
        '${offer['id']}',
        action: 'counter',
        counterSalary: result['salary'] as int,
        counterStartDate: result['startDate'] as DateTime?,
        counterNote: '${result['note'] ?? ''}',
      ),
      'Usulan perubahan dikirim ke perusahaan.',
    );
  }

  Future<void> _share(Map<String, dynamic> offer) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await buildOfferSummaryPdf(offer);
      if (!mounted) return;
      await sharePdfDocument(
        context,
        bytes,
        'Ringkasan-Penawaran-${offer['company'] ?? 'Kerja'}.pdf'.replaceAll(
          ' ',
          '-',
        ),
      );
    } catch (_) {
      if (mounted) showSnack(context, 'PDF belum dapat dibuat.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final offer = (features.offers as List<Map<String, dynamic>>)
          .where((o) => o['id'] == widget.offerId)
          .firstOrNull;
      if (offer == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Penawaran Kerja')),
          body: const EmptyState(
            icon: Icons.request_quote_outlined,
            title: 'Penawaran tidak ditemukan',
            message: 'Penawaran ini mungkin sudah dihapus.',
          ),
        );
      }
      final status = '${offer['status'] ?? ''}';
      final counter = offer['counter'] is Map
          ? Map<String, dynamic>.from(offer['counter'] as Map)
          : null;
      final history = (offer['history'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      final canRespond = status == 'sent';
      return FeatureScaffold(
        title: 'Detail Penawaran',
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${offer['position']}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${offer['company']}',
                  style: const TextStyle(fontSize: 13, color: muted),
                ),
                const SizedBox(height: 10),
                StatusBadge(
                  _offerStatusLabel(status),
                  tone: status == 'accepted'
                      ? BadgeTone.success
                      : status == 'declined' ||
                            status == 'withdrawn' ||
                            status == 'expired'
                      ? BadgeTone.danger
                      : status == 'sent' || status == 'countered'
                      ? BadgeTone.warning
                      : BadgeTone.neutral,
                ),
                const SizedBox(height: 14),
                LabelValue(
                  'Gaji pokok',
                  '${formatRupiah((offer['baseSalary'] as num?) ?? 0)} / bulan',
                ),
                LabelValue(
                  'Tunjangan',
                  '${formatRupiah((offer['allowance'] as num?) ?? 0)} / bulan',
                ),
                LabelValue(
                  'Bonus tahunan',
                  formatRupiah((offer['bonusAnnual'] as num?) ?? 0),
                ),
                LabelValue(
                  'Total bulanan',
                  '${formatRupiah(offerMonthly(offer))} (sebelum pajak)',
                ),
                LabelValue(
                  'Total tahunan',
                  '${formatRupiah(offerAnnual(offer))} (sebelum pajak)',
                ),
                LabelValue('Mode kerja', '${offer['workMode'] ?? '-'}'),
                LabelValue(
                  'Benefit',
                  (offer['benefits'] as List? ?? const []).join(', '),
                ),
                LabelValue(
                  'Tanggal mulai',
                  offer['startDate'] == null || '${offer['startDate']}'.isEmpty
                      ? '-'
                      : formatIdDateFromString(
                          '${offer['startDate']}',
                          withTime: false,
                        ),
                ),
                LabelValue(
                  'Batas respons',
                  offer['expiresAt'] == null || '${offer['expiresAt']}'.isEmpty
                      ? '-'
                      : formatIdDateFromString('${offer['expiresAt']}'),
                ),
                if ('${offer['notes'] ?? ''}'.trim().isNotEmpty)
                  LabelValue('Catatan', '${offer['notes']}'),
              ],
            ),
          ),
          if (counter != null) ...[
            const SizedBox(height: 12),
            AppCard(
              color: warningSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Usulan perubahanmu',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  LabelValue(
                    'Gaji usulan',
                    '${formatRupiah((counter['baseSalary'] as num?) ?? 0)} / bulan',
                  ),
                  LabelValue(
                    'Tanggal mulai usulan',
                    counter['startDate'] == null
                        ? '-'
                        : formatIdDateFromString(
                            '${counter['startDate']}',
                            withTime: false,
                          ),
                  ),
                  LabelValue('Catatan', '${counter['note'] ?? ''}'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (canRespond) ...[
            FilledButton.icon(
              key: const ValueKey('offer-accept'),
              onPressed: busy ? null : () => _accept(offer),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Terima penawaran'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: busy ? null : () => _counter(offer),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Ajukan perubahan'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: busy ? null : () => _decline(offer),
              style: TextButton.styleFrom(foregroundColor: dangerColor),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Tolak penawaran'),
            ),
          ] else if (status == 'external') ...[
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      final ok = await confirmAction(
                        context,
                        title: 'Hapus catatan penawaran?',
                        message:
                            'Catatan ini akan dihapus dari daftar perbandinganmu.',
                        confirmLabel: 'Hapus',
                        destructive: true,
                      );
                      if (ok == true && mounted) {
                        await _run(
                          () => features.seekerRespondOffer(
                            '${offer['id']}',
                            action: 'withdraw_external',
                          ),
                          'Catatan penawaran dihapus.',
                        );
                        if (mounted) navigator.pop();
                      }
                    },
              style: TextButton.styleFrom(foregroundColor: dangerColor),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Hapus catatan'),
            ),
          ] else if (status == 'countered')
            const InfoNotice(
              icon: Icons.hourglass_top_rounded,
              text:
                  'Perusahaan sedang meninjau usulanmu. Kamu akan melihat pembaruan di halaman ini.',
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : () => _share(offer),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('PDF ringkasan'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text:
                          'Penawaran ${offer['position']} di ${offer['company']}: ${formatRupiah(offerMonthly(offer))}/bulan + ${formatRupiah(offerAnnual(offer))}/tahun (sebelum pajak), mode ${offer['workMode']}.',
                    ),
                  );
                  if (context.mounted) {
                    showSnack(context, 'Ringkasan disalin ke clipboard.');
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Salin ringkasan'),
              ),
            ],
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHeader('Riwayat negosiasi'),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in history.reversed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_historyLabel('${item['type'] ?? ''}')} · ${formatIdDateFromString('${item['at'] ?? ''}')}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if ('${item['note'] ?? ''}'.trim().isNotEmpty)
                            Text(
                              '${item['note']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                                height: 1.4,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );

  String _historyLabel(String type) => switch (type) {
    'sent' => 'Penawaran dikirim',
    'accepted' => 'Penawaran diterima',
    'declined' => 'Penawaran ditolak',
    'countered' => 'Pelamar mengajukan perubahan',
    'counter_accepted' => 'Perusahaan menerima usulan',
    'counter_rejected' => 'Perusahaan menolak usulan',
    'withdrawn' => 'Penawaran ditarik',
    'recorded' => 'Dicatat pelamar',
    _ => type,
  };
}

class _CounterSheet extends StatefulWidget {
  const _CounterSheet({required this.offer});
  final Map<String, dynamic> offer;

  @override
  State<_CounterSheet> createState() => _CounterSheetState();
}

class _CounterSheetState extends State<_CounterSheet> {
  late final salary = TextEditingController(
    text: '${(widget.offer['baseSalary'] as num?)?.toInt() ?? ''}',
  );
  late final note = TextEditingController();
  DateTime? startDate;
  String? error;

  @override
  void dispose() {
    salary.dispose();
    note.dispose();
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ajukan perubahan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Usulan akan ditinjau perusahaan sebelum penawaran berlaku.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('counter-salary'),
            controller: salary,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Gaji pokok usulan (Rp)',
              errorText: error,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: startDate ?? now.add(const Duration(days: 14)),
                firstDate: DateTime(now.year, now.month, now.day),
                lastDate: now.add(const Duration(days: 730)),
              );
              if (picked != null) setState(() => startDate = picked);
            },
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text(
              startDate == null
                  ? 'Usulan tanggal mulai (opsional)'
                  : formatIdDate(startDate, withTime: false),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: note,
            maxLines: 3,
            maxLength: 600,
            decoration: const InputDecoration(
              labelText: 'Alasan / catatan usulan',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const ValueKey('counter-submit'),
            onPressed: () {
              final value = parseRupiah(salary.text);
              if (value <= 0) {
                setState(() => error = 'Masukkan gaji usulan lebih dari nol.');
                return;
              }
              Navigator.pop(context, {
                'salary': value,
                'startDate': startDate,
                'note': note.text.trim(),
              });
            },
            child: const Text('Kirim usulan'),
          ),
        ],
      ),
    ),
  );
}

class OfferComparisonPage extends StatefulWidget {
  const OfferComparisonPage({super.key, required this.store});
  final JobStore store;

  @override
  State<OfferComparisonPage> createState() => _OfferComparisonPageState();
}

class _OfferComparisonPageState extends State<OfferComparisonPage> {
  final Set<String> _selected = {};
  final Map<String, int> _weights = {
    'salary': 2,
    'flexibility': 2,
    'growth': 1,
    'location': 1,
  };

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void initState() {
    super.initState();
    final offers = store.features.offers;
    for (final o
        in offers
            .where(
              (o) => o['status'] != 'withdrawn' && o['status'] != 'expired',
            )
            .take(3)) {
      _selected.add('${o['id']}');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final all = (features.offers as List<Map<String, dynamic>>)
          .where((o) => o['status'] != 'withdrawn' && o['status'] != 'expired')
          .toList();
      final selected = all
          .where((o) => _selected.contains('${o['id']}'))
          .toList();
      return FeatureScaffold(
        title: 'Bandingkan Penawaran',
        children: [
          const PageTitle(
            'Bandingkan Penawaran',
            subtitle:
                'Pilih 2–3 penawaran, atur prioritas, lalu lihat mana yang paling sesuai denganmu.',
          ),
          const SizedBox(height: 12),
          const Text(
            'Pilih penawaran',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final offer in all)
                FilterChip(
                  label: Text('${offer['position']} · ${offer['company']}'),
                  selected: _selected.contains('${offer['id']}'),
                  onSelected: (value) {
                    if (value && _selected.length >= 3) {
                      showSnack(
                        context,
                        'Maksimal 3 penawaran untuk dibandingkan.',
                      );
                      return;
                    }
                    setState(
                      () => value
                          ? _selected.add('${offer['id']}')
                          : _selected.remove('${offer['id']}'),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Bobot prioritas',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '1 = kurang penting, 3 = sangat penting.',
            style: TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 6),
          for (final entry in const {
            'salary': 'Gaji',
            'flexibility': 'Fleksibilitas kerja',
            'growth': 'Pengembangan karier',
            'location': 'Lokasi / kenyamanan',
          }.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1')),
                      ButtonSegment(value: 2, label: Text('2')),
                      ButtonSegment(value: 3, label: Text('3')),
                    ],
                    selected: {_weights[entry.key] ?? 2},
                    onSelectionChanged: (value) =>
                        setState(() => _weights[entry.key] = value.first),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (selected.length < 2)
            const InfoNotice(
              icon: Icons.compare_arrows_rounded,
              text: 'Pilih minimal dua penawaran untuk melihat perbandingan.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = [
                  for (final offer in selected)
                    _comparisonCard(offer, selected),
                ];
                if (constraints.maxWidth >= 700 && cards.length > 1) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(child: cards[i]),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (final card in cards) ...[
                      card,
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          const SizedBox(height: 8),
          const InfoNotice(
            icon: Icons.info_outline_rounded,
            text:
                'Skor adalah alat bantu sesuai bobot yang kamu tetapkan, bukan keputusan otomatis. Angka dihitung sebelum pajak.',
          ),
        ],
      );
    },
  );

  Widget _comparisonCard(
    Map<String, dynamic> offer,
    List<Map<String, dynamic>> selected,
  ) {
    final score = offerPriorityScore(offer, selected, _weights);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${offer['position']}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          Text(
            '${offer['company']}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Skor prioritas ${score.round()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: plum,
                  ),
                ),
              ),
              StatusBadge('${score.round()}/100'),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: score / 100,
            minHeight: 7,
            borderRadius: BorderRadius.circular(7),
            backgroundColor: lavender,
            color: plum,
          ),
          const SizedBox(height: 10),
          LabelValue('Bulanan', '${formatRupiah(offerMonthly(offer))} (kotor)'),
          LabelValue('Tahunan', '${formatRupiah(offerAnnual(offer))} (kotor)'),
          LabelValue('Mode kerja', '${offer['workMode'] ?? '-'}'),
          LabelValue(
            'Benefit',
            (offer['benefits'] as List? ?? const []).join(', '),
          ),
          LabelValue(
            'Batas respons',
            offer['expiresAt'] == null || '${offer['expiresAt']}'.isEmpty
                ? '-'
                : formatIdDateFromString(
                    '${offer['expiresAt']}',
                    withTime: false,
                  ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            key: ValueKey('growth-${offer['id']}-${offer['growthRating']}'),
            initialValue: ((offer['growthRating'] as num?)?.toInt() ?? 3).clamp(
              1,
              5,
            ),
            decoration: const InputDecoration(
              labelText: 'Prospek karier (1–5)',
              isDense: true,
            ),
            items: [
              for (var i = 1; i <= 5; i++)
                DropdownMenuItem(value: i, child: Text('$i')),
            ],
            onChanged: (value) async {
              await features.updateOfferRatings(
                '${offer['id']}',
                growthRating: value ?? 3,
                locationRating:
                    ((offer['locationRating'] as num?)?.toInt() ?? 3),
              );
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            key: ValueKey('location-${offer['id']}-${offer['locationRating']}'),
            initialValue: ((offer['locationRating'] as num?)?.toInt() ?? 3)
                .clamp(1, 5),
            decoration: const InputDecoration(
              labelText: 'Kenyamanan lokasi (1–5)',
              isDense: true,
            ),
            items: [
              for (var i = 1; i <= 5; i++)
                DropdownMenuItem(value: i, child: Text('$i')),
            ],
            onChanged: (value) async {
              await features.updateOfferRatings(
                '${offer['id']}',
                growthRating: ((offer['growthRating'] as num?)?.toInt() ?? 3),
                locationRating: value ?? 3,
              );
            },
          ),
        ],
      ),
    );
  }
}
