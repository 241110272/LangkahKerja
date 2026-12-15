import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/brand.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish});
  final Future<void> Function() onFinish;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int page = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _next() {
    if (page < 2) {
      controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [canvas, Color(0xFFF1F6F1), Color(0xFFE7F0EA)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  const Brand(),
                  const Spacer(),
                  TextButton(
                    key: const ValueKey('onboarding-skip'),
                    onPressed: widget.onFinish,
                    child: const Text('Lewati'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: controller,
                onPageChanged: (value) => setState(() => page = value),
                children: const [
                  _OnboardingPage(
                    eyebrow: 'SELAMAT DATANG DI LANGKAHKERJA',
                    title: 'Langkah kecil,\nmasa depan besar.',
                    description:
                        'Temukan lowongan yang cocok, simpan yang menarik, dan catat setiap langkah lamaranmu dalam satu tempat yang rapi.',
                    illustration: _DiscoverIllustration(),
                  ),
                  _OnboardingPage(
                    eyebrow: 'SATU AKUN, DUA PERAN',
                    title: 'Mau cari kerja\natau cari tim?',
                    description:
                        'Daftar sebagai Pencari Kerja untuk melamar, atau sebagai Perusahaan untuk memasang lowongan dan menemukan kandidat terbaik.',
                    illustration: _RolesIllustration(),
                  ),
                  _OnboardingPage(
                    eyebrow: 'DARI LAMARAN JADI KARIER',
                    title: 'Lamar langsung,\npantau progresnya.',
                    description:
                        'Kirim lamaran langsung ke perusahaan di LangkahKerja. Saat status berubah, catatan dan agendamu ikut tersusun rapi.',
                    illustration: _JourneyIllustration(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < 3; index++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: page == index ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: page == index ? plum : lavender,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey('onboarding-next'),
                      onPressed: _next,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(page == 2 ? 'Mulai sekarang' : 'Lanjut'),
                          const SizedBox(width: 8),
                          Icon(
                            page == 2
                                ? Icons.rocket_launch_outlined
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.illustration,
  });
  final String eyebrow;
  final String title;
  final String description;
  final Widget illustration;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        illustration,
        const SizedBox(height: 26),
        Text(
          eyebrow,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
            color: plum,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 34,
            height: 1.06,
            letterSpacing: -1.6,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(fontSize: 14, height: 1.65, color: muted),
        ),
      ],
    ),
  );
}

class _IllustrationStage extends StatelessWidget {
  const _IllustrationStage({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 285,
    width: double.infinity,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [plum, Color(0xFF1F5749)],
      ),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -40,
          top: -30,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .07),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          left: -30,
          bottom: -40,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: lime.withValues(alpha: .14),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.all(20), child: child),
      ],
    ),
  );
}

class _DiscoverIllustration extends StatelessWidget {
  const _DiscoverIllustration();

  @override
  Widget build(BuildContext context) => _IllustrationStage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: .18)),
          ),
          child: const Row(
            children: [
              Icon(Icons.search_rounded, color: Colors.white70, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cari posisi atau perusahaan',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lavender,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'R',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: plum,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mobile Engineer (Flutter)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Ruang Digital · Bandung',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.bookmark_rounded, color: plum, size: 21),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  _MiniPill('Penuh Waktu', color: lavender),
                  SizedBox(width: 6),
                  _MiniPill('Hybrid', color: Color(0xFFFDE7C8)),
                  SizedBox(width: 6),
                  _MiniPill('Flutter', color: lavender),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: lime,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.trending_up_rounded, size: 17, color: plumDark),
                  SizedBox(width: 6),
                  Text(
                    'Lamaran & agenda terpantau',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: plumDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _MiniPill extends StatelessWidget {
  const _MiniPill(this.label, {required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
  );
}

class _RolesIllustration extends StatelessWidget {
  const _RolesIllustration();

  @override
  Widget build(BuildContext context) => _IllustrationStage(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RolePreview(
          icon: Icons.person_search_rounded,
          title: 'Pencari Kerja',
          subtitle: 'Cari & lamar lowongan',
          accent: lavender,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: lime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'terhubung dalam satu akun',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: plumDark,
              ),
            ),
          ),
        ),
        _RolePreview(
          icon: Icons.business_center_rounded,
          title: 'Perusahaan',
          subtitle: 'Pasang lowongan & kelola pelamar',
          accent: const Color(0xFFFDE7C8),
        ),
      ],
    ),
  );
}

class _RolePreview extends StatelessWidget {
  const _RolePreview({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: plum, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
        const Icon(Icons.check_circle_rounded, color: plum, size: 20),
      ],
    ),
  );
}

class _JourneyIllustration extends StatelessWidget {
  const _JourneyIllustration();

  @override
  Widget build(BuildContext context) => _IllustrationStage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            children: [
              _JourneyStep(
                label: 'Sudah dilamar',
                note: 'Lamaran terkirim ke perusahaan',
                done: true,
              ),
              _JourneyStep(
                label: 'Wawancara',
                note: 'Status dari perusahaan',
                active: true,
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .16),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.balance_rounded, color: lime, size: 19),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ringkasan gaji & fleksibilitas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        const Text(
          'Satu langkah lagi menuju pekerjaan yang lebih seimbang.',
          style: TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    ),
  );
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.label,
    required this.note,
    this.done = false,
    this.active = false,
    this.last = false,
  });
  final String label;
  final String note;
  final bool done;
  final bool active;
  final bool last;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: done
                  ? lavender
                  : active
                  ? lime
                  : canvas,
              shape: BoxShape.circle,
              border: Border.all(color: active ? lime : line),
            ),
            child: Icon(
              done
                  ? Icons.check_rounded
                  : active
                  ? Icons.radio_button_checked_rounded
                  : Icons.circle_outlined,
              size: 14,
              color: plum,
            ),
          ),
          if (!last) Container(width: 2, height: 28, color: line),
        ],
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(note, style: const TextStyle(fontSize: 11, color: muted)),
            ],
          ),
        ),
      ),
    ],
  );
}
