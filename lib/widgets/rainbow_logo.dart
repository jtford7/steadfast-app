import 'package:flutter/material.dart';

import '../theme/brand.dart';
import 'wordmark.dart';

/// The app icon: the arch in white on the midnight-to-dawn gradient, with the covenant rainbow
/// traced inside it (Genesis 9:13).
class RainbowLogo extends StatelessWidget {
  const RainbowLogo({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Steadfast',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: Brand.hero,
          borderRadius: BorderRadius.circular(size * 0.23),
        ),
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ArchMark(size: size * 0.7, color: Colors.white, stroke: 3),
            CustomPaint(size: Size.square(size * 0.7), painter: _InnerRainbow()),
          ],
        ),
      ),
    );
  }
}

class _InnerRainbow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final path = Path()
      ..moveTo(9.2 * s, 20.5 * s)
      ..lineTo(9.2 * s, 13 * s)
      ..arcToPoint(Offset(14.8 * s, 13 * s), radius: Radius.circular(2.8 * s))
      ..lineTo(14.8 * s, 20.5 * s);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(colors: Brand.rainbow).createShader(Offset(9 * s, 0) & Size(6 * s, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
