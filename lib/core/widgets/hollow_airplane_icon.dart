import 'package:flutter/material.dart';

/// A pixel-perfect hollow / outline airplane icon tilted at a 45-degree angle
/// pointing towards the top-right, matching modern outline icon design.
class HollowAirplaneIcon extends StatelessWidget {
  final double size;
  final Color color;
  final double strokeWidth;

  const HollowAirplaneIcon({
    super.key,
    this.size = 28.0,
    required this.color,
    this.strokeWidth = 2.2,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _HollowAirplanePainter(
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _HollowAirplanePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _HollowAirplanePainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    // Start at right wing trailing edge
    path.moveTo(17.8 * scale, 19.2 * scale);
    // Fuselage to nose
    path.lineTo(16.0 * scale, 11.0 * scale);
    path.lineTo(19.5 * scale, 7.5 * scale);
    // Nose rounded curve
    path.cubicTo(
      21.0 * scale, 6.0 * scale,
      21.5 * scale, 4.0 * scale,
      21.0 * scale, 3.0 * scale,
    );
    path.cubicTo(
      20.0 * scale, 2.5 * scale,
      18.0 * scale, 3.0 * scale,
      16.5 * scale, 4.5 * scale,
    );
    path.lineTo(13.0 * scale, 8.0 * scale);
    // Left wing
    path.lineTo(4.8 * scale, 6.2 * scale);
    path.cubicTo(
      4.3 * scale, 6.1 * scale,
      3.9 * scale, 6.3 * scale,
      3.7 * scale, 6.7 * scale,
    );
    path.lineTo(3.4 * scale, 7.2 * scale);
    path.cubicTo(
      3.2 * scale, 7.7 * scale,
      3.3 * scale, 8.2 * scale,
      3.7 * scale, 8.5 * scale,
    );
    path.lineTo(9.0 * scale, 12.0 * scale);
    // Fuselage to tail
    path.lineTo(7.0 * scale, 15.0 * scale);
    // Left tail stabilizer
    path.lineTo(4.0 * scale, 15.0 * scale);
    path.lineTo(3.0 * scale, 16.0 * scale);
    path.lineTo(6.0 * scale, 18.0 * scale);
    // Right tail stabilizer
    path.lineTo(8.0 * scale, 21.0 * scale);
    path.lineTo(9.0 * scale, 20.0 * scale);
    path.lineTo(9.0 * scale, 17.0 * scale);
    // Fuselage to right wing
    path.lineTo(12.0 * scale, 15.0 * scale);
    // Right wing
    path.lineTo(15.5 * scale, 20.3 * scale);
    path.cubicTo(
      15.8 * scale, 20.7 * scale,
      16.3 * scale, 20.8 * scale,
      16.8 * scale, 20.6 * scale,
    );
    path.lineTo(17.3 * scale, 20.4 * scale);
    path.cubicTo(
      17.7 * scale, 20.1 * scale,
      17.9 * scale, 19.7 * scale,
      17.8 * scale, 19.2 * scale,
    );
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HollowAirplanePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}
