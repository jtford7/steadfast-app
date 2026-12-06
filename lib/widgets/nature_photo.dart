import 'package:flutter/material.dart';

import '../content/creation.dart';
import '../theme/brand.dart';

/// A creation photo with a dark scrim so white text stays readable on top.
class NaturePhoto extends StatelessWidget {
  const NaturePhoto({
    super.key,
    required this.photo,
    this.child,
    this.radius = 18,
    this.height,
    this.scrimFrom = 0.25,
    this.showPlace = false,
  });

  final CreationPhoto photo;
  final Widget? child;
  final double radius;
  final double? height;

  /// Where the scrim starts darkening, 0 (top) to 1 (bottom).
  final double scrimFrom;

  /// Shows the place name in the top corner.
  final bool showPlace;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                alignment: photo.focus,
                semanticLabel: photo.place,
                errorBuilder: (_, _, _) => DecoratedBox(decoration: BoxDecoration(gradient: Brand.hero)),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [Color(0x00080C18), Color(0xC7080C18)],
                    stops: [scrimFrom, 1],
                  ),
                ),
              ),
            ),
            if (showPlace)
              Positioned(
                top: 12,
                right: 12,
                child: PlaceLabel(photo.place),
              ),
            ?child,
          ],
        ),
      ),
    );
  }
}

/// Small frosted label naming where a photo was taken.
class PlaceLabel extends StatelessWidget {
  const PlaceLabel(this.place, {super.key});

  final String place;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0x52000000), borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.landscape_outlined, size: 12, color: Brand.heroInk2),
          const SizedBox(width: 4),
          Text(place, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Brand.heroInk2)),
        ],
      ),
    );
  }
}
