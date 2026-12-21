import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/job.dart';
import 'exports.dart';
import 'job_store.dart';

/// Pertanyaan latihan wawancara disusun dari isi lowongan. Bukan bocoran.
List<Map<String, String>> interviewQuestionsFor(Job job) {
  final text = '${job.title} ${job.tags.join(' ')} ${job.plainDescription}'
      .toLowerCase();
  final questions = <Map<String, String>>[
    {
      'category': 'Pembuka',
      'question':
          'Ceritakan tentang dirimu dan alasanmu tertarik pada posisi ${job.title}.',
    },
    {
      'category': 'Pembuka',
      'question': 'Apa yang membuatmu tertarik bekerja di ${job.company}?',
    },
  ];
  const technical = <String, String>{
    'flutter': 'Bagaimana kamu mengatur state dan lifecycle widget di Flutter?',
    'dart': 'Apa fitur Dart yang paling kamu andalkan untuk kode yang aman?',
    'sql': 'Bagaimana cara kamu mendiagnosis query SQL yang lambat?',
    'excel': 'Bagaimana kamu memastikan laporan Excel akurat dan mudah dibaca?',
    'figma': 'Bagaimana alur kerjamu dari wireframe hingga prototipe di Figma?',
    'design':
        'Ceritakan proses desain yang kamu gunakan untuk menyelesaikan masalah pengguna.',
    'data':
        'Bagaimana kamu memvalidasi temuan data sebelum mengambil keputusan?',
    'marketing':
        'Bagaimana kamu mengukur keberhasilan sebuah kampanye digital?',
    'content':
        'Bagaimana kamu menyusun konten yang sesuai dengan audiens target?',
    'product':
        'Bagaimana kamu memprioritaskan fitur ketika sumber daya terbatas?',
    'qa': 'Bagaimana kamu merancang skenario pengujian untuk fitur baru?',
    'hr': 'Bagaimana kamu menangani proses rekrutmen yang tenggatnya ketat?',
    'communication':
        'Bagaimana kamu menyampaikan informasi sulit kepada pemangku kepentingan?',
    'komunikasi':
        'Bagaimana kamu menyampaikan informasi sulit kepada pemangku kepentingan?',
  };
  final added = <String>{};
  for (final entry in technical.entries) {
    if (text.contains(entry.key) && added.add(entry.value)) {
      questions.add({'category': 'Teknis', 'question': entry.value});
    }
  }
  for (final tag in job.tags.take(2)) {
    final q = 'Ceritakan pengalaman konkretmu menggunakan ${tag.trim()}.';
    if (added.add(q)) questions.add({'category': 'Teknis', 'question': q});
  }
  questions.addAll([
    {
      'category': 'Perilaku',
      'question':
          'Ceritakan situasi ketika kamu menghadapi tenggat yang ketat.',
    },
    {
      'category': 'Perilaku',
      'question':
          'Ceritakan kesalahan kerja yang pernah kamu buat dan apa yang kamu pelajari.',
    },
    {
      'category': 'Perilaku',
      'question':
          'Ceritakan saat kamu bekerja sama dengan orang yang memiliki cara kerja berbeda.',
    },
    {
      'category': 'Penutup',
      'question':
          'Apa pertanyaanmu tentang tim, target tiga bulan pertama, atau cara kerja di ${job.company}?',
    },
  ]);
  return questions;
}

class InterestDimension {
  const InterestDimension(this.code, this.label, this.description, this.tags);
  final String code;
  final String label;
  final String description;
  final List<String> tags;
}

const interestDimensions = <InterestDimension>[
  InterestDimension(
    'R',
    'Realistic',
    'Senang bekerja dengan alat, benda, data teknis, dan hasil yang konkret.',
    ['Teknik', 'Operasi', 'Produksi', 'Logistik', 'Teknisi', 'Lapangan'],
  ),
  InterestDimension(
    'I',
    'Investigative',
    'Senang menganalisis, meneliti, dan memecahkan masalah yang rumit.',
    ['Data', 'Analisis', 'Riset', 'Engineer', 'Developer', 'SQL', 'Sains'],
  ),
  InterestDimension(
    'A',
    'Artistic',
    'Senang menciptakan karya, desain, cerita, dan ide yang orisinal.',
    ['Desain', 'UI', 'UX', 'Konten', 'Kreatif', 'Marketing', 'Figma'],
  ),
  InterestDimension(
    'S',
    'Social',
    'Senang membantu, mengajar, mendengarkan, dan bekerja bersama orang lain.',
    [
      'HR',
      'Pendidikan',
      'Customer',
      'Komunikasi',
      'Guru',
      'Pelayanan',
      'People',
    ],
  ),
  InterestDimension(
    'E',
    'Enterprising',
    'Senang memimpin, meyakinkan, bernegosiasi, dan mengembangkan usaha.',
    [
      'Marketing',
      'Penjualan',
      'Bisnis',
      'Product',
      'Manajemen',
      'Sales',
      'Project',
    ],
  ),
  InterestDimension(
    'C',
    'Conventional',
    'Senang bekerja teratur dengan data, angka, prosedur, dan detail.',
    ['Administrasi', 'Keuangan', 'Akuntansi', 'QA', 'Operasional', 'Data'],
  ),
];

class InterestQuestion {
  const InterestQuestion(this.dimension, this.text);
  final String dimension;
  final String text;
}

const interestQuestions = <InterestQuestion>[
  InterestQuestion(
    'R',
    'Saya senang memperbaiki atau merakit perangkat dan benda nyata.',
  ),
  InterestQuestion(
    'R',
    'Saya lebih suka pekerjaan yang hasilnya bisa langsung dilihat.',
  ),
  InterestQuestion(
    'R',
    'Saya tertarik menggunakan alat, mesin, atau perkakas teknis.',
  ),
  InterestQuestion(
    'R',
    'Saya nyaman bekerja di lapangan atau lingkungan operasional.',
  ),
  InterestQuestion(
    'R',
    'Saya suka mencari cara praktis untuk membuat sesuatu berfungsi.',
  ),
  InterestQuestion(
    'R',
    'Saya menikmati kegiatan yang membutuhkan ketangkasan fisik atau teknis.',
  ),
  InterestQuestion(
    'I',
    'Saya senang mengurai masalah menjadi bagian-bagian kecil.',
  ),
  InterestQuestion(
    'I',
    'Saya menikmati membaca atau mempelajari hal baru secara mendalam.',
  ),
  InterestQuestion(
    'I',
    'Saya suka menguji dugaan dengan data sebelum mengambil kesimpulan.',
  ),
  InterestQuestion(
    'I',
    'Saya tertarik mencari pola di balik angka atau informasi.',
  ),
  InterestQuestion(
    'I',
    'Saya menikmati pertanyaan rumit yang membutuhkan analisis.',
  ),
  InterestQuestion(
    'I',
    'Saya senang melakukan riset untuk menjawab pertanyaan yang belum jelas.',
  ),
  InterestQuestion(
    'A',
    'Saya mudah menghasilkan banyak ide untuk sebuah proyek.',
  ),
  InterestQuestion(
    'A',
    'Saya menikmati kegiatan menggambar, mendesain, menulis, atau membuat konten.',
  ),
  InterestQuestion(
    'A',
    'Saya suka mencari cara baru yang belum biasa dipakai orang lain.',
  ),
  InterestQuestion(
    'A',
    'Saya peka terhadap tampilan, cerita, dan pengalaman pengguna.',
  ),
  InterestQuestion(
    'A',
    'Saya lebih nyaman bekerja dengan keleluasaan berkreasi.',
  ),
  InterestQuestion(
    'A',
    'Saya senang membuat karya yang bisa dinikmati orang lain.',
  ),
  InterestQuestion('S', 'Saya senang membantu orang lain memahami sesuatu.'),
  InterestQuestion('S', 'Saya mudah memulai percakapan dengan orang baru.'),
  InterestQuestion(
    'S',
    'Saya merasa puas ketika bisa membuat orang lain nyaman.',
  ),
  InterestQuestion('S', 'Saya suka bekerja dalam tim dan berdiskusi bersama.'),
  InterestQuestion(
    'S',
    'Saya bersedia mendengarkan keluhan orang lain dengan sabar.',
  ),
  InterestQuestion(
    'S',
    'Saya tertarik pada pekerjaan yang berdampak langsung bagi orang banyak.',
  ),
  InterestQuestion('E', 'Saya senang memimpin kelompok menuju tujuan bersama.'),
  InterestQuestion(
    'E',
    'Saya nyaman membujuk orang lain agar mendukung sebuah gagasan.',
  ),
  InterestQuestion(
    'E',
    'Saya tertarik mencoba peluang usaha atau proyek baru.',
  ),
  InterestQuestion(
    'E',
    'Saya suka mengambil keputusan ketika situasi belum pasti.',
  ),
  InterestQuestion(
    'E',
    'Saya menikmati persaingan yang sehat untuk mencapai target.',
  ),
  InterestQuestion(
    'E',
    'Saya senang mengatur strategi agar sebuah target tercapai.',
  ),
  InterestQuestion(
    'C',
    'Saya senang membuat jadwal dan mengikuti prosedur yang jelas.',
  ),
  InterestQuestion('C', 'Saya teliti dalam memeriksa detail pekerjaan.'),
  InterestQuestion(
    'C',
    'Saya nyaman bekerja dengan angka, tabel, dan pencatatan.',
  ),
  InterestQuestion(
    'C',
    'Saya suka merapikan berkas dan sistem agar mudah ditemukan.',
  ),
  InterestQuestion(
    'C',
    'Saya lebih tenang jika tugas dan tanggung jawabnya jelas.',
  ),
  InterestQuestion(
    'C',
    'Saya senang menyelesaikan pekerjaan administratif dengan tepat waktu.',
  ),
];

/// Returns dimension code -> 0..100 score.
Map<String, int> scoreInterest(List<int> answers) {
  final totals = <String, int>{for (final d in interestDimensions) d.code: 0};
  final counts = <String, int>{for (final d in interestDimensions) d.code: 0};
  for (var i = 0; i < interestQuestions.length && i < answers.length; i++) {
    final code = interestQuestions[i].dimension;
    totals[code] = totals[code]! + answers[i];
    counts[code] = counts[code]! + 1;
  }
  return {
    for (final d in interestDimensions)
      d.code: counts[d.code] == 0
          ? 0
          : (((totals[d.code]! - counts[d.code]!) / (counts[d.code]! * 4)) *
                    100)
                .round(),
  };
}

String topInterestCode(Map<String, int> scores) {
  final sorted = scores.entries.toList()
    ..sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      return byScore != 0 ? byScore : a.key.compareTo(b.key);
    });
  return sorted.take(3).map((e) => e.key).join();
}

List<Job> recommendedJobsForInterest(
  JobStore store,
  Map<String, dynamic> result,
) {
  final top = '${result['topCode'] ?? ''}'.split('');
  final codes = top.isEmpty
      ? interestDimensions.map((d) => d.code).toList()
      : top;
  final tags = <String>[];
  for (final code in codes) {
    final dim = interestDimensions.where((d) => d.code == code).firstOrNull;
    if (dim != null) tags.addAll(dim.tags.map((t) => t.toLowerCase()));
  }
  final jobs = store.jobs.where((job) {
    final text = job.searchableText;
    return tags.any(text.contains);
  }).toList();
  return (jobs.isEmpty ? store.jobs : jobs).take(5).toList();
}

int parseRupiah(String value) =>
    int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

String formatRupiah(num value) {
  final digits = value.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $digits';
}

int offerMonthly(Map<String, dynamic> offer) {
  final base = (offer['baseSalary'] as num?)?.toInt() ?? 0;
  final allowance = (offer['allowance'] as num?)?.toInt() ?? 0;
  return base + allowance;
}

int offerAnnual(Map<String, dynamic> offer) {
  final bonus = (offer['bonusAnnual'] as num?)?.toInt() ?? 0;
  return offerMonthly(offer) * 12 + bonus;
}

double offerPriorityScore(
  Map<String, dynamic> offer,
  List<Map<String, dynamic>> allOffers,
  Map<String, int> weights,
) {
  final maxMonthly = allOffers
      .map(offerMonthly)
      .fold<int>(0, (a, b) => a > b ? a : b);
  final salary = maxMonthly == 0
      ? 0.0
      : (offerMonthly(offer) / maxMonthly * 100).clamp(0, 100).toDouble();
  final mode = '${offer['workMode'] ?? ''}'.toLowerCase();
  final flexibility = mode.contains('remote')
      ? 100.0
      : mode.contains('hybrid')
      ? 75.0
      : 50.0;
  final growth =
      (((offer['growthRating'] as num?)?.toInt() ?? 3).clamp(1, 5)) * 20.0;
  final location =
      (((offer['locationRating'] as num?)?.toInt() ?? 3).clamp(1, 5)) * 20.0;
  final totalWeight = weights.values.fold<int>(0, (a, b) => a + b);
  if (totalWeight <= 0) return 0;
  final weighted =
      salary * (weights['salary'] ?? 1) +
      flexibility * (weights['flexibility'] ?? 1) +
      growth * (weights['growth'] ?? 1) +
      location * (weights['location'] ?? 1);
  return weighted / totalWeight;
}

/// Checks a one-hour overlap window against other confirmed interviews.
Map<String, dynamic>? findInterviewConflict(
  DateTime start,
  List<Map<String, dynamic>> confirmed,
  String? excludeId,
) {
  for (final item in confirmed) {
    if (excludeId != null && item['id'] == excludeId) continue;
    final raw = item['chosenStart'];
    final other = raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
    if (other == null) continue;
    if (start.difference(other).abs() < const Duration(minutes: 60)) {
      return item;
    }
  }
  return null;
}

String _icsDate(DateTime value) {
  final u = value.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
}

String _icsEscape(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll('\n', r'\n')
    .replaceAll(',', r'\,')
    .replaceAll(';', r'\;');

String buildInterviewIcs({
  required String title,
  required DateTime start,
  required String location,
  required String description,
  String? url,
}) {
  final end = start.add(const Duration(hours: 1));
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//LangkahKerja//Interview//ID',
    'CALSCALE:GREGORIAN',
    'BEGIN:VEVENT',
    'UID:${_icsDate(start)}-${title.hashCode.abs()}@langkahkerja.local',
    'DTSTAMP:${_icsDate(DateTime.now())}',
    'DTSTART:${_icsDate(start)}',
    'DTEND:${_icsDate(end)}',
    'SUMMARY:${_icsEscape(title)}',
    'LOCATION:${_icsEscape(location)}',
    'DESCRIPTION:${_icsEscape(description)}',
    if (url != null && url.isNotEmpty) 'URL:${_icsEscape(url)}',
    'END:VEVENT',
    'END:VCALENDAR',
  ];
  return lines.join('\r\n');
}

pw.TextStyle _pdfBody({bool bold = false}) => pw.TextStyle(
  font: bold ? pw.Font.timesBold() : pw.Font.times(),
  fontSize: 11,
  lineSpacing: 2,
);

pw.Document _pdfDoc() => pw.Document(
  theme: pw.ThemeData.withFont(
    base: pw.Font.times(),
    bold: pw.Font.timesBold(),
    italic: pw.Font.timesItalic(),
    boldItalic: pw.Font.timesBoldItalic(),
  ),
);

Future<Uint8List> buildInterviewPrepPdf(
  JobStore store,
  Job job,
  List<Map<String, dynamic>> stories,
) async {
  final doc = _pdfDoc();
  final questions = interviewQuestionsFor(job);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(44),
      build: (context) => [
        pw.Text(
          'Persiapan Wawancara',
          style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 16),
        ),
        pw.SizedBox(height: 4),
        pw.Text('${job.title} - ${job.company}', style: _pdfBody(bold: true)),
        pw.Text(
          'Disusun sebagai latihan pribadi, bukan bocoran pertanyaan.',
          style: _pdfBody(),
        ),
        pw.SizedBox(height: 14),
        pw.Text('Pertanyaan Latihan', style: _pdfBody(bold: true)),
        pw.SizedBox(height: 4),
        for (final q in questions)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Text(
              '[${q['category']}] ${q['question']}',
              style: _pdfBody(),
            ),
          ),
        if (stories.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Text('Cerita STAR', style: _pdfBody(bold: true)),
          for (final story in stories.take(5)) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              '${story['title'] ?? 'Cerita'}',
              style: _pdfBody(bold: true),
            ),
            pw.Text('S: ${story['situation'] ?? ''}', style: _pdfBody()),
            pw.Text('T: ${story['task'] ?? ''}', style: _pdfBody()),
            pw.Text('A: ${story['action'] ?? ''}', style: _pdfBody()),
            pw.Text('R: ${story['result'] ?? ''}', style: _pdfBody()),
          ],
        ],
        pw.SizedBox(height: 10),
        pw.Text('Pertanyaan untuk Pewawancara', style: _pdfBody(bold: true)),
        pw.Text(
          '- Apa ukuran keberhasilan pada tiga bulan pertama?\n- Bagaimana alur kerja dan komunikasi tim?\n- Apa tantangan terbesar posisi ini saat ini?',
          style: _pdfBody(),
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> buildInterestResultPdf(
  JobStore store,
  Map<String, dynamic> result,
) async {
  final doc = _pdfDoc();
  final scores = <String, dynamic>{};
  if (result['scores'] is Map) {
    scores.addAll(Map<String, dynamic>.from(result['scores'] as Map));
  }
  final name = store.name.trim().isEmpty
      ? (store.currentUser?.name ?? 'Pencari Kerja')
      : store.name.trim();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(44),
      build: (context) => [
        pw.Text(
          'Hasil Tes Minat Karier',
          style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 16),
        ),
        pw.Text(name, style: _pdfBody(bold: true)),
        pw.Text('Kode Holland: ${result['topCode'] ?? '-'}', style: _pdfBody()),
        pw.SizedBox(height: 12),
        for (final dim in interestDimensions)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${dim.code} - ${dim.label}: ${scores[dim.code] ?? 0}',
                  style: _pdfBody(bold: true),
                ),
                pw.Text(dim.description, style: _pdfBody()),
              ],
            ),
          ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Hasil ini adalah alat eksplorasi diri dan bukan diagnosis psikologis.',
          style: _pdfBody(),
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> buildOfferSummaryPdf(Map<String, dynamic> offer) async {
  final doc = _pdfDoc();
  final benefits = (offer['benefits'] as List? ?? const []).join(', ');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (context) => [
        pw.Text(
          'Ringkasan Penawaran Kerja',
          style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 16),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Posisi: ${offer['position'] ?? job(offer)}',
          style: _pdfBody(bold: true),
        ),
        pw.Text('Perusahaan: ${offer['company'] ?? '-'}', style: _pdfBody()),
        pw.Text(
          'Kandidat: ${offer['candidateName'] ?? '-'}',
          style: _pdfBody(),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Gaji pokok: ${formatRupiah((offer['baseSalary'] as num?) ?? 0)}',
          style: _pdfBody(),
        ),
        pw.Text(
          'Tunjangan bulanan: ${formatRupiah((offer['allowance'] as num?) ?? 0)}',
          style: _pdfBody(),
        ),
        pw.Text(
          'Bonus tahunan: ${formatRupiah((offer['bonusAnnual'] as num?) ?? 0)}',
          style: _pdfBody(),
        ),
        pw.Text(
          'Total bulanan (sebelum pajak): ${formatRupiah(offerMonthly(offer))}',
          style: _pdfBody(bold: true),
        ),
        pw.Text(
          'Total tahunan (sebelum pajak): ${formatRupiah(offerAnnual(offer))}',
          style: _pdfBody(bold: true),
        ),
        pw.Text('Mode kerja: ${offer['workMode'] ?? '-'}', style: _pdfBody()),
        pw.Text(
          'Tanggal mulai: ${offer['startDate'] ?? '-'}',
          style: _pdfBody(),
        ),
        pw.Text(
          'Batas respons: ${offer['expiresAt'] ?? '-'}',
          style: _pdfBody(),
        ),
        if (benefits.isNotEmpty)
          pw.Text('Tunjangan: $benefits', style: _pdfBody()),
        if ('${offer['notes'] ?? ''}'.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text('Catatan: ${offer['notes']}', style: _pdfBody()),
        ],
        pw.SizedBox(height: 14),
        pw.Text(
          'Status: ${offer['status'] ?? '-'}',
          style: _pdfBody(bold: true),
        ),
        pw.Text(
          'Dokumen ini adalah ringkasan penawaran, bukan kontrak kerja.',
          style: _pdfBody(),
        ),
      ],
    ),
  );
  return doc.save();
}

String job(Map<String, dynamic> offer) => '${offer['jobTitle'] ?? '-'}';

String eventAttendeesCsv(List<Map<String, dynamic>> registrations) {
  final rows = <List<String>>[
    ['Kode', 'Nama', 'Email', 'Status', 'Terdaftar', 'Check-in'],
  ];
  for (final r in registrations) {
    rows.add([
      '${r['code'] ?? ''}',
      '${r['name'] ?? ''}',
      '${r['email'] ?? ''}',
      '${r['status'] ?? ''}',
      '${r['registeredAt'] ?? ''}',
      '${r['checkedInAt'] ?? ''}',
    ]);
  }
  return '\uFEFF${rows.map((row) => row.map(csvCell).join(',')).join('\r\n')}';
}
