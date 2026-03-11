import 'package:turf/screens/owner/analysis_module/components/floating_button_on_container.dart';
import 'package:flutter/material.dart';

class CustomCurvedContainerComponent extends StatelessWidget {
  const CustomCurvedContainerComponent({super.key});

  @override
  Widget build(BuildContext context) {
    double wd = MediaQuery.of(context).size.width;
    double ht = 350;
    return Stack(
      children: [
        CustomPaint(
          size: Size(wd, ht),
          painter: RPSCustomPainter(),
        ),
        Positioned(left: wd / 2, child: const CurveContainersTopButton())
      ],
    );
  }
}

class RPSCustomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1

    Paint paintFill0 = Paint()
      ..color = const Color.fromARGB(100, 255, 255, 255)
      ..style = PaintingStyle.fill
      ..strokeWidth = size.width * 0.00
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;

    Path path_0 = Path();
    path_0.moveTo(0, 0);
    path_0.lineTo(size.width * 0.1633333, 0);
    path_0.lineTo(size.width * 0.4000000, 0);
    path_0.quadraticBezierTo(size.width * 0.4984667, size.height * 0.0023714,
        size.width * 0.5000000, size.height * 0.0714286);
    path_0.quadraticBezierTo(size.width * 0.5015333, size.height * 0.1423143,
        size.width * 0.6000000, size.height * 0.1428571);
    path_0.lineTo(size.width * 0.8333333, size.height * 0.1428571);
    path_0.quadraticBezierTo(size.width * 0.9967333, size.height * 0.1439429,
        size.width, size.height * 0.2857143);
    path_0.quadraticBezierTo(size.width, size.height * 0.4285714, size.width,
        size.height * 0.8571429);
    path_0.quadraticBezierTo(size.width * 1.0008667, size.height * 0.9972000,
        size.width * 0.8333333, size.height);
    path_0.quadraticBezierTo(size.width * 0.6658333, size.height,
        size.width * 0.1633333, size.height);
    path_0.quadraticBezierTo(size.width * -0.0018333, size.height * 0.9916000,
        0, size.height * 0.8571429);
    path_0.cubicTo(0, size.height * 0.6785714, 0, size.height * 0.3214286, 0,
        size.height * 0.1428571);
    path_0.quadraticBezierTo(size.width * -0.0018333, size.height * -0.0007429,
        size.width * 0.1633333, 0);

    canvas.drawPath(path_0, paintFill0);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
