import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../../widgets/grouped_list.dart';
import '../adult/adult_shell.dart' show BrandTabBar;
import '../adult/settings_screen.dart';
import '../../app/app_settings.dart';
import '../../platform/reminders.dart';
import '../home/encouragement.dart';
import '../resources/home_network_screen.dart';
import 'review_guide_screen.dart';

/// A parent's own phone. Children's data arrives here once accounts link the devices.
class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: switch (_tab) {
        0 => const _Family(),
        1 => const _Alerts(),
        _ => const SettingsScreen(showAccountability: false),
      },
      bottomNavigationBar: BrandTabBar(
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
        items: const [
          (Icons.home_outlined, Icons.home_rounded, 'Family'),
          (Icons.notifications_none_rounded, Icons.notifications_rounded, 'Alerts'),
          (Icons.tune_rounded, Icons.tune_rounded, 'Settings'),
        ],
      ),
    );
  }
}

class _Family extends StatelessWidget {
  const _Family();

  Future<void> _setReminder(BuildContext context, bool on) async {
    final settings = AppScope.of(context);
    final ok = await Reminders.setWeeklyReview(on);
    if (!context.mounted) return;
    if (on && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notifications are off for Steadfast. Turn them on in Settings to get the reminder.')),
      );
      return;
    }
    settings.weeklyReviewReminder = on;
    await settings.save();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text('Family', style: Brand.title()),
          const SizedBox(height: 20),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                const IconTile.gold(Icons.child_care_rounded, size: 48),
                const SizedBox(height: 14),
                Text('No children linked yet', style: Brand.headline),
                const SizedBox(height: 6),
                Text(
                  "Install Steadfast on your child's phone and choose \"My child\". Their requests, "
                  'alerts and screen time will show up here once accounts are live.',
                  textAlign: TextAlign.center,
                  style: Brand.sub,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Section(
            label: 'Until then',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: IconTile(Icons.lock_outline_rounded),
                  title: "Set rules on your child's phone",
                  subtitle: 'Tap the lock on their home screen and enter your PIN',
                ),
                ListRow(
                  leading: IconTile(Icons.verified_user_outlined),
                  title: 'Safety protection is on there',
                  subtitle: 'Adult content and bypass tools blocked',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Section(
            label: 'Your home',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.router_outlined),
                  title: 'Protect your home Wi-Fi',
                  subtitle: 'Laptops, TVs, consoles and guests too',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HomeNetworkScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Section(
            label: 'YouTube Kids',
            footnote: 'Set up "Approved Content Only" from Parent controls on their phone.',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.notifications_none_rounded),
                  title: 'Sunday reminder',
                  subtitle: 'Review what they watched · 7 PM',
                  trailing: Switch(value: settings.weeklyReviewReminder, onChanged: (v) => _setReminder(context, v)),
                ),
                ListRow(
                  leading: const IconTile(Icons.fact_check_outlined),
                  title: 'How to review',
                  subtitle: 'Four steps in YouTube Kids',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ReviewGuideScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          VerseFooter(verse: Encouragement.pickForDay(Encouragement.collections['For parents']!)),
        ],
      ),
    );
  }
}

class _Alerts extends StatelessWidget {
  const _Alerts();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text('Alerts', style: Brand.title()),
          const SizedBox(height: 6),
          Text("Nothing yet. Here's what you'll be told about.", style: Brand.body.copyWith(color: Brand.ink2)),
          const SizedBox(height: 20),
          GroupedList(
            rows: [
              ListRow(
                leading: IconTile(Icons.gpp_maybe_outlined, background: Brand.dangerSoft, color: Brand.danger),
                title: 'A phone goes quiet',
                subtitle: 'No check-in, or Steadfast removed',
              ),
              const ListRow(
                leading: IconTile.gold(Icons.schedule_rounded),
                title: 'Requests',
                subtitle: 'More time or a new app',
              ),
              const ListRow(
                leading: IconTile.neutral(Icons.flag_outlined),
                title: 'Blocked sites',
                subtitle: 'Category and time, never the page',
              ),
              const ListRow(
                leading: IconTile(Icons.wb_sunny_outlined),
                title: 'Growing up',
                subtitle: 'A nudge to loosen limits at birthdays',
              ),
            ],
          ),
          const SizedBox(height: 28),
          const VerseFooter(
            verse: Encouragement('Talk of them when you sit in your house and when you walk by the way.', 'Deuteronomy 6:7'),
          ),
        ],
      ),
    );
  }
}
