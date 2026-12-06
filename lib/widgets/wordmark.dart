import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// The Steadfast wordmark: an arch (shelter, and the covenant bow) beside the name.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 19, this.color, this.markColor});

  final double size;
  final Color? color;
  final Color? markColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Steadfast',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArchMark(size: size * 1.15, color: markColor ?? color ?? Brand.primaryText),
          SizedBox(width: size * 0.42),
          Text('Steadfast', style: Brand.display(size, color: color ?? Brand.ink).copyWith(height: 1)),
        ],
      ),
    );
  }
}

/// The arch on its own.
class ArchMark extends StatelessWidget {
  const ArchMark({super.key, required this.size, required this.color, this.stroke = 3.2});

  final double size;
  final Color color;
  final double stroke;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ArchPainter(color, stroke));
}

class _ArchPainter extends CustomPainter {
  _ArchPainter(this.color, this.stroke);

  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24; // drawn on a 24-unit grid, like the icon set
    final path = Path()
      ..moveTo(5 * s, 20.5 * s)
      ..lineTo(5 * s, 12 * s)
      ..arcToPoint(Offset(19 * s, 12 * s), radius: Radius.circular(7 * s))
      ..lineTo(19 * s, 20.5 * s);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.color != color || old.stroke != stroke;
}

/// Thin covenant-rainbow rule, used under the wordmark on the splash.
class RainbowRule extends StatelessWidget {
  const RainbowRule({super.key, this.width = 56});

  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: const LinearGradient(colors: Brand.rainbow),
        ),
      );
}
