import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_settings.dart';
import 'backend/backend.dart';
import 'features/splash/splash_screen.dart';
import 'platform/protection_channel.dart';
import 'platform/simulated_protection.dart';
import 'theme/brand.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const channel = ProtectionChannel();
  AppSettings.ruleSync = channel.setBlockedDomains;
  final settings = await AppSettings.load();
  // Testing aid for where real protection can't run yet (iOS before enrollment). Never in release.
  if (kDebugMode && settings.simulateProtection) {
    ProtectionChannel.simulated = SimulatedProtection(settings.prefs);
  }
  // The VPN keeps its own copy; refresh it in case this build changed the list.
  await channel.setBlockedDomains(settings.blockedDomains);
  // A different creation photo on the splash each launch.
  settings.splashPhoto++;
  await settings.save();
  runApp(SteadfastApp(settings: settings));
  // Register with the backend in the background; the app never waits on the network.
  unawaited(Backend.registerIfNeeded(settings));
}

class SteadfastApp extends StatefulWidget {
  const SteadfastApp({super.key, required this.settings, this.splashDuration = const Duration(milliseconds: 1800)});

  final AppSettings settings;
  final Duration splashDuration;

  @override
  State<SteadfastApp> createState() => _SteadfastAppState();
}

/// Owns light/dark: resolves the setting against the phone's appearance and repaints on change.
class _SteadfastAppState extends State<SteadfastApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_sync);
    Brand.use(_brightness());
  }

  @override
  void dispose() {
    widget.settings.removeListener(_sync);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _sync();

  Brightness _brightness() => switch (widget.settings.themeMode) {
        ThemeMode.light => Brightness.light,
        ThemeMode.dark => Brightness.dark,
        ThemeMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness,
      };

  void _sync() {
    final b = _brightness();
    if (b == Brand.palette.brightness) return;
    Brand.use(b);
    setState(() {});
    // Widgets read Brand colors directly, so every element repaints with the new palette.
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Brand.isDark;
    return AppScope(
      settings: widget.settings,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: MaterialApp(
          title: 'Steadfast',
          debugShowCheckedModeBanner: false,
          theme: Brand.themeFor(Brand.palette),
          home: SplashScreen(duration: widget.splashDuration),
        ),
      ),
    );
  }
}
