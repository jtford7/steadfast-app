import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../content/creation.dart';
import '../../theme/brand.dart';
import '../../widgets/nature_photo.dart';
import '../../widgets/wordmark.dart';

/// Loading screen: a creation photo (new each launch), the wordmark and James 1:12.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.duration});

  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () {
      if (!mounted) return;
      goHome(context, AppScope.of(context).mode);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = CreationPhoto.at(AppScope.of(context).splashPhoto);
    // White status bar text over the photo, in light and dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0C1226),
        body: NaturePhoto(
          photo: photo,
          radius: 0,
          scrimFrom: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 0, 36, 28),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const Wordmark(size: 38, color: Colors.white),
                  const SizedBox(height: 16),
                  const RainbowRule(),
                  const SizedBox(height: 14),
                  const Text(
                    'Accountability and protection,\ngrounded in grace',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, height: 1.4, color: Brand.heroInk2),
                  ),
                  const Spacer(flex: 4),
                  Text(
                    '“Blessed is the man who remains steadfast under trial.”',
                    textAlign: TextAlign.center,
                    style: Brand.scripture(size: 23, color: Colors.white, italic: true),
                  ),
                  const SizedBox(height: 12),
                  Text('JAMES 1:12', style: Brand.reference.copyWith(color: Brand.heroInk2)),
                  const SizedBox(height: 40),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                          backgroundColor: Color(0x40FFFFFF),
                        ),
                      ),
                      SizedBox(width: 10),
                      Text('Checking your protections', style: TextStyle(fontSize: 13, color: Brand.heroInk2)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  PlaceLabel(photo.place),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
