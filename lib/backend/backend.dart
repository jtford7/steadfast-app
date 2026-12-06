import 'dart:async';
import 'dart:io' show Platform;

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../app/app_settings.dart';
import '../platform/protection_channel.dart';
import 'cloud_config.dart';
import 'push.dart';

/// The Steadfast backend (backend/ in this repo): the Firebase emulators on the developer's Mac,
/// or the real project (lib/backend/cloud_config.dart).
class Backend {
  Backend._();

  /// Debug builds use the local emulators unless run with `--dart-define=BACKEND=cloud`. Release
  /// builds always use the real project.
  static const _target = String.fromEnvironment('BACKEND', defaultValue: kReleaseMode ? 'cloud' : 'emulators');
  static bool get usesEmulators => _target != 'cloud';

  /// The Mac running `npm run emulators`. The Android emulator reaches it as 10.0.2.2; a real phone
  /// on the same Wi-Fi needs `--dart-define=BACKEND_HOST=<the Mac's IP>`.
  static const _hostOverride = String.fromEnvironment('BACKEND_HOST');
  static String get host => _hostOverride.isNotEmpty ? _hostOverride : (Platform.isAndroid ? '10.0.2.2' : '127.0.0.1');

  static String get projectId => usesEmulators ? 'demo-steadfast' : CloudConfig.projectId ?? '';
  static String get ingestUrl => usesEmulators
      ? 'http://$host:5001/$projectId/us-central1/ingest'
      : 'https://us-central1-$projectId.cloudfunctions.net/ingest';

  static bool _ready = false;

  /// Partners can use Android or iOS; only Android registers as a protected phone (iOS protection
  /// waits on Apple enrollment). The emulators are for debug builds only, and the real project is
  /// available once it's configured for this platform.
  static bool get available =>
      !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS) &&
      (usesEmulators ? kDebugMode : CloudConfig.options != null);

  /// Testing default for every password and PIN (debug builds only).
  static const testPassword = '1234';

  /// Prefill [testPassword] in lock password fields: only against the emulators, which accept 4
  /// characters. The real project needs 6, so prefilling there would only produce an error.
  static bool get prefillTestPassword => kDebugMode && usesEmulators;

  /// Minimum lock password length: matches the server (4 on the emulators so 1234 works, else 6).
  static int get lockMinLength => usesEmulators ? 4 : 6;

  static Future<bool> _init() async {
    if (_ready) return true;
    if (!available) return false;
    try {
      if (!usesEmulators) {
        await Firebase.initializeApp(options: CloudConfig.options);
        _ready = true;
        return true;
      }
      await Firebase.initializeApp(
        options: FirebaseOptions(
          // Emulators ignore the key, but the Android SDK checks its shape (AIza + 35 characters, 39 in all).
          apiKey: 'AIzaSyDemoKeyForLocalEmulatorsOnly00000',
          // Each platform checks the format of its own app id (iOS crashes on an Android one).
          appId: Platform.isIOS ? '1:000000000000:ios:0000000000000000' : '1:000000000000:android:0000000000000000',
          iosBundleId: 'com.digitalblindspots.steadfast',
          messagingSenderId: '000000000000',
          projectId: projectId,
        ),
      );
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      _ready = true;
    } catch (e) {
      debugPrint('Backend unavailable: $e');
    }
    return _ready;
  }

  /// The signed-in user, signing in anonymously when there isn't one.
  ///
  /// A stored sign-in can outlive the account it names: the emulators forget every account when
  /// they restart, and in production an account can be deleted server-side. The phone keeps the
  /// session either way, and then every call fails while fetching its token — which the Functions
  /// SDK reports as "1 out of 2 underlying tasks failed", so the lock prompt blamed the network and
  /// the phone couldn't be unlocked at all. Ask for a fresh token first, and start over if the
  /// account is gone.
  static Future<User> _signedIn() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await user.getIdToken(true);
        return user;
      } catch (e) {
        debugPrint('Stored sign-in is stale, signing in again: $e');
        await FirebaseAuth.instance.signOut();
      }
    }
    return (await FirebaseAuth.instance.signInAnonymously()).user!;
  }

  /// Registers this phone once (adult or child mode) and gives the native check-in its secret.
  /// Safe to call on every launch; never throws, so the app works offline.
  static Future<void> registerIfNeeded(
    AppSettings settings, {
    ProtectionChannel channel = const ProtectionChannel(),
  }) async {
    final mode = settings.mode;
    if (mode != AppMode.adult && mode != AppMode.child) return;
    if (settings.deviceId != null || ProtectionChannel.isSimulated || !Platform.isAndroid) return;
    if (!await _init()) return;
    try {
      await _signedIn();
      final res = await FirebaseFunctions.instance
          .httpsCallable('registerDevice')
          .call<Map<String, dynamic>>({
            'platform': 'android',
            'mode': mode == AppMode.child ? 'child' : 'adult',
            'ownerName': mode == AppMode.child ? settings.child?.name : settings.userName,
          })
          .timeout(const Duration(seconds: 15));
      final deviceId = res.data['deviceId'] as String;
      await channel.configureBackend(url: ingestUrl, deviceId: deviceId, secret: res.data['secret'] as String);
      settings.deviceId = deviceId;
      await settings.save();
    } catch (e) {
      debugPrint('Device registration failed (will retry next launch): $e');
    }
  }

  /// Creates a 6-character code for a partner to accept. Null when the backend can't be reached.
  static Future<String?> createInvite(AppSettings settings, String partnerName) async {
    if (!await _init()) return null;
    try {
      if (settings.deviceId == null) await registerIfNeeded(settings);
      await _signedIn();
      final res = await FirebaseFunctions.instance
          .httpsCallable('createInvite')
          .call<Map<String, dynamic>>({'partnerName': partnerName})
          .timeout(const Duration(seconds: 15));
      return res.data['code'] as String;
    } catch (e) {
      debugPrint('Invite failed: $e');
      return null;
    }
  }

  // ------------------------------------------------------------------------------------------
  // Lock password (set by the partner; see backend/functions/index.js).
  // ------------------------------------------------------------------------------------------

  /// Sets the temporary lock at setup, before a partner accepts. Null when it saved; otherwise a
  /// message saying why it didn't, so the screen can show the real reason instead of guessing.
  static Future<String?> setTemporaryLock(AppSettings settings, String password) async {
    if (!await _init()) return _unreachable;
    try {
      if (settings.deviceId == null) await registerIfNeeded(settings);
      await _signedIn();
      await FirebaseFunctions.instance
          .httpsCallable('setTemporaryLock')
          .call<Map<String, dynamic>>({'password': password})
          .timeout(const Duration(seconds: 15));
      return null;
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Setting the lock failed: ${e.code} ${e.message}');
      // 'unavailable' is what the SDK reports when nothing is listening at all.
      return e.code == 'unavailable' ? _unreachable : (e.message ?? _unreachable);
    } on TimeoutException {
      return _unreachable;
    } catch (e) {
      debugPrint('Setting the lock failed: $e');
      return _unreachable;
    }
  }

  /// Against the emulators on the developer's Mac, "can't reach it" usually means they aren't
  /// running. Say so, rather than blaming the phone's connection.
  static String get _unreachable => usesEmulators
      ? 'Couldn\'t reach the Steadfast emulators at $host. Start them with `npm run emulators` in '
            'backend/, then try again.'
      : 'Couldn\'t reach Steadfast. Check your connection and try again.';

  /// Who holds the lock: "partner" (with their name), "temporary", or none.
  static Future<({bool hasLock, String? setBy, String? partnerName})?> lockStatus() async {
    if (!await _init()) return null;
    try {
      await _signedIn();
      final r = await FirebaseFunctions.instance
          .httpsCallable('lockStatus')
          .call<Map<String, dynamic>>({})
          .timeout(const Duration(seconds: 10));
      return (
        hasLock: r.data['hasLock'] == true,
        setBy: r.data['setBy'] as String?,
        partnerName: r.data['partnerName'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Checks a typed lock password with the backend (which rate-limits guesses).
  static Future<LockCheck> checkLock(String password) async {
    if (!await _init()) return const LockCheck.offline();
    try {
      // Sign in first, like every other call. Bailing out when there's no user yet made "Start over"
      // report a connection problem without ever asking the server.
      await _signedIn();
      final r = await FirebaseFunctions.instance
          .httpsCallable('checkLock')
          .call<Map<String, dynamic>>({'password': password})
          .timeout(const Duration(seconds: 10));
      return LockCheck.ok(noLock: r.data['noLock'] == true);
    } on FirebaseFunctionsException catch (e) {
      final details = (e.details as Map?)?.cast<String, dynamic>() ?? const {};
      if (e.code != 'permission-denied' && e.code != 'resource-exhausted') {
        debugPrint('Lock check failed: ${e.code} ${e.message}');
      }
      return switch (e.code) {
        'permission-denied' => LockCheck.wrong((details['attemptsLeft'] as num?)?.toInt() ?? 0),
        'resource-exhausted' => LockCheck.locked((details['retryInSeconds'] as num?)?.toInt() ?? 60),
        _ => const LockCheck.offline(),
      };
    } catch (e) {
      // Silently swallowing this is what made "connect to the internet" the answer to every
      // failure, including ones that had nothing to do with the network.
      debugPrint('Lock check failed: $e');
      return const LockCheck.offline();
    }
  }

  // ------------------------------------------------------------------------------------------
  // Partner side
  // ------------------------------------------------------------------------------------------

  static String? get partnerEmail {
    final u = _ready ? FirebaseAuth.instance.currentUser : null;
    return u == null || u.isAnonymous ? null : u.email;
  }

  static Future<bool> ensureReady() => _init();

  /// Emails a one-tap sign-in link. On the emulators no email is sent, so debug builds read the
  /// link back from the Auth emulator and finish signing in right away.
  static Future<String?> signInPartner(String email) async {
    if (!await _init()) return 'Accounts aren\'t available in this build.';
    try {
      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: email,
        actionCodeSettings: ActionCodeSettings(
          url: 'https://steadfast.app/partner-sign-in',
          handleCodeInApp: true,
          androidPackageName: 'com.digitalblindspots.steadfast',
          iOSBundleId: 'com.digitalblindspots.steadfast',
        ),
      );
      if (!usesEmulators) return null; // the partner taps the link in their email
      final res = await http.get(Uri.parse('http://$host:9099/emulator/v1/projects/$projectId/oobCodes'));
      final codes = (jsonDecode(res.body)['oobCodes'] as List).cast<Map<String, dynamic>>();
      final link =
          codes.lastWhere((c) => c['email'] == email && c['requestType'] == 'EMAIL_SIGNIN')['oobLink'] as String;
      await FirebaseAuth.instance.signInWithEmailLink(email: email, emailLink: link);
      return null;
    } catch (e) {
      debugPrint('Partner sign-in failed: $e');
      return 'Couldn\'t sign in. Check the email and your connection.';
    }
  }

  /// Accepts an invite and sets the lock password. Returns the person's name, or throws a message.
  static Future<String> acceptInvite(String code, String lockPassword) async {
    try {
      final r = await FirebaseFunctions.instance
          .httpsCallable('acceptInvite')
          .call<Map<String, dynamic>>({'code': code, 'lockPassword': lockPassword})
          .timeout(const Duration(seconds: 15));
      return r.data['ownerName'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw e.message ?? 'That didn\'t work.';
    } on TimeoutException {
      throw 'Couldn\'t reach Steadfast. Check your connection.';
    }
  }

  static String get _uid => FirebaseAuth.instance.currentUser!.uid;

  /// The people this partner walks with.
  static Stream<List<Watched>> watching() => FirebaseFirestore.instance
      .collection('users/$_uid/watching')
      .snapshots()
      .map((s) => [for (final d in s.docs) Watched(d.id, d.get('ownerName') as String? ?? 'Your friend')]);

  /// Their live status: protection on or off, last check-in, gone quiet.
  static Stream<OwnerStatus> statusOf(String ownerUid) =>
      FirebaseFirestore.instance.doc('users/$ownerUid').snapshots().map((d) {
        final s = (d.data()?['status'] as Map?)?.cast<String, dynamic>() ?? const {};
        return OwnerStatus(
          known: s.isNotEmpty,
          protectionOn: s['protectionOn'] == true,
          quiet: s['quiet'] == true,
          lastSeen: (s['lastSeen'] as Timestamp?)?.toDate(),
        );
      });

  /// Alerts for this partner, newest first.
  static Stream<List<PartnerAlert>> alerts() => FirebaseFirestore.instance
      .collection('alerts')
      .where('recipientUid', isEqualTo: _uid)
      .orderBy('at', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => [for (final d in s.docs) PartnerAlert.fromDoc(d)]);

  static Future<void> markRead(String alertId) =>
      FirebaseFirestore.instance.doc('alerts/$alertId').update({'read': true});

  static Future<void> signOut() async {
    if (!_ready) return;
    await Push.unregister(); // stop alerts going to this phone before the account leaves it
    await FirebaseAuth.instance.signOut();
  }
}

class Watched {
  const Watched(this.ownerUid, this.name);
  final String ownerUid;
  final String name;
}

class OwnerStatus {
  const OwnerStatus({required this.known, required this.protectionOn, required this.quiet, this.lastSeen});
  final bool known;
  final bool protectionOn;
  final bool quiet;
  final DateTime? lastSeen;
}

class PartnerAlert {
  const PartnerAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    required this.read,
    required this.ownerUid,
  });

  factory PartnerAlert.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return PartnerAlert(
      id: d.id,
      kind: m['kind'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: m['read'] == true,
      ownerUid: m['ownerUid'] as String? ?? '',
    );
  }

  final String id;
  final String kind;
  final String title;
  final String body;
  final DateTime at;
  final bool read;
  final String ownerUid;

  /// Worth acting on now: protection off, gone quiet, tampering, reaching out.
  bool get urgent => const {'protection_off', 'went_quiet', 'tamper', 'reached_out'}.contains(kind);
}

/// The answer to a lock password check.
class LockCheck {
  const LockCheck.ok({this.noLock = false}) : ok = true, offline = false, attemptsLeft = null, retryInSeconds = null;
  const LockCheck.wrong(int left)
    : ok = false,
      offline = false,
      noLock = false,
      attemptsLeft = left,
      retryInSeconds = null;
  const LockCheck.locked(int seconds)
    : ok = false,
      offline = false,
      noLock = false,
      attemptsLeft = null,
      retryInSeconds = seconds;
  const LockCheck.offline() : ok = false, offline = true, noLock = false, attemptsLeft = null, retryInSeconds = null;

  final bool ok;
  final bool offline;
  final bool noLock;
  final int? attemptsLeft;
  final int? retryInSeconds;
}
