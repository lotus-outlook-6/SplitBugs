import 'dart:ui';
import 'package:flutter/material.dart';

/// A sleek, ultra-clean "Double Checkmark" (Mark All as Read) icon
/// designed to perfectly match the visual weight, stroke width,
/// and minimalist elegance of the '+' Floating Action Button icon.
class CustomChecklistIcon extends StatelessWidget {
  final double size;
  final Color color;
  final double progress; // 0.0 = double check, 1.0 = plus

  const CustomChecklistIcon({
    super.key,
    this.size = 24.0,
    this.color = Colors.white,
    this.progress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _DoubleCheckPainter(
        color: color,
        progress: progress,
      ),
    );
  }
}

class _DoubleCheckPainter extends CustomPainter {
  final Color color;
  final double progress;

  _DoubleCheckPainter({
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;

    double lerp(double a, double b) => lerpDouble(a, b, progress)!;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // --- CHECK 1 (Left / Back Checkmark) ---
    // Double Check: (3.5, 12.5) -> (8.0, 16.5) -> (16.0, 8.0)
    // Plus Vertical: (12.0, 5.0) -> (12.0, 12.0) -> (12.0, 19.0)
    final check1 = Path()
      ..moveTo(lerp(3.5, 12.0) * scale, lerp(12.5, 5.0) * scale)
      ..lineTo(lerp(8.0, 12.0) * scale, lerp(16.5, 12.0) * scale)
      ..lineTo(lerp(16.0, 12.0) * scale, lerp(8.0, 19.0) * scale);
    canvas.drawPath(check1, paint);

    // --- CHECK 2 (Right / Front Checkmark) ---
    // Double Check: (8.5, 12.5) -> (13.0, 16.5) -> (21.0, 8.0)
    // Plus Horizontal: (5.0, 12.0) -> (12.0, 12.0) -> (19.0, 12.0)
    final check2 = Path()
      ..moveTo(lerp(8.5, 5.0) * scale, lerp(12.5, 12.0) * scale)
      ..lineTo(lerp(13.0, 12.0) * scale, lerp(16.5, 12.0) * scale)
      ..lineTo(lerp(21.0, 19.0) * scale, lerp(8.0, 12.0) * scale);
    canvas.drawPath(check2, paint);
  }

  @override
  bool shouldRepaint(covariant _DoubleCheckPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.progress != progress;
  }
}
