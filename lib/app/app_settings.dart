import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Who this install is for. Chosen once during onboarding.
enum AppMode {
  /// The user's own phone, with an accountability partner.
  adult,

  /// A child's phone, set up by a parent. Parent controls live behind the lock icon.
  child,

  /// A parent's phone that watches over children's devices (needs accounts to show data).
  parent,

  /// An accountability partner's phone: alerts for the people they walk with.
  partner,
}

enum AgeBand {
  young('Ages 5–8', 'Strict', 'Only apps you approve. Web limited to kid-safe sites.'),
  preteen('Ages 9–12', 'Balanced', 'Social media and chat blocked. You approve new apps. Bedtime 8:30 PM.'),
  teen('Ages 13–17', 'Guided', "Most apps allowed with daily limits. You're told about flagged sites.");

  const AgeBand(this.label, this.style, this.summary);

  final String label;
  final String style;
  final String summary;
}

enum SiteCategory {
  gambling('Gambling'),
  violence('Violence & gore'),
  dating('Dating'),
  social('Social media'),
  strangerChat('Chat with strangers'),
  video('Video sites');

  const SiteCategory(this.label);

  final String label;
}

enum AppCategory {
  social('Social media', 'TikTok, Instagram and similar'),
  strangerMessaging('Messaging with strangers', 'Anonymous and random-chat apps'),
  dating('Dating', 'All dating apps'),
  games('Games', 'Rated 12+ blocked'),
  video('Video', 'YouTube in Restricted Mode'),
  otherBrowsers('Other browsers', 'Only the filtered browser');

  const AppCategory(this.label, this.detail);

  final String label;
  final String detail;
}

enum AppRule {
  blocked('Blocked'),
  limited('Limited'),
  allowed('Allowed');

  const AppRule(this.label);

  final String label;
}

class Partner {
  const Partner({required this.name, required this.contact, this.inviteCode});

  final String name;

  /// The code they enter to accept, once the backend has issued one.
  final String? inviteCode;

  /// Phone number or email, as typed.
  final String contact;

  bool get hasPhone => RegExp(r'\d{3}').hasMatch(contact) && !contact.contains('@');

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  Map<String, dynamic> toJson() => {'name': name, 'contact': contact, 'inviteCode': inviteCode};

  factory Partner.fromJson(Map<String, dynamic> j) => Partner(
        name: j['name'] as String? ?? '',
        contact: j['contact'] as String? ?? '',
        inviteCode: j['inviteCode'] as String?,
      );
}

class ChildProfile {
  const ChildProfile({required this.name, required this.band, this.parentName = '', this.parentPhone = ''});

  final String name;
  final AgeBand band;
  final String parentName;
  final String parentPhone;

  Map<String, dynamic> toJson() =>
      {'name': name, 'band': band.name, 'parentName': parentName, 'parentPhone': parentPhone};

  factory ChildProfile.fromJson(Map<String, dynamic> j) => ChildProfile(
        name: j['name'] as String? ?? '',
        band: AgeBand.values.asNameMap()[j['band']] ?? AgeBand.preteen,
        parentName: j['parentName'] as String? ?? '',
        parentPhone: j['parentPhone'] as String? ?? '',
      );
}

/// Everything a parent can set for a child's phone. Stored on the child's device for now.
class ChildRules {
  ChildRules({
    required this.sites,
    required this.apps,
    required this.askBeforeNewApps,
    required this.bedtime,
    required this.schoolTime,
    required this.sundayRest,
    required this.limits,
    required this.totalMinutes,
    required this.blockRegularYouTube,
    Set<String>? youtubeKidsSteps,
  }) : youtubeKidsSteps = youtubeKidsSteps ?? {};

  final Map<SiteCategory, bool> sites;
  final Map<AppCategory, AppRule> apps;
  bool askBeforeNewApps;
  bool bedtime;
  bool schoolTime;
  bool sundayRest;

  /// Daily minutes per limited category (games, video, web).
  final Map<String, int> limits;
  int totalMinutes;

  /// Refuses youtube.com in every browser so YouTube Kids is the way in.
  bool blockRegularYouTube;

  /// YouTube Kids setup steps the parent has ticked off (ids from YouTubeKidsScreen).
  final Set<String> youtubeKidsSteps;

  static const regularYouTubeDomains = ['youtube.com', 'youtu.be', 'youtube-nocookie.com'];

  factory ChildRules.forBand(AgeBand band) {
    final strict = band == AgeBand.young;
    final teen = band == AgeBand.teen;
    return ChildRules(
      sites: {
        for (final c in SiteCategory.values)
          c: switch (c) {
            SiteCategory.video => strict,
            SiteCategory.social => !teen,
            _ => true,
          },
      },
      apps: {
        AppCategory.social: teen ? AppRule.limited : AppRule.blocked,
        AppCategory.strangerMessaging: AppRule.blocked,
        AppCategory.dating: AppRule.blocked,
        AppCategory.games: AppRule.limited,
        AppCategory.video: AppRule.limited,
        AppCategory.otherBrowsers: AppRule.blocked,
      },
      askBeforeNewApps: !teen,
      bedtime: true,
      schoolTime: !strict,
      sundayRest: false,
      limits: {
        'games': strict ? 30 : (teen ? 120 : 60),
        'video': strict ? 30 : (teen ? 120 : 90),
        'web': strict ? 30 : (teen ? 120 : 60),
      },
      totalMinutes: strict ? 90 : (teen ? 300 : 180),
      blockRegularYouTube: !teen,
    );
  }

  Map<String, dynamic> toJson() => {
        'sites': {for (final e in sites.entries) e.key.name: e.value},
        'apps': {for (final e in apps.entries) e.key.name: e.value.name},
        'askBeforeNewApps': askBeforeNewApps,
        'bedtime': bedtime,
        'schoolTime': schoolTime,
        'sundayRest': sundayRest,
        'limits': limits,
        'totalMinutes': totalMinutes,
        'blockRegularYouTube': blockRegularYouTube,
        'youtubeKidsSteps': youtubeKidsSteps.toList(),
      };

  factory ChildRules.fromJson(Map<String, dynamic> j, AgeBand band) {
    final base = ChildRules.forBand(band);
    final sites = (j['sites'] as Map?)?.cast<String, dynamic>() ?? {};
    final apps = (j['apps'] as Map?)?.cast<String, dynamic>() ?? {};
    final limits = (j['limits'] as Map?)?.cast<String, dynamic>() ?? {};
    return ChildRules(
      sites: {for (final c in SiteCategory.values) c: sites[c.name] as bool? ?? base.sites[c]!},
      apps: {
        for (final c in AppCategory.values) c: AppRule.values.asNameMap()[apps[c.name]] ?? base.apps[c]!,
      },
      askBeforeNewApps: j['askBeforeNewApps'] as bool? ?? base.askBeforeNewApps,
      bedtime: j['bedtime'] as bool? ?? base.bedtime,
      schoolTime: j['schoolTime'] as bool? ?? base.schoolTime,
      sundayRest: j['sundayRest'] as bool? ?? base.sundayRest,
      limits: {for (final k in base.limits.keys) k: (limits[k] as num?)?.toInt() ?? base.limits[k]!},
      totalMinutes: (j['totalMinutes'] as num?)?.toInt() ?? base.totalMinutes,
      blockRegularYouTube: j['blockRegularYouTube'] as bool? ?? base.blockRegularYouTube,
      youtubeKidsSteps: {...?(j['youtubeKidsSteps'] as List?)?.cast<String>()},
    );
  }
}

/// App-wide settings, saved on this device. Nothing here leaves the phone.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  static const _key = 'steadfast.settings.v1';

  final SharedPreferences _prefs;

  AppMode? mode;
  List<Partner> partners = [];
  bool shareFlaggedSites = true;
  bool shareWeeklySummary = true;

  /// Parent mode: a Sunday reminder to review what the kids watched.
  bool weeklyReviewReminder = false;

  /// Light, dark, or follow the phone.
  ThemeMode themeMode = ThemeMode.system;

  /// Advances each launch so the splash shows a different creation photo.
  int splashPhoto = 0;

  /// Debug builds only: use SimulatedProtection instead of native code (see main.dart).
  bool simulateProtection = false;

  /// The protected person's first name, shown to partners ("Jacob's phone").
  String userName = '';

  /// Set once this phone is registered with the backend.
  String? deviceId;

  /// Pushes the parent block list to the VPN (set in main.dart; null in tests).
  static Future<void> Function(List<String> domains)? ruleSync;

  /// What the VPN should refuse on this phone.
  List<String> get blockedDomains =>
      mode == AppMode.child && (rules?.blockRegularYouTube ?? false) ? ChildRules.regularYouTubeDomains : [];
  ChildProfile? child;
  ChildRules? rules;

  // Parent PIN for child mode. Only a salted hash is kept, never the digits.
  String? _pinHash;
  String? _pinSalt;
  int _pinFailures = 0;
  DateTime? _pinLockedUntil;

  /// Wrong guesses allowed before a lockout.
  static const pinAttempts = 5;

  static Future<AppSettings> load() async {
    final s = AppSettings._(await SharedPreferences.getInstance());
    final raw = s._prefs.getString(_key);
    if (raw != null) s._read(jsonDecode(raw) as Map<String, dynamic>);
    return s;
  }

  void _read(Map<String, dynamic> j) {
    mode = AppMode.values.asNameMap()[j['mode']];
    partners = [
      for (final p in (j['partners'] as List? ?? [])) Partner.fromJson((p as Map).cast<String, dynamic>()),
    ];
    shareFlaggedSites = j['shareFlaggedSites'] as bool? ?? true;
    shareWeeklySummary = j['shareWeeklySummary'] as bool? ?? true;
    weeklyReviewReminder = j['weeklyReviewReminder'] as bool? ?? false;
    themeMode = ThemeMode.values.asNameMap()[j['themeMode']] ?? ThemeMode.system;
    splashPhoto = (j['splashPhoto'] as num?)?.toInt() ?? 0;
    simulateProtection = j['simulateProtection'] as bool? ?? false;
    userName = j['userName'] as String? ?? '';
    deviceId = j['deviceId'] as String?;
    final c = j['child'] as Map?;
    child = c == null ? null : ChildProfile.fromJson(c.cast<String, dynamic>());
    final r = j['rules'] as Map?;
    rules = child == null ? null : ChildRules.fromJson(r?.cast<String, dynamic>() ?? {}, child!.band);
    _pinHash = j['pinHash'] as String?;
    _pinSalt = j['pinSalt'] as String?;
    _pinFailures = (j['pinFailures'] as num?)?.toInt() ?? 0;
    final until = (j['pinLockedUntil'] as num?)?.toInt();
    _pinLockedUntil = until == null ? null : DateTime.fromMillisecondsSinceEpoch(until);
  }

  Partner? get primaryPartner => partners.isEmpty ? null : partners.first;

  Future<void> save() async {
    await _prefs.setString(
      _key,
      jsonEncode({
        'mode': mode?.name,
        'partners': [for (final p in partners) p.toJson()],
        'shareFlaggedSites': shareFlaggedSites,
        'shareWeeklySummary': shareWeeklySummary,
        'weeklyReviewReminder': weeklyReviewReminder,
        'themeMode': themeMode.name,
        'splashPhoto': splashPhoto,
        'simulateProtection': simulateProtection,
        'userName': userName,
        'deviceId': deviceId,
        'child': child?.toJson(),
        'rules': rules?.toJson(),
        'pinHash': _pinHash,
        'pinSalt': _pinSalt,
        'pinFailures': _pinFailures,
        'pinLockedUntil': _pinLockedUntil?.millisecondsSinceEpoch,
      }),
    );
    await ruleSync?.call(blockedDomains);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) {
    themeMode = value;
    return save();
  }

  Future<void> setMode(AppMode? value) {
    mode = value;
    return save();
  }

  Future<void> addPartner(Partner p) {
    partners = [...partners, p];
    return save();
  }

  Future<void> removePartner(Partner p) {
    partners = [...partners]..remove(p);
    return save();
  }

  Future<void> makePrimary(Partner p) {
    partners = [p, ...partners.where((x) => x != p)];
    return save();
  }

  Future<void> setUpChild(ChildProfile profile, {required String pin}) {
    child = profile;
    rules = ChildRules.forBand(profile.band);
    mode = AppMode.child;
    _storePin(pin);
    return save();
  }

  bool get hasPin => _pinHash != null;

  /// When set and in the future, PIN entry is locked until then.
  DateTime? get pinLockedUntil =>
      _pinLockedUntil != null && _pinLockedUntil!.isAfter(DateTime.now()) ? _pinLockedUntil : null;

  Future<void> setPin(String pin) {
    _storePin(pin);
    return save();
  }

  void _storePin(String pin) {
    final rng = Random.secure();
    _pinSalt = base64Encode(List<int>.generate(16, (_) => rng.nextInt(256)));
    _pinHash = _hash(pin, _pinSalt!);
    _pinFailures = 0;
    _pinLockedUntil = null;
  }

  /// Checks a PIN, counting failures. Every [pinAttempts] wrong guesses lock entry for a
  /// minute longer than the last lockout. A 4–6 digit PIN only slows a child down; the real
  /// protection is that removing Steadfast is reported (heartbeat, VPN-off events).
  Future<PinCheck> checkPin(String pin, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    if (_pinHash == null) return PinCheck.ok;
    if (_pinLockedUntil != null && _pinLockedUntil!.isAfter(t)) return PinCheck.locked;
    if (_hash(pin, _pinSalt!) == _pinHash) {
      _pinFailures = 0;
      _pinLockedUntil = null;
      await save();
      return PinCheck.ok;
    }
    _pinFailures++;
    if (_pinFailures % pinAttempts == 0) {
      _pinLockedUntil = t.add(Duration(minutes: _pinFailures ~/ pinAttempts));
      await save();
      return PinCheck.locked;
    }
    await save();
    return PinCheck.wrong;
  }

  int get pinAttemptsLeft => pinAttempts - _pinFailures % pinAttempts;

  static String _hash(String pin, String salt) {
    var bytes = utf8.encode('$salt:$pin');
    for (var i = 0; i < 10000; i++) {
      bytes = Uint8List.fromList(sha256.convert(bytes).bytes);
    }
    return base64Encode(bytes);
  }

  /// Exposed so the simulator can share the same preferences store.
  SharedPreferences get prefs => _prefs;

  /// Clears everything, back to first launch.
  Future<void> reset() async {
    mode = null;
    partners = [];
    child = null;
    rules = null;
    _pinHash = null;
    _pinSalt = null;
    _pinFailures = 0;
    _pinLockedUntil = null;
    weeklyReviewReminder = false;
    deviceId = null;
    await _prefs.remove(_key);
    await ruleSync?.call([]);
    notifyListeners();
  }
}

enum PinCheck { ok, wrong, locked }

/// Makes [AppSettings] reachable from any widget and rebuilds dependents when it changes.
class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);

  static AppSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
