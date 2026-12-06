import 'package:flutter/material.dart';

import '../features/adult/adult_shell.dart';
import '../features/child/kid_home_screen.dart';
import '../features/onboarding/why_screen.dart';
import '../features/parent/parent_shell.dart';
import '../features/partner/partner_shell.dart';
import 'app_settings.dart';

/// The first screen for a given mode; onboarding when no mode is chosen yet.
Widget homeFor(AppMode? mode) => switch (mode) {
      null => const WhyScreen(),
      AppMode.adult => const AdultShell(),
      AppMode.child => const KidHomeScreen(),
      AppMode.parent => const ParentShell(),
      AppMode.partner => const PartnerShell(),
    };

/// Replaces the whole stack, e.g. when onboarding finishes.
void goHome(BuildContext context, AppMode? mode) {
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => homeFor(mode),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 300),
    ),
    (_) => false,
  );
}
