import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/job.dart';
import 'job_store.dart';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String formatIndonesianDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

pw.TextStyle _times({bool bold = false, bool italic = false}) => pw.TextStyle(
  font: bold
      ? (italic ? pw.Font.timesBoldItalic() : pw.Font.timesBold())
      : (italic ? pw.Font.timesItalic() : pw.Font.times()),
  fontSize: 12,
  lineSpacing: 2,
);

pw.Widget _sectionTitle(String title) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
  child: pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.only(bottom: 2),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(width: .8)),
    ),
    child: pw.Text(title.toUpperCase(), style: _times(bold: true)),
  ),
);

pw.Document _newDocument() => pw.Document(
  theme: pw.ThemeData.withFont(
    base: pw.Font.times(),
    bold: pw.Font.timesBold(),
    italic: pw.Font.timesItalic(),
    boldItalic: pw.Font.timesBoldItalic(),
  ),
);

String _contactLine(JobStore store) => [
  if (store.phone.trim().isNotEmpty) store.phone.trim(),
  if (store.currentUser?.email.isNotEmpty == true) store.currentUser!.email,
  if (store.address.trim().isNotEmpty) store.address.trim(),
].join(' · ');

Future<Uint8List> buildCvPdf(JobStore store) async {
  final doc = _newDocument();
  final name = store.name.trim().isEmpty
      ? (store.currentUser?.name ?? 'Pelamar')
      : store.name.trim();
  final contact = _contactLine(store);
  final work = store.workHistory
      .where((item) => (item['role'] ?? '').trim().isNotEmpty)
      .toList();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (context) => [
        pw.Center(
          child: pw.Text(
            name.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: pw.Font.timesBold(),
              fontSize: 16,
              letterSpacing: .6,
            ),
          ),
        ),
        if (contact.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: pw.Center(
              child: pw.Text(
                contact,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: pw.Font.times(), fontSize: 11),
              ),
            ),
          ),
        if (store.summary.trim().isNotEmpty) ...[
          _sectionTitle('Ringkasan'),
          pw.Text(
            store.summary.trim(),
            style: _times(),
            textAlign: pw.TextAlign.justify,
          ),
        ],
        if (work.isNotEmpty) ...[
          _sectionTitle('Riwayat Pekerjaan'),
          for (final item in work)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    (item['role'] ?? '').trim(),
                    style: _times(bold: true),
                  ),
                  pw.Text(
                    [
                      if ((item['company'] ?? '').trim().isNotEmpty)
                        '${item['company']}'.trim(),
                      if ((item['period'] ?? '').trim().isNotEmpty)
                        '${item['period']}'.trim(),
                    ].join(' · '),
                    style: _times(italic: true),
                  ),
                  if ((item['description'] ?? '').trim().isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 2),
                      child: pw.Text(
                        '${item['description']}'.trim(),
                        style: _times(),
                        textAlign: pw.TextAlign.justify,
                      ),
                    ),
                ],
              ),
            ),
        ],
        if (store.education.trim().isNotEmpty) ...[
          _sectionTitle('Pendidikan'),
          pw.Text(store.education.trim(), style: _times()),
        ],
        if (store.skills.trim().isNotEmpty) ...[
          _sectionTitle('Keterampilan'),
          pw.Text(store.skills.trim(), style: _times()),
        ],
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> buildCoverLetterPdf(JobStore store, Job job) async {
  final doc = _newDocument();
  final name = store.name.trim().isEmpty
      ? (store.currentUser?.name ?? 'Pelamar')
      : store.name.trim();
  final email = store.currentUser?.email ?? '';
  final now = DateTime.now();
  final place = store.location.trim().isNotEmpty
      ? store.location.split(',').first.trim()
      : 'Indonesia';
  final companyProfile = store.database.employerProfileForJob(job.id);
  final company = job.company.trim().isEmpty
      ? (companyProfile['name'] ?? 'Perusahaan')
      : job.company.trim();
  final companyAddress = [
    companyProfile['address']?.trim() ?? '',
    if ((companyProfile['address']?.trim() ?? '').isEmpty)
      companyProfile['city']?.trim() ?? '',
  ].firstWhere((value) => value.isNotEmpty, orElse: () => job.location);
  final latestWork = store.workHistory.isNotEmpty
      ? store.workHistory.first
      : null;
  final highlight = store.summary.trim().isNotEmpty
      ? store.summary.trim()
      : latestWork != null && (latestWork['role'] ?? '').trim().isNotEmpty
      ? 'Sebelumnya saya bekerja sebagai ${latestWork['role']} di ${latestWork['company']}.'
      : 'Saya memiliki minat dan keterampilan yang relevan: ${store.skills.trim().isEmpty ? 'siap belajar dan berkontribusi' : store.skills.trim()}.';

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(56, 52, 56, 52),
      build: (context) => [
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '$place, ${formatIndonesianDate(now)}',
            style: _times(),
          ),
        ),
        pw.SizedBox(height: 16),
        pw.Text('Kepada Yth.', style: _times()),
        pw.Text('Tim Rekrutmen', style: _times()),
        pw.Text(company, style: _times(bold: true)),
        pw.Text(companyAddress, style: _times()),
        pw.SizedBox(height: 18),
        pw.Text(
          'Perihal: Lamaran Pekerjaan untuk Posisi ${job.title}',
          style: _times(bold: true),
        ),
        pw.SizedBox(height: 16),
        pw.Text('Dengan hormat,', style: _times()),
        pw.SizedBox(height: 10),
        pw.Text(
          'Saya, $name, dengan ini mengajukan lamaran untuk mengisi posisi ${job.title} di $company. Saya tertarik untuk bergabung dan memberikan kontribusi terbaik bagi tim Anda.',
          style: _times(),
          textAlign: pw.TextAlign.justify,
        ),
        pw.SizedBox(height: 10),
        pw.Text(highlight, style: _times(), textAlign: pw.TextAlign.justify),
        pw.SizedBox(height: 10),
        pw.Text(
          'Sebagai bahan pertimbangan, saya lampirkan curriculum vitae beserta data diri saya. Saya berharap dapat diberikan kesempatan untuk mengikuti proses seleksi dan menjelaskan kemampuan saya lebih lanjut.',
          style: _times(),
          textAlign: pw.TextAlign.justify,
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Demikian surat lamaran ini saya buat dengan sebenar-benarnya. Atas perhatian dan kesempatan yang diberikan, saya ucapkan terima kasih.',
          style: _times(),
          textAlign: pw.TextAlign.justify,
        ),
        pw.SizedBox(height: 22),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Hormat saya,', style: _times()),
              pw.SizedBox(height: 42),
              pw.Text(name, style: _times(bold: true)),
              if (store.phone.trim().isNotEmpty)
                pw.Text(store.phone.trim(), style: _times()),
              if (email.isNotEmpty) pw.Text(email, style: _times()),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}
