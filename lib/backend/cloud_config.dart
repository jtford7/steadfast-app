import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';

/// The real Firebase project, used by release builds and by debug builds run with
/// `--dart-define=BACKEND=cloud`. Debug builds use the local emulators by default.
///
/// These values aren't secrets: every app built against a Firebase project carries them. Access is
/// controlled by Firestore rules and by Cloud Functions checking who's signed in.
///
/// Filled in from `firebase apps:sdkconfig` once the project exists (backend/README.md). Null until
/// then, and a platform with no app registered yet is null too, so the backend reports itself
/// unavailable instead of crashing.
class CloudConfig {
  CloudConfig._();

  static const String? projectId = null;

  static FirebaseOptions? get options {
    if (Platform.isAndroid) return _android;
    return null; // iOS: registered after Apple enrollment (Phase 1b)
  }

  static const FirebaseOptions? _android = null;
}
