import 'dart:ui';
import 'package:flutter/material.dart';

/// A sleek, ultra-clean morphing Floating Action Button icon.
///
/// Features:
/// 1. Smoothly morphs between '+' (progress = 1.0, activityProgress = 0.0)
///    and the Double Checkmark '✓✓' (progress = 0.0, activityProgress = 0.0).
/// 2. Smoothly morphs between '+' (progress = 1.0, activityProgress = 0.0)
///    and the 3-Line Filter Icon (activityProgress = 1.0).
class CustomChecklistIcon extends StatelessWidget {
  final double size;
  final Color color;
  final double progress; // 0.0 = double check, 1.0 = plus
  final double activityProgress; // 0.0 = plus, 1.0 = 3-line filter icon

  const CustomChecklistIcon({
    super.key,
    this.size = 24.0,
    this.color = Colors.white,
    this.progress = 1.0,
    this.activityProgress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CombinedMorphPainter(
        color: color,
        progress: progress,
        activityProgress: activityProgress,
      ),
    );
  }
}

class _CombinedMorphPainter extends CustomPainter {
  final Color color;
  final double progress;
  final double activityProgress;

  _CombinedMorphPainter({
    required this.color,
    required this.progress,
    required this.activityProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (activityProgress <= 0.001) {
      _paintDoubleCheck(canvas, size, progress);
    } else if (progress >= 0.999) {
      _paintFilterBars(canvas, size, 1.0 - activityProgress);
    } else {
      // Seamless blend during any cross-transition between notifications and activity
      _paintDoubleCheck(canvas, size, progress);
      canvas.saveLayer(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = Color.fromRGBO(255, 255, 255, activityProgress.clamp(0.0, 1.0)),
      );
      _paintFilterBars(canvas, size, 1.0 - activityProgress);
      canvas.restore();
    }
  }

  // --- EXACT UNTOUCHED DOUBLE CHECK / PLUS PAINTER ---
  void _paintDoubleCheck(Canvas canvas, Size size, double p) {
    final scale = size.width / 24.0;

    double lerp(double a, double b) => a + (b - a) * p;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // --- CHECK 1 (Left / Back Checkmark <-> Plus Vertical) ---
    // Double Check: (3.5, 12.5) -> (8.0, 16.5) -> (16.0, 8.0)
    // Plus Vertical: (12.0, 5.0) -> (12.0, 12.0) -> (12.0, 19.0)
    final check1 = Path()
      ..moveTo(lerp(3.5, 12.0) * scale, lerp(12.5, 5.0) * scale)
      ..lineTo(lerp(8.0, 12.0) * scale, lerp(16.5, 12.0) * scale)
      ..lineTo(lerp(16.0, 12.0) * scale, lerp(8.0, 19.0) * scale);
    canvas.drawPath(check1, paint);

    // --- CHECK 2 (Right / Front Checkmark <-> Plus Horizontal) ---
    // Double Check: (8.5, 12.5) -> (13.0, 16.5) -> (21.0, 8.0)
    // Plus Horizontal: (5.0, 12.0) -> (12.0, 12.0) -> (19.0, 12.0)
    final check2 = Path()
      ..moveTo(lerp(8.5, 5.0) * scale, lerp(12.5, 12.0) * scale)
      ..lineTo(lerp(13.0, 12.0) * scale, lerp(16.5, 12.0) * scale)
      ..lineTo(lerp(21.0, 19.0) * scale, lerp(8.0, 12.0) * scale);
    canvas.drawPath(check2, paint);
  }

  // --- 3-LINE FILTER / PLUS PAINTER ---
  void _paintFilterBars(Canvas canvas, Size size, double p) {
    final scale = size.width / 24.0;

    double lerp(double a, double b) => a + (b - a) * p;

    // Stroke width morphs from 2.2 (Filter icon) to 2.0 (Plus)
    final strokeWidth = lerp(2.2, 2.0) * scale;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // --- BAR 1 (Top wide filter line <-> Top half of vertical Plus) ---
    // Filter Top: (4.0, 7.0) -> (20.0, 7.0) [16px line, centered at x=12.0]
    // Plus Vertical Top: (12.0, 12.0) -> (12.0, 5.0)
    final p1Start = Offset(lerp(4.0, 12.0), lerp(7.0, 12.0)) * scale;
    final p1End = Offset(lerp(20.0, 12.0), lerp(7.0, 5.0)) * scale;
    canvas.drawLine(p1Start, p1End, paint);

    // --- BAR 2 (Middle medium filter line <-> Horizontal line of Plus) ---
    // Filter Middle: (6.5, 12.0) -> (17.5, 12.0) [11px line, centered at x=12.0]
    // Plus Horizontal: (5.0, 12.0) -> (19.0, 12.0)
    final p2Start = Offset(lerp(6.5, 5.0), 12.0) * scale;
    final p2End = Offset(lerp(17.5, 19.0), 12.0) * scale;
    canvas.drawLine(p2Start, p2End, paint);

    // --- BAR 3 (Bottom short filter line <-> Bottom half of vertical Plus) ---
    // Filter Bottom: (9.0, 17.0) -> (15.0, 17.0) [6px line, centered at x=12.0]
    // Plus Vertical Bottom: (12.0, 12.0) -> (12.0, 19.0)
    final p3Start = Offset(lerp(9.0, 12.0), lerp(17.0, 12.0)) * scale;
    final p3End = Offset(lerp(15.0, 12.0), lerp(17.0, 19.0)) * scale;
    canvas.drawLine(p3Start, p3End, paint);
  }

  @override
  bool shouldRepaint(covariant _CombinedMorphPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.progress != progress ||
        oldDelegate.activityProgress != activityProgress;
  }
}

/// A perfectly level, horizontally centered 3-line filter icon with zero tilt or rotation.
class CustomFilterIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CustomFilterIcon({
    super.key,
    this.size = 24.0,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CustomFilterPainter(color: color),
    );
  }
}

class _CustomFilterPainter extends CustomPainter {
  final Color color;

  _CustomFilterPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Line 1 (Top, longest): 16px wide, centered at x = 12.0
    canvas.drawLine(
      Offset(4.0 * scale, 7.0 * scale),
      Offset(20.0 * scale, 7.0 * scale),
      paint,
    );

    // Line 2 (Middle): 11px wide, centered at x = 12.0
    canvas.drawLine(
      Offset(6.5 * scale, 12.0 * scale),
      Offset(17.5 * scale, 12.0 * scale),
      paint,
    );

    // Line 3 (Bottom, shortest): 6px wide, centered at x = 12.0
    canvas.drawLine(
      Offset(9.0 * scale, 17.0 * scale),
      Offset(15.0 * scale, 17.0 * scale),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CustomFilterPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// A crisp, balanced double checkmark (✓✓) for mark-as-read.
class CustomDoubleCheckIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CustomDoubleCheckIcon({
    super.key,
    this.size = 24.0,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CustomDoubleCheckPainter(color: color),
    );
  }
}

class _CustomDoubleCheckPainter extends CustomPainter {
  final Color color;

  _CustomDoubleCheckPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Check 1 (Left)
    final check1 = Path()
      ..moveTo(3.5 * scale, 12.5 * scale)
      ..lineTo(8.0 * scale, 16.5 * scale)
      ..lineTo(16.0 * scale, 8.0 * scale);
    canvas.drawPath(check1, paint);

    // Check 2 (Right)
    final check2 = Path()
      ..moveTo(8.5 * scale, 12.5 * scale)
      ..lineTo(13.0 * scale, 16.5 * scale)
      ..lineTo(21.0 * scale, 8.0 * scale);
    canvas.drawPath(check2, paint);
  }

  @override
  bool shouldRepaint(covariant _CustomDoubleCheckPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
