import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../backend/backend.dart';
import '../../backend/push.dart';
import '../../theme/brand.dart';
import '../../widgets/appearance_picker.dart';
import '../../widgets/grouped_list.dart';
import '../adult/adult_shell.dart' show BrandTabBar;
import '../home/encouragement.dart';
import '../resources/home_network_screen.dart';
import 'partner_join_screen.dart';

/// The partner's app: alerts, the people they walk with, and settings.
///
/// The shell holds the Firestore subscriptions, not the tabs. Tabs used to open a new listener on
/// every rebuild and showed "no data yet" as an empty list, so straight after accepting an invite
/// the People tab could look empty until the app reopened (DECISIONS.md, 2026-09-22). A listener
/// that fails stays closed, so pulling down, coming back from the join screen and returning to the
/// app all open fresh ones.
class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key});

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> with WidgetsBindingObserver {
  int _tab = 0;
  late final Future<bool> _ready = Backend.ensureReady();

  List<PartnerAlert>? _alerts;
  List<Watched>? _people;
  Object? _alertsError;
  Object? _peopleError;
  StreamSubscription<List<PartnerAlert>>? _alertsSub;
  StreamSubscription<List<Watched>>? _peopleSub;

  bool get _signedIn => Backend.partnerEmail != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ready.then((ok) {
      if (!ok || !_signedIn || !mounted) return;
      // Register for pushes once signed in, so alerts arrive while the app is closed.
      Push.register();
      _subscribe();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alertsSub?.cancel();
    _peopleSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only when something went wrong: a healthy listener keeps itself up to date.
    if (state == AppLifecycleState.resumed && (_alertsError != null || _peopleError != null)) _subscribe();
  }

  /// Opens fresh listeners, keeping what's on screen until the new data arrives.
  Future<void> _subscribe() async {
    if (!_signedIn) return;
    await _alertsSub?.cancel();
    await _peopleSub?.cancel();
    final alertsFirst = Completer<void>();
    final peopleFirst = Completer<void>();
    void done(Completer<void> c) {
      if (!c.isCompleted) c.complete();
    }

    _alertsSub = Backend.alerts().listen(
      (a) {
        done(alertsFirst);
        if (!mounted) return;
        setState(() {
          _alerts = a;
          _alertsError = null;
        });
      },
      onError: (Object e) {
        debugPrint('Alerts stream failed: $e');
        done(alertsFirst);
        if (mounted) setState(() => _alertsError = e);
      },
    );
    _peopleSub = Backend.watching().listen(
      (p) {
        done(peopleFirst);
        if (!mounted) return;
        setState(() {
          _people = p;
          _peopleError = null;
        });
      },
      onError: (Object e) {
        debugPrint('People stream failed: $e');
        done(peopleFirst);
        if (mounted) setState(() => _peopleError = e);
      },
    );
    // Lets pull-to-refresh spin until there's an answer, but never forever.
    await Future.wait([alertsFirst.future, peopleFirst.future])
        .timeout(const Duration(seconds: 10), onTimeout: () => []);
  }

  Future<void> _join() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const PartnerJoinScreen(onboarding: false)));
    if (mounted) await _subscribe();
  }

  int get _unreadUrgent => _alerts?.where((a) => a.urgent && !a.read).length ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<bool>(
        future: _ready,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data != true || !_signedIn) return const _SignedOut();
          return switch (_tab) {
            0 => _Alerts(alerts: _alerts, error: _alertsError, onRefresh: _subscribe),
            1 => _People(people: _people, error: _peopleError, onRefresh: _subscribe, onJoin: _join),
            _ => const _Settings(),
          };
        },
      ),
      bottomNavigationBar: BrandTabBar(
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
        badges: [_unreadUrgent],
        items: const [
          (Icons.notifications_none_rounded, Icons.notifications_rounded, 'Alerts'),
          (Icons.people_outline_rounded, Icons.people_rounded, 'People'),
          (Icons.tune_rounded, Icons.tune_rounded, 'Settings'),
        ],
      ),
    );
  }
}

/// Shown when a list couldn't load, with a way to try again.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SurfaceCard(
        child: Row(
          children: [
            const IconTile.neutral(Icons.cloud_off_rounded),
            const SizedBox(width: 12),
            Expanded(child: Text('Couldn\'t load the latest. Check your connection.', style: Brand.sub)),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Sign in to see alerts', style: Brand.title(), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const PartnerJoinScreen(onboarding: false))),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} hr ago';
  return '${t.month}/${t.day}';
}

({IconData icon, bool danger, bool gold}) _look(String kind) => switch (kind) {
  'protection_off' || 'went_quiet' || 'tamper' => (icon: Icons.gpp_maybe_outlined, danger: true, gold: false),
  'reached_out' => (icon: Icons.chat_bubble_outline_rounded, danger: false, gold: true),
  'flagged' => (icon: Icons.flag_outlined, danger: false, gold: false),
  _ => (icon: Icons.verified_user_outlined, danger: false, gold: false),
};

class _Alerts extends StatelessWidget {
  const _Alerts({required this.alerts, required this.error, required this.onRefresh});

  /// Null until the first answer arrives.
  final List<PartnerAlert>? alerts;
  final Object? error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final alerts = this.alerts;
    final urgent = alerts?.where((a) => a.urgent && !a.read).toList() ?? const [];
    final rest = alerts?.where((a) => !urgent.contains(a)).toList() ?? const [];
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('Alerts', style: Brand.title()),
            const SizedBox(height: 16),
            if (error != null) _LoadError(onRetry: onRefresh),
            if (alerts == null && error == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (alerts != null && alerts.isEmpty)
              SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Column(
                  children: [
                    const IconTile.ok(Icons.verified_user_outlined, size: 44),
                    const SizedBox(height: 12),
                    Text('All quiet', style: Brand.headline),
                    const SizedBox(height: 4),
                    Text(
                      'You\'ll be told here, and by notification, when something needs you.',
                      textAlign: TextAlign.center,
                      style: Brand.sub,
                    ),
                  ],
                ),
              )
            else ...[
              for (final a in urgent) ...[_UrgentCard(alert: a), const SizedBox(height: 12)],
              if (rest.isNotEmpty)
                Section(
                  label: urgent.isEmpty ? 'Recent' : 'Earlier',
                  child: GroupedList(
                    rows: [
                      for (final a in rest)
                        ListRow(
                          leading: _tile(a.kind),
                          title: a.title,
                          subtitle: a.body,
                          trailing: Text(_ago(a.at), style: Brand.sub),
                        ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 24),
            const VerseFooter(
              verse: Encouragement('If someone is caught in a sin, restore that person gently.', 'Galatians 6:1'),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _tile(String kind) {
    final l = _look(kind);
    if (l.danger) return IconTile.danger(l.icon);
    if (l.gold) return IconTile.gold(l.icon);
    return IconTile(l.icon);
  }
}

class _UrgentCard extends StatelessWidget {
  const _UrgentCard({required this.alert});

  final PartnerAlert alert;

  @override
  Widget build(BuildContext context) {
    final l = _look(alert.kind);
    final color = l.danger ? Brand.danger : Brand.accentText;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: l.danger ? Brand.dangerSoft : Brand.accentSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(l.icon, background: color, color: Colors.white, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(alert.title, style: Brand.headline.copyWith(color: color)),
                        ),
                        Text(_ago(alert.at), style: TextStyle(fontSize: 12, color: color)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(alert.body, style: Brand.body.copyWith(fontSize: 14, color: Brand.ink2)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            alert.kind == 'reached_out'
                ? 'They asked for help. A call or a short text now means a lot.'
                : 'Lead with grace. Ask how they\'re doing before you ask what happened.',
            style: Brand.sub,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Backend.markRead(alert.id),
            style: FilledButton.styleFrom(
              backgroundColor: Brand.surface,
              foregroundColor: Brand.ink,
              minimumSize: const Size.fromHeight(44),
            ),
            child: const Text('I\'ve reached out'),
          ),
        ],
      ),
    );
  }
}

class _People extends StatelessWidget {
  const _People({required this.people, required this.error, required this.onRefresh, required this.onJoin});

  /// Null until the first answer arrives.
  final List<Watched>? people;
  final Object? error;
  final Future<void> Function() onRefresh;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final people = this.people;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('People', style: Brand.title()),
            const SizedBox(height: 6),
            Text('The people you walk with.', style: Brand.body.copyWith(color: Brand.ink2)),
            const SizedBox(height: 20),
            if (error != null) _LoadError(onRetry: onRefresh),
            if (people == null && error == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (people != null && people.isEmpty) ...[
              SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  children: [
                    const IconTile(Icons.people_outline_rounded, size: 44),
                    const SizedBox(height: 12),
                    Text('No one yet', style: Brand.headline),
                    const SizedBox(height: 4),
                    Text(
                      'When someone shares their invite code with you, enter it below. Just accepted one? '
                      'Pull down to refresh.',
                      textAlign: TextAlign.center,
                      style: Brand.sub,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ] else
              for (final p in people ?? const <Watched>[]) ...[
                _PersonCard(key: ValueKey(p.ownerUid), person: p),
                const SizedBox(height: 12),
              ],
            GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.add_rounded),
                  title: 'Walk with someone else',
                  subtitle: 'Enter their invite code',
                  onTap: onJoin,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const VerseFooter(
              verse: Encouragement('As iron sharpens iron, so one person sharpens another.', 'Proverbs 27:17'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonCard extends StatefulWidget {
  const _PersonCard({super.key, required this.person});

  final Watched person;

  @override
  State<_PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<_PersonCard> {
  // Kept across rebuilds: every new alert rebuilds the shell, and a new stream each time would
  // flash "Loading" on every card.
  late final Stream<OwnerStatus> _status = Backend.statusOf(widget.person.ownerUid);

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    return StreamBuilder<OwnerStatus>(
      stream: _status,
      builder: (context, snap) {
        final s = snap.data;
        final (label, danger) = switch (s) {
          null => ('Loading', false),
          OwnerStatus(known: false) => ('Not checked in yet', false),
          OwnerStatus(quiet: true) => ('Phone went quiet', true),
          OwnerStatus(protectionOn: false) => ('Protection off', true),
          _ => ('Protected', false),
        };
        return SurfaceCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Brand.primarySoft,
                child: Text(
                  person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
                  style: TextStyle(fontWeight: FontWeight.w600, color: Brand.primaryText),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person.name, style: Brand.headline),
                    Text(
                      s?.lastSeen == null ? 'No check-in yet' : 'Checked in ${_ago(s!.lastSeen!).toLowerCase()}',
                      style: Brand.sub,
                    ),
                  ],
                ),
              ),
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: danger ? Brand.dangerSoft : Brand.okSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: danger ? Brand.danger : Brand.ok,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Settings extends StatelessWidget {
  const _Settings();

  Future<void> _signOut(BuildContext context) async {
    final settings = AppScope.of(context);
    await Backend.signOut();
    await settings.reset();
    if (context.mounted) goHome(context, null);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text('Settings', style: Brand.title()),
          const SizedBox(height: 20),
          Section(
            label: 'Account',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.alternate_email_rounded),
                  title: Backend.partnerEmail ?? 'Not signed in',
                  subtitle: 'Partner account',
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.logout_rounded),
                  title: 'Sign out',
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Section(
            label: 'Resources',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.router_outlined),
                  title: 'Protect your home Wi-Fi',
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HomeNetworkScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Section(label: 'Display', child: AppearancePicker()),
        ],
      ),
    );
  }
}
