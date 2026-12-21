import 'package:flutter/material.dart';
import '../theme.dart';

/// The single in-app wordmark. Platform launcher icons are generated from the
/// same geometry in `tool/generate_brand_assets.py`.
class Brand extends StatelessWidget {
  const Brand({super.key, this.onDark = false, this.fontSize = 16});
  final bool onDark;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 29,
        height: 32,
        child: CustomPaint(painter: _StepMark(onDark: onDark)),
      ),
      const SizedBox(width: 7),
      Text(
        'LangkahKerja',
        // The wordmark is part of the logo; page content still follows OS text size.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: onDark ? Colors.white : ink,
          letterSpacing: -.7,
        ),
      ),
    ],
  );
}

class _StepMark extends CustomPainter {
  const _StepMark({required this.onDark});
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    // Coordinates mirror the 1024 master mark: three ascending blocks and a sun.
    final scale = size.height / 32;
    final paint = Paint()..color = onDark ? const Color(0xFFF7F5F0) : pine;
    final blocks = [(0.0, 22.6), (6.4, 13.4), (12.8, 4.2)];
    for (final (x, y) in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * scale, y * scale, 9.0 * scale, 9.0 * scale),
          Radius.circular(1.8 * scale),
        ),
        paint,
      );
    }
    canvas.drawCircle(
      Offset(25.2 * scale, 4.2 * scale),
      2.3 * scale,
      Paint()..color = honey,
    );
  }

  @override
  bool shouldRepaint(covariant _StepMark oldDelegate) =>
      oldDelegate.onDark != onDark;
}
