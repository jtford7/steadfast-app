import 'package:flutter/services.dart';

import 'simulated_protection.dart';

/// Snapshot of the device's protections, as reported by native code.
class ProtectionStatus {
  const ProtectionStatus({
    required this.supported,
    this.vpnOn = false,
    this.usageAccess = false,
    this.uninstallGuard = false,
    this.privateDnsStrict = false,
    this.flaggedToday = 0,
    this.error,
  });

  /// False where native protection isn't built yet (iOS until Phase 1b).
  final bool supported;
  final bool vpnOn;
  final bool usageAccess;

  /// Android device admin is on, so Steadfast can't be uninstalled without turning it off first,
  /// and turning it off alerts the partner (PLATFORM-QUIRKS A-3).
  final bool uninstallGuard;
  final bool privateDnsStrict;
  final int flaggedToday;

  /// Set when native code failed to report; the UI shows it instead of guessing.
  final String? error;

  static const unsupported = ProtectionStatus(supported: false);

  bool get fullyProtected => supported && vpnOn && !privateDnsStrict;

  factory ProtectionStatus.fromMap(Map<String, dynamic> m) => ProtectionStatus(
        supported: true,
        vpnOn: m['vpnOn'] == true,
        usageAccess: m['usageAccess'] == true,
        uninstallGuard: m['uninstallGuard'] == true,
        privateDnsStrict: m['privateDnsStrict'] == true,
        flaggedToday: (m['flaggedToday'] as num?)?.toInt() ?? 0,
      );
}

/// One entry in the on-device event log (what a partner will eventually see).
class ProtectionEvent {
  const ProtectionEvent({required this.type, required this.at, required this.fields});

  final String type;
  final DateTime at;
  final Map<String, dynamic> fields;

  factory ProtectionEvent.fromMap(Map<String, dynamic> m) => ProtectionEvent(
        type: m['type'] as String? ?? 'unknown',
        at: DateTime.fromMillisecondsSinceEpoch((m['at'] as num?)?.toInt() ?? 0),
        fields: m,
      );
}

/// Dart side of the `steadfast/protection` channel (android: MainActivity.kt).
class ProtectionChannel {
  const ProtectionChannel();

  static const _channel = MethodChannel('steadfast/protection');

  /// When set (debug builds, Settings → Developer), every call goes to the simulator instead of
  /// native code. Null in release builds.
  static SimulatedProtection? simulated;

  static bool get isSimulated => simulated != null;

  Future<ProtectionStatus> status() async {
    final sim = simulated;
    if (sim != null) return sim.status();
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>('getStatus');
      return m == null ? ProtectionStatus.unsupported : ProtectionStatus.fromMap(m);
    } on MissingPluginException {
      return ProtectionStatus.unsupported;
    } on PlatformException catch (e) {
      return ProtectionStatus(supported: true, error: e.message ?? e.code);
    }
  }

  /// Shows the system VPN consent dialog the first time. Returns whether protection started.
  Future<bool> startProtection() async =>
      simulated?.start() ?? await _invoke<bool>('startProtection') ?? false;

  Future<void> stopProtection() => simulated?.stop() ?? _invoke<void>('stopProtection');

  Future<void> openUsageAccessSettings() => _invoke<void>('openUsageAccessSettings');

  /// Asks Android to turn on uninstall protection (device admin). Returns whether it's on.
  Future<bool> enableUninstallGuard() async =>
      simulated?.enableGuard() ?? await _invoke<bool>('enableUninstallGuard') ?? false;

  /// Turns uninstall protection off without alerting the partner. Only for "Start over", which is
  /// allowed only after the lock password or parent PIN.
  Future<void> removeUninstallGuard() => simulated?.removeGuard() ?? _invoke<void>('removeUninstallGuard');

  Future<void> logCheckin(String message) =>
      simulated?.checkin(message) ?? _invoke<void>('logCheckin', {'message': message});

  Future<List<ProtectionEvent>> recentEvents({int limit = 50}) async {
    final sim = simulated;
    if (sim != null) return sim.recent(limit);
    try {
      final list = await _channel.invokeListMethod<Map<Object?, Object?>>('recentEvents', {'limit': limit});
      return [
        for (final e in list ?? const <Map<Object?, Object?>>[])
          ProtectionEvent.fromMap(e.map((k, v) => MapEntry(k.toString(), v))),
      ];
    } on MissingPluginException {
      return [];
    }
  }

  /// Minutes used since midnight by app category (games, video, social, other).
  /// Null where usage isn't available (no access granted, or iOS; see PLATFORM-QUIRKS I-3).
  Future<Map<String, int>?> usageToday() async {
    final sim = simulated;
    if (sim != null) return sim.usageToday();
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>('usageToday');
      if (m == null) return null;
      return m.map((k, v) => MapEntry(k, (v as num).toInt()));
    } on MissingPluginException {
      return null;
    }
  }

  /// Hands the native check-in its backend URL and device secret (Android). The secret stays in
  /// native storage; Flutter keeps only the device id.
  Future<void> configureBackend({required String url, required String deviceId, required String secret}) async {
    if (isSimulated) return;
    await _invoke<void>('configureBackend', {'url': url, 'deviceId': deviceId, 'secret': secret});
  }

  /// Domains the VPN refuses on a child's phone (parent rules, e.g. regular YouTube).
  Future<void> setBlockedDomains(List<String> domains) async {
    final sim = simulated;
    if (sim != null) {
      sim.blockedDomains = domains;
      return;
    }
    await _invoke<void>('setBlockedDomains', {'domains': domains});
  }

  Future<T?> _invoke<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }
}
