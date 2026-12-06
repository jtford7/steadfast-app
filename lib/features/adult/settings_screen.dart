import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../theme/brand.dart';
import '../../widgets/appearance_picker.dart';
import '../../widgets/developer_section.dart';
import '../../widgets/grouped_list.dart';
import '../../platform/protection_channel.dart';
import '../activity/activity_screen.dart';
import '../lock/lock_prompt.dart';
import '../onboarding/why_screen.dart';
import '../resources/home_network_screen.dart';
import '../safety/safety_screen.dart';
import 'photo_credits_screen.dart';
import 'weekly_summary_screen.dart';

/// Settings for adult and parent modes.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.showAccountability = true});

  final bool showAccountability;

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  String? _partnerName(AppSettings s) => s.primaryPartner?.name.split(' ').first;

  Future<void> _turnOff(BuildContext context) async {
    final settings = AppScope.of(context);
    if (!await confirmWithLock(context, action: 'turn off protection', partnerName: _partnerName(settings))) return;
    await const ProtectionChannel().stopProtection();
    if (!context.mounted) return;
    final who = _partnerName(settings);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(who == null ? 'Protection is off.' : 'Protection is off. $who has been told.')),
    );
  }

  Future<void> _changeMode(BuildContext context) async {
    final settings = AppScope.of(context);
    if (showAccountability &&
        !await confirmWithLock(context, action: 'start over', partnerName: _partnerName(settings))) {
      return;
    }
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Start over?'),
        content: const Text(
          'This clears Steadfast\'s settings on this phone and returns to setup. '
          'Once accounts are live, your partner will be told when this happens.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Start over')),
        ],
      ),
    );
    if (ok != true) return;
    await const ProtectionChannel().removeUninstallGuard(); // unlocked above, so no tamper alert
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
            label: 'Protection',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.verified_user_outlined),
                  title: 'Safety protection',
                  subtitle: 'What every mode blocks',
                  onTap: () => _push(context, const SafetyScreen()),
                ),
                ListRow(
                  leading: const IconTile(Icons.router_outlined),
                  title: 'Protect your home Wi-Fi',
                  subtitle: 'Cover every device, not just this phone',
                  onTap: () => _push(context, const HomeNetworkScreen()),
                ),
                if (showAccountability)
                  ListRow(
                    leading: const IconTile.neutral(Icons.power_settings_new_rounded),
                    title: 'Turn off protection',
                    subtitle: 'Needs the lock password',
                    onTap: () => _turnOff(context),
                  ),
                if (showAccountability) ...[
                  ListRow(
                    leading: const IconTile(Icons.history_rounded),
                    title: 'What partners see',
                    subtitle: 'Everything recorded on this phone',
                    onTap: () => _push(context, const ActivityScreen(standalone: true)),
                  ),
                  ListRow(
                    leading: const IconTile(Icons.insights_rounded),
                    title: 'Weekly summary',
                    subtitle: 'The last 7 days',
                    onTap: () => _push(context, const WeeklySummaryScreen()),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Section(label: 'Display', child: AppearancePicker()),
          const SizedBox(height: 20),
          Section(
            label: 'About',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile.gold(Icons.fence_rounded),
                  title: 'Why guardrails',
                  subtitle: 'Deuteronomy 22:8',
                  onTap: () => _push(context, const WhyScreen(revisit: true)),
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.landscape_outlined),
                  title: 'Photo credits',
                  subtitle: 'National parks and natural wonders',
                  onTap: () => _push(context, const PhotoCreditsScreen()),
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.restart_alt_rounded),
                  title: 'Start over',
                  subtitle: 'Choose a different mode',
                  onTap: () => _changeMode(context),
                ),
              ],
            ),
          ),
          const DeveloperSection(),
        ],
      ),
    );
  }
}
