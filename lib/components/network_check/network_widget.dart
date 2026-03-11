import 'package:flutter/material.dart';

class NoWifiIcon extends StatelessWidget {
  final double size;
  final Color color;

  const NoWifiIcon({
    super.key,
    this.size = 100,
    this.color = Colors.redAccent,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _NoWifiPainter(color: color),
    );
  }
}

class _NoWifiPainter extends CustomPainter {
  final Color color;

  _NoWifiPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;

    // Draw the WiFi arcs
    for (int i = 3; i > 0; i--) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * (i / 3)),
        -0.3,
        2 * 3.14 - 0.6,
        false,
        paint,
      );
    }

    // Draw the slash through it
    final slashPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.1
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.2),
      Offset(size.width * 0.8, size.height * 0.8),
      slashPaint,
    );

    // Draw the dot at bottom
    canvas.drawCircle(
      center,
      size.width * 0.05,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
