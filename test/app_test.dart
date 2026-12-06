import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:steadfast/app/app_settings.dart';
import 'package:steadfast/features/adult/adult_shell.dart' show BrandTabBar;
import 'package:steadfast/features/adult/blocked_screen.dart';
import 'package:steadfast/features/adult/weekly_summary_screen.dart';
import 'package:steadfast/features/controls/youtube_kids_screen.dart';
import 'package:steadfast/content/creation.dart';
import 'package:steadfast/features/home/encouragement.dart';
import 'package:steadfast/features/home/home_screen.dart';
import 'package:steadfast/features/resources/home_network_screen.dart';
import 'package:steadfast/features/safety/safety_screen.dart';
import 'package:steadfast/main.dart';
import 'package:steadfast/platform/protection_channel.dart';
import 'package:steadfast/platform/reminders.dart';
import 'package:steadfast/platform/simulated_protection.dart';
import 'package:steadfast/theme/brand.dart';
import 'package:steadfast/widgets/rainbow_logo.dart';

const _channel = MethodChannel('steadfast/protection');

/// Answers channel calls; anything not listed returns null ("not supported").
void mockNative(WidgetTester tester, [Map<String, Object?> answers = const {}]) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async => answers[call.method]);
}

Future<AppSettings> settingsWith(Map<String, Object?>? saved) async {
  SharedPreferences.setMockInitialValues(saved == null ? {} : {'steadfast.settings.v1': jsonEncode(saved)});
  return AppSettings.load();
}

Future<void> pumpFrames(WidgetTester tester) async {
  // The splash spinner animates forever, so pump frames rather than settle.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => Brand.useWebFonts = false);

  testWidgets('first launch: splash, then why guardrails, then choose a mode', (tester) async {
    mockNative(tester);
    final settings = await settingsWith(null);
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    expect(find.text('JAMES 1:12'), findsOneWidget);
    await pumpFrames(tester);
    expect(find.text('Guardrails,\nnot a cage.'), findsOneWidget);
    expect(find.text('Deuteronomy 22:8'), findsOneWidget);

    await tester.tap(find.text('Set up Steadfast'));
    await pumpFrames(tester);
    expect(find.text('Who will use this phone?'), findsOneWidget);
    expect(find.text('My child'), findsOneWidget);
    expect(find.text("I'm someone's partner"), findsOneWidget);
  });

  testWidgets('adult mode opens home with the partner and reach-out button', (tester) async {
    mockNative(tester);
    final settings = await settingsWith({
      'mode': 'adult',
      'partners': [
        {'name': 'Mark Reynolds', 'contact': '555 555 0142'},
      ],
    });
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    await pumpFrames(tester);
    expect(find.text(greeting(DateTime.now())), findsOneWidget);
    expect(find.text("I'm struggling"), findsOneWidget);
    expect(find.text('Message Mark right now'), findsOneWidget);
    expect(find.text('Mark is walking with you'), findsOneWidget);
    expect(find.text('Partners'), findsOneWidget);
  });

  testWidgets('child mode opens the child home with limits and always-available contacts', (tester) async {
    mockNative(tester, {'getStatus': {'vpnOn': true}});
    final settings = await settingsWith({
      'mode': 'child',
      'child': {'name': 'Ella', 'band': 'preteen', 'parentName': 'Mom', 'parentPhone': '5550100'},
    });
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    await pumpFrames(tester);
    expect(find.text('Hi, Ella'), findsOneWidget);
    expect(find.text('Protected'), findsOneWidget);
    expect(find.text('3 hr'), findsOneWidget); // preteen total limit, no usage access
    expect(find.text('Call Mom'), findsOneWidget);
    expect(find.text('Emergency'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows the protected card with live counts when the VPN is on', (tester) async {
    mockNative(tester, {'getStatus': {'vpnOn': true, 'usageAccess': true, 'flaggedToday': 2}});
    final settings = await settingsWith({'mode': 'adult'});
    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: const Scaffold(body: HomeScreen()))),
    );
    await tester.pumpAndSettle();
    expect(find.text("You're protected"), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Invite a partner'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blocked moment names the category and the partner, never the page', (tester) async {
    mockNative(tester);
    final settings = await settingsWith({
      'mode': 'adult',
      'partners': [
        {'name': 'Mark Reynolds', 'contact': 'mark@example.com'},
      ],
    });
    final event = ProtectionEvent(
      type: 'flagged_domain',
      at: DateTime(2026, 9, 21, 22, 42),
      fields: {'domain': 'dns.google', 'category': 'filter_bypass'},
    );
    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: BlockedScreen(event: event))),
    );
    await tester.pumpAndSettle();
    expect(find.text('We blocked that for you'), findsOneWidget);
    expect(find.textContaining('filter-bypass tool'), findsOneWidget);
    expect(find.textContaining('10:42 PM'), findsOneWidget);
    expect(find.text("I'm struggling. Reach out to Mark"), findsOneWidget);
    expect(find.textContaining('dns.google'), findsNothing);
  });

  test('regular YouTube is blocked for younger kids and synced to the VPN on every save', () async {
    final synced = <List<String>>[];
    AppSettings.ruleSync = (d) async => synced.add(d);
    addTearDown(() => AppSettings.ruleSync = null);

    final s = await settingsWith(null);
    await s.setUpChild(const ChildProfile(name: 'Ella', band: AgeBand.preteen), pin: '1234');
    expect(s.blockedDomains, contains('youtube.com'));
    expect(s.blockedDomains, isNot(contains('youtubekids.com')));
    expect(synced.last, s.blockedDomains);

    s.rules!.blockRegularYouTube = false;
    await s.save();
    expect(synced.last, isEmpty);

    expect(ChildRules.forBand(AgeBand.teen).blockRegularYouTube, isFalse);
    await s.reset();
    expect(synced.last, isEmpty);
  });

  test('weekly review lands on the next Sunday at 7 PM', () {
    tzdata.initializeTimeZones();
    final chicago = tz.getLocation('America/Chicago');
    tz.TZDateTime at(int m, int d, int h, [int min = 0]) => tz.TZDateTime(chicago, 2026, m, d, h, min);
    expect(Reminders.nextSundayEvening(at(9, 21, 12)), at(9, 27, 19)); // Monday
    expect(Reminders.nextSundayEvening(at(9, 27, 18)), at(9, 27, 19)); // Sunday, before 7
    expect(Reminders.nextSundayEvening(at(9, 27, 19, 30)), at(10, 4, 19)); // Sunday, after 7
  });

  testWidgets('YouTube Kids guide tracks steps and the blocking switch', (tester) async {
    final synced = <List<String>>[];
    AppSettings.ruleSync = (d) async => synced.add(d);
    addTearDown(() => AppSettings.ruleSync = null);
    final settings = await settingsWith(null);
    await settings.setUpChild(const ChildProfile(name: 'Ella', band: AgeBand.young), pin: '1234');
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: const YouTubeKidsScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('0 of 5 done'), findsOneWidget);
    expect(find.text('Choose "Approved Content Only"'), findsOneWidget);

    await tester.tap(find.text('Choose "Approved Content Only"'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 of 5 done'), findsOneWidget);
    expect(settings.rules!.youtubeKidsSteps, {'approved'});

    await tester.scrollUntilVisible(find.byType(Switch), 200);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(settings.rules!.blockRegularYouTube, isFalse);
    expect(synced.last, isEmpty);
  });

  testWidgets('dark mode switches live and survives a restart', (tester) async {
    mockNative(tester);
    final settings = await settingsWith({'mode': 'adult'});
    addTearDown(() => Brand.use(Brightness.light));
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    await pumpFrames(tester);
    expect(Brand.isDark, isFalse);

    await settings.setThemeMode(ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400)); // theme cross-fade
    expect(Brand.isDark, isTrue);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(Theme.of(tester.element(find.byWidget(scaffold))).scaffoldBackgroundColor, Palette.dark.bg);

    final reloaded = await AppSettings.load();
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  test('every creation photo is bundled and credited', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final credits = (jsonDecode(await rootBundle.loadString('assets/nature/credits.json')) as List)
        .cast<Map<String, dynamic>>();
    final credited = {for (final c in credits) c['key']};
    for (final p in CreationPhoto.all) {
      expect(credited, contains(p.key));
      expect((await rootBundle.load(p.asset)).lengthInBytes, greaterThan(20000));
    }
    for (final c in credits) {
      expect(c['license'], anyOf('Public domain', 'CC0', startsWith('CC BY ')));
      expect(c['license'], isNot(contains('SA')));
    }
  });

  testWidgets('where protection is not built yet, safety says coming instead of off', (tester) async {
    mockNative(tester); // no native side, like iPhone today
    final settings = await settingsWith({'mode': 'adult'});
    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: const SafetyScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Coming to iPhone'), findsOneWidget);
    expect(find.text('Off'), findsNothing);
    expect(find.textContaining('protections on'), findsNothing);
  });

  testWidgets('home Wi-Fi guide shows the addresses for the chosen filter', (tester) async {
    final settings = await settingsWith({'mode': 'parent'});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: const HomeNetworkScreen())),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('1.0.0.3'), 200);
    expect(find.text('1.1.1.3'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('CleanBrowsing Family'), -200);
    await tester.tap(find.text('CleanBrowsing Family'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('185.228.169.168'), 200);
    expect(find.text('185.228.168.168'), findsOneWidget);
    expect(find.text('1.1.1.3'), findsNothing);

    await tester.scrollUntilVisible(find.text('NextDNS'), -200);
    await tester.tap(find.text('NextDNS'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Open NextDNS'), 200);
    expect(find.text('Open NextDNS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('simulated protection turns on, flags a site, and is labeled as simulated', (tester) async {
    mockNative(tester); // no native side, like the iOS Simulator
    final settings = await settingsWith({'mode': 'adult', 'simulateProtection': true});
    ProtectionChannel.simulated = SimulatedProtection(settings.prefs);
    addTearDown(() => ProtectionChannel.simulated = null);

    await tester.pumpWidget(
      AppScope(settings: settings, child: MaterialApp(theme: Brand.theme(), home: const Scaffold(body: HomeScreen()))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Protection is off'), findsOneWidget);

    await tester.tap(find.text('Turn on protection'));
    await tester.pump(const Duration(seconds: 1)); // HomeScreen waits for the service to start
    await tester.pumpAndSettle();
    expect(find.text("You're protected"), findsOneWidget);
    expect(find.textContaining('Simulated for testing'), findsOneWidget);

    await ProtectionChannel.simulated!.flag('adult-site.example', 'adult_or_malware');
    final events = await const ProtectionChannel().recentEvents();
    expect(events.first.type, 'flagged_domain');
    expect((await const ProtectionChannel().status()).flaggedToday, 1);

    // It survives a restart, like real protection would.
    final again = SimulatedProtection(settings.prefs);
    expect(again.isOn, isTrue);
    expect(again.recent(10).length, 2);
  });

  testWidgets('finishing adult setup turns protection on by default', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      return call.method == 'startProtection' ? true : null;
    });
    final settings = await settingsWith(null);
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    await pumpFrames(tester);
    await tester.tap(find.text('Set up Steadfast'));
    await pumpFrames(tester);
    await tester.tap(find.text('Continue'));
    await pumpFrames(tester);
    await tester.tap(find.text('Skip'));
    await pumpFrames(tester);
    expect(find.text('Lock Steadfast'), findsOneWidget);
    expect(find.text('Turn off protection'), findsOneWidget); // listed as needing the lock

    await tester.tap(find.text('Lock and turn on protection'));
    await pumpFrames(tester);
    expect(calls, contains('startProtection'));
    expect(settings.mode, AppMode.adult);
    expect(find.text("I'm struggling"), findsOneWidget); // home
  });

  test('age presets get stricter for younger children', () {
    final young = ChildRules.forBand(AgeBand.young);
    final teen = ChildRules.forBand(AgeBand.teen);
    expect(young.sites[SiteCategory.video], isTrue);
    expect(teen.sites[SiteCategory.social], isFalse);
    expect(young.totalMinutes, lessThan(teen.totalMinutes));
    expect(teen.apps[AppCategory.dating], AppRule.blocked);
  });

  test('settings survive a save and reload', () async {
    final s = await settingsWith(null);
    await s.setUpChild(const ChildProfile(name: 'Sam', band: AgeBand.teen), pin: '2468');
    s.rules!.limits['games'] = 45;
    await s.save();
    final reloaded = await AppSettings.load();
    expect(reloaded.mode, AppMode.child);
    expect(reloaded.child!.name, 'Sam');
    expect(reloaded.rules!.limits['games'], 45);
    expect(reloaded.hasPin, isTrue);
    expect(await reloaded.checkPin('2468'), PinCheck.ok);
    expect(jsonEncode(reloaded.child!.toJson()), isNot(contains('2468')));
  });

  test('parent PIN locks after five wrong tries, longer each time', () async {
    final s = await settingsWith(null);
    await s.setUpChild(const ChildProfile(name: 'Ella', band: AgeBand.preteen), pin: '1234');
    final t = DateTime(2026, 9, 21, 12);
    for (var i = 0; i < 4; i++) {
      expect(await s.checkPin('0000', now: t), PinCheck.wrong);
    }
    expect(s.pinAttemptsLeft, 1);
    expect(await s.checkPin('0000', now: t), PinCheck.locked);
    // Even the right PIN is refused during the lockout.
    expect(await s.checkPin('1234', now: t.add(const Duration(seconds: 30))), PinCheck.locked);
    expect(await s.checkPin('1234', now: t.add(const Duration(minutes: 2))), PinCheck.ok);
    expect(s.pinAttemptsLeft, AppSettings.pinAttempts);
  });

  testWidgets('parent controls open only after the right PIN', (tester) async {
    mockNative(tester, {'getStatus': {'vpnOn': true}});
    final settings = await settingsWith(null);
    await settings.setUpChild(const ChildProfile(name: 'Ella', band: AgeBand.preteen), pin: '1234');
    await tester.pumpWidget(SteadfastApp(settings: settings, splashDuration: const Duration(milliseconds: 10)));
    await pumpFrames(tester);

    await tester.tap(find.byTooltip('Parent controls'));
    await pumpFrames(tester);
    expect(find.text('Enter parent PIN'), findsOneWidget);

    for (final d in ['9', '9', '9', '9']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await pumpFrames(tester);
    expect(find.textContaining('Wrong PIN. 4 tries left'), findsOneWidget);
    expect(find.text('Parent controls'), findsNothing);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await pumpFrames(tester);
    expect(find.text('Parent controls'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Change parent PIN'), 200);
    expect(find.text('Change parent PIN'), findsOneWidget);
  });

  test('weekly counts only look at the last 7 days', () {
    final now = DateTime(2026, 9, 21, 12);
    ProtectionEvent e(String type, int daysAgo, [Map<String, dynamic> f = const {}]) =>
        ProtectionEvent(type: type, at: now.subtract(Duration(days: daysAgo)), fields: f);
    final c = WeekCounts.from([
      e('flagged_domain', 1, {'category': 'filter_bypass'}),
      e('flagged_domain', 2, {'category': 'adult_or_malware'}),
      e('flagged_domain', 9),
      e('vpn_state_changed', 3, {'state': 'off'}),
      e('vpn_state_changed', 3, {'state': 'on'}),
      e('user_checkin', 0),
    ], now);
    expect(c.blocked, 2);
    expect(c.bypass, 1);
    expect(c.turnedOff, 1);
    expect(c.reachedOut, 1);
  });

  test('status map parsing', () {
    final s = ProtectionStatus.fromMap({'vpnOn': true, 'usageAccess': false, 'flaggedToday': 3});
    expect(s.supported, isTrue);
    expect(s.vpnOn, isTrue);
    expect(s.flaggedToday, 3);
    expect(s.fullyProtected, isTrue);
    expect(ProtectionStatus.fromMap({'vpnOn': true, 'privateDnsStrict': true}).fullyProtected, isFalse);
    expect(ProtectionStatus.unsupported.fullyProtected, isFalse);
  });

  test('encouragement rotates daily and stays stable within a day', () {
    final morning = Encouragement.forToday(DateTime(2026, 9, 21, 7));
    final night = Encouragement.forToday(DateTime(2026, 9, 21, 23));
    final tomorrow = Encouragement.forToday(DateTime(2026, 9, 22, 7));
    expect(morning.reference, night.reference);
    expect(morning.reference, isNot(tomorrow.reference));
  });

  test('greeting and date line', () {
    expect(greeting(DateTime(2026, 9, 21, 7)), 'Good morning');
    expect(greeting(DateTime(2026, 9, 21, 13)), 'Good afternoon');
    expect(greeting(DateTime(2026, 9, 21, 20)), 'Good evening');
    expect(dateLine(DateTime(2026, 9, 21)), 'Monday, September 21');
  });

  testWidgets('rainbow logo renders', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: Brand.theme(), home: const Scaffold(body: Center(child: RainbowLogo()))));
    expect(find.byType(RainbowLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab bar shows a badge only for counts above zero', (tester) async {
    Future<void> pump(List<int> badges) => tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(),
        home: Scaffold(
          bottomNavigationBar: BrandTabBar(
            index: 0,
            onChanged: (_) {},
            badges: badges,
            items: const [
              (Icons.notifications_none_rounded, Icons.notifications_rounded, 'Alerts'),
              (Icons.people_outline_rounded, Icons.people_rounded, 'People'),
            ],
          ),
        ),
      ),
    );
    await pump([0]);
    expect(find.byType(Badge), findsNothing);
    await pump([3]);
    expect(find.text('3'), findsOneWidget);
    await pump([12]);
    expect(find.text('9+'), findsOneWidget);
  });
}
