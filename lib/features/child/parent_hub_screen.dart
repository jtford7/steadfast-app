import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/appearance_picker.dart';
import '../../widgets/developer_section.dart';
import '../../widgets/grouped_list.dart';
import '../activity/activity_screen.dart';
import '../controls/content_screen.dart';
import '../controls/limits_screen.dart';
import '../controls/youtube_kids_screen.dart';
import '../resources/home_network_screen.dart';
import '../safety/safety_screen.dart';
import 'pin_screen.dart';

/// Parent controls on the child's phone, opened behind the parent PIN (see KidHomeScreen).
/// Until accounts exist, this is where a parent sets rules. Leaving the app locks it again.
class ParentHubScreen extends StatefulWidget {
  const ParentHubScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<ParentHubScreen> createState() => _ParentHubScreenState();
}

class _ParentHubScreenState extends State<ParentHubScreen> with WidgetsBindingObserver {
  ProtectionStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
    // Handing the phone back shouldn't leave the rules unlocked.
    if (state == AppLifecycleState.paused && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _changePin() {
    final settings = AppScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pinContext) => PinScreen.create(
          title: 'New parent PIN',
          subtitle: 'Choose four digits you\'ll remember.',
          onCreated: (pin) async {
            await settings.setPin(pin);
            if (!pinContext.mounted) return;
            Navigator.of(pinContext).pop();
            ScaffoldMessenger.of(pinContext).showSnackBar(const SnackBar(content: Text('Parent PIN changed.')));
          },
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    final s = await widget.channel.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _turnOn() async {
    setState(() => _busy = true);
    await widget.channel.startProtection();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _turnOff() async {
    final name = AppScope.of(context).child!.name;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Turn off protection?'),
        content: Text('$name\'s phone won\'t be filtered until you turn it back on here.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Turn off')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.channel.stopProtection();
    await _refresh();
  }

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _startOver() async {
    final settings = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Remove child mode?'),
        content: const Text("This clears this phone's rules and returns to setup."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.channel.removeUninstallGuard(); // parent hub is behind the PIN, so no tamper alert
    await settings.reset();
    if (mounted) goHome(context, null);
  }

  @override
  Widget build(BuildContext context) {
    final child = AppScope.of(context).child!;
    final s = _status;
    return Scaffold(
      appBar: brandAppBar(context, title: 'Parent controls'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SurfaceCard(
            child: Row(
              children: [
                const IconTile(Icons.phone_android_rounded, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("${child.name}'s phone", style: Brand.headline),
                      Text('${child.band.label} · ${child.band.style}', style: Brand.sub),
                    ],
                  ),
                ),
                if (s != null && s.vpnOn) const Tag('Protected'),
              ],
            ),
          ),
          if (s != null && s.supported && s.vpnOn) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _turnOff,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: Brand.danger,
                side: BorderSide(color: Brand.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Brand.radiusControl)),
              ),
              icon: const Icon(Icons.power_settings_new_rounded, size: 18),
              label: const Text('Turn off protection'),
            ),
          ],
          if (s != null && s.supported && !s.vpnOn) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: _busy ? null : _turnOn, child: Text(_busy ? 'Starting…' : 'Turn on protection')),
          ],
          if (s != null && s.supported && s.vpnOn && !s.uninstallGuard) ...[
            const SizedBox(height: 12),
            GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile.neutral(Icons.delete_forever_outlined),
                  title: 'Turn on uninstall protection',
                  subtitle: 'So Steadfast can\'t be deleted without you knowing',
                  onTap: () async {
                    await widget.channel.enableUninstallGuard();
                    await _refresh();
                  },
                ),
              ],
            ),
          ],
          if (s != null && s.supported && !s.usageAccess) ...[
            const SizedBox(height: 12),
            GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile.neutral(Icons.timer_outlined),
                  title: 'Allow usage access',
                  subtitle: 'Needed for time limits and time left',
                  onTap: widget.channel.openUsageAccessSettings,
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Section(
            label: 'Rules for ${child.name}',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.block_rounded),
                  title: 'Websites and apps',
                  subtitle: 'What stays blocked',
                  onTap: () => _push(const ContentScreen()),
                ),
                ListRow(
                  leading: const IconTile(Icons.smart_display_outlined),
                  title: 'YouTube Kids',
                  subtitle:
                      'Approved videos only · ${AppScope.of(context).rules!.youtubeKidsSteps.length} of ${YouTubeKidsScreen.steps.length} steps done',
                  onTap: () => _push(const YouTubeKidsScreen()),
                ),
                ListRow(
                  leading: const IconTile(Icons.schedule_rounded),
                  title: 'Time limits',
                  subtitle: 'Bedtime, school time, daily limits',
                  onTap: () => _push(const LimitsScreen()),
                ),
                ListRow(
                  leading: const IconTile(Icons.verified_user_outlined),
                  title: 'Safety protection',
                  subtitle: 'Always on in every mode',
                  onTap: () => _push(const SafetyScreen()),
                ),
                ListRow(
                  leading: const IconTile(Icons.router_outlined),
                  title: 'Protect your home Wi-Fi',
                  subtitle: 'Cover every device in the house',
                  onTap: () => _push(const HomeNetworkScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Section(label: 'Display', child: AppearancePicker()),
          const SizedBox(height: 20),
          Section(
            label: 'This phone',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile.neutral(Icons.history_rounded),
                  title: 'Activity',
                  subtitle: 'Blocked sites and requests',
                  onTap: () => _push(const ActivityScreen(standalone: true)),
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.pin_outlined),
                  title: 'Change parent PIN',
                  onTap: _changePin,
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.restart_alt_rounded),
                  title: 'Remove child mode',
                  onTap: _startOver,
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
