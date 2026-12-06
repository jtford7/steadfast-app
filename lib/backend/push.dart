import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'backend.dart';

/// Push notifications for partners, so alerts that need attention now (protection off, a phone gone
/// quiet, tampering, someone reaching out) arrive while Steadfast is closed. The full list is
/// always in the Alerts tab; push only makes sure the partner looks.
///
/// The phone's push token is stored under the partner's own account, `users/{uid}/tokens/{token}`,
/// which only they can read or write (firestore.rules). The backend sends to it (`sendPush` in
/// backend/functions/index.js) and deletes tokens Firebase says are dead.
///
/// Not on the emulators: Firebase Cloud Messaging only works with the real project.
class Push {
  Push._();

  /// Android channel for partner alerts; the manifest makes it the default for pushes.
  static const channelId = 'partner_alerts';

  static StreamSubscription<String>? _refresh;

  /// Asks permission once, then registers this phone. Safe to call on every launch.
  static Future<void> register() async {
    if (Backend.usesEmulators) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return; // partners sign in with email; protected phones don't get alerts
    try {
      await _createChannel();
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _save(user.uid, token);
      _refresh ??= FirebaseMessaging.instance.onTokenRefresh.listen((t) => _save(user.uid, t));
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  /// Stops pushes to this phone. Called before signing out, while the account can still delete
  /// its own token.
  static Future<void> unregister() async {
    if (Backend.usesEmulators) return;
    final user = FirebaseAuth.instance.currentUser;
    await _refresh?.cancel();
    _refresh = null;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (user != null && token != null) await _doc(user.uid, token).delete();
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  static DocumentReference<Map<String, dynamic>> _doc(String uid, String token) =>
      FirebaseFirestore.instance.doc('users/$uid/tokens/$token');

  static Future<void> _save(String uid, String token) => _doc(uid, token).set({
        'platform': Platform.isIOS ? 'ios' : 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// High importance, so an alert shows as a heads-up notification rather than silently.
  static Future<void> _createChannel() async {
    if (!Platform.isAndroid) return;
    await FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            'Partner alerts',
            description: 'When protection is turned off, a phone goes quiet, or someone reaches out',
            importance: Importance.high,
          ),
        );
  }
}
