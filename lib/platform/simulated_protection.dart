import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'protection_channel.dart';

/// A pretend native side for trying the app where real protection can't run yet (the iOS
/// Simulator, or an iPhone before Apple enrollment). Debug builds only: it's switched on from
/// Settings → Developer, never in a release build, and the UI labels it "Simulated".
///
/// It keeps the same event types the Android VPN writes, so every screen (status, safety,
/// activity, weekly summary, blocked moment) behaves as it would with real protection.
class SimulatedProtection {
  SimulatedProtection(this._prefs) {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    _on = j['on'] as bool? ?? false;
    _guard = j['guard'] as bool? ?? false;
    _events.addAll([for (final e in (j['events'] as List? ?? const [])) (e as Map).cast<String, dynamic>()]);
  }

  static const _key = 'steadfast.simulated.v1';

  final SharedPreferences _prefs;
  bool _on = false;
  bool _guard = false;
  final List<Map<String, dynamic>> _events = [];
  List<String> blockedDomains = const [];

  bool get isOn => _on;

  ProtectionStatus status() {
    final today = DateTime.now();
    final flagged = _events.where((e) {
      if (e['type'] != 'flagged_domain') return false;
      final at = DateTime.fromMillisecondsSinceEpoch(e['at'] as int);
      return at.year == today.year && at.month == today.month && at.day == today.day;
    }).length;
    return ProtectionStatus(supported: true, vpnOn: _on, usageAccess: true, uninstallGuard: _guard, flaggedToday: flagged);
  }

  Future<bool> start() async {
    if (!_on) {
      _on = true;
      _log({'type': 'vpn_state_changed', 'state': 'on'});
    }
    await _save();
    return true;
  }

  Future<void> stop() async {
    if (_on) {
      _on = false;
      _log({'type': 'vpn_state_changed', 'state': 'off', 'reason': 'user_stopped'});
    }
    await _save();
  }

  Future<void> checkin(String message) {
    _log({'type': 'user_checkin', 'message': message});
    return _save();
  }

  /// Pretends the filter just refused [domain], as the VPN would log it.
  Future<void> flag(String domain, String category) {
    _log({'type': 'flagged_domain', 'domain': domain, 'category': category});
    return _save();
  }

  List<ProtectionEvent> recent(int limit) => [
        for (final e in _events.reversed.take(limit)) ProtectionEvent.fromMap(e),
      ];

  /// Plausible screen time for today, by category.
  Map<String, int> usageToday() => const {'games': 25, 'video': 40, 'social': 0, 'other': 30};

  Future<void> reset() async {
    _on = false;
    _events.clear();
    await _prefs.remove(_key);
  }

  void _log(Map<String, dynamic> e) => _events.add({...e, 'at': DateTime.now().millisecondsSinceEpoch});

  Future<bool> enableGuard() async {
    _guard = true;
    await _save();
    return true;
  }

  Future<void> removeGuard() {
    _guard = false;
    return _save();
  }

  Future<void> _save() => _prefs.setString(_key, jsonEncode({'on': _on, 'guard': _guard, 'events': _events}));
}
