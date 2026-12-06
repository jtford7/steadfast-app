import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_settings.dart';
import '../platform/protection_channel.dart';
import '../platform/simulated_protection.dart';
import 'grouped_list.dart';

/// Debug builds only: simulate protection and its events where native protection can't run yet
/// (the iOS Simulator, or an iPhone before Apple enrollment). Renders nothing in release builds.
class DeveloperSection extends StatefulWidget {
  const DeveloperSection({super.key});

  @override
  State<DeveloperSection> createState() => _DeveloperSectionState();
}

class _DeveloperSectionState extends State<DeveloperSection> {
  Future<void> _toggle(bool on) async {
    final settings = AppScope.of(context);
    ProtectionChannel.simulated = on ? SimulatedProtection(settings.prefs) : null;
    settings.simulateProtection = on;
    await settings.save();
    if (mounted) setState(() {});
  }

  Future<void> _flag(String domain, String category, String what) async {
    await ProtectionChannel.simulated?.flag(domain, category);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Simulated: $what')));
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    final on = ProtectionChannel.isSimulated;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Section(
        label: 'Developer',
        footnote:
            'Debug builds only. Simulated protection filters nothing. It lets you try every screen '
            'where real protection can\'t run yet, like the iOS Simulator before Apple enrollment.',
        child: GroupedList(
          rows: [
            ListRow(
              leading: const IconTile.gold(Icons.science_outlined),
              title: 'Simulate protection',
              subtitle: on ? 'On: status and events are pretend' : 'Pretend protection is installed',
              trailing: Switch(value: on, onChanged: _toggle),
            ),
            if (on) ...[
              ListRow(
                leading: const IconTile.neutral(Icons.flag_outlined),
                title: 'Simulate a blocked adult site',
                onTap: () => _flag('adult-site.example', 'adult_or_malware', 'blocked adult site'),
              ),
              ListRow(
                leading: const IconTile.neutral(Icons.hub_outlined),
                title: 'Simulate a bypass attempt',
                onTap: () => _flag('dns.google', 'filter_bypass', 'bypass attempt'),
              ),
              ListRow(
                leading: const IconTile.neutral(Icons.delete_outline_rounded),
                title: 'Clear simulated activity',
                onTap: () async {
                  await ProtectionChannel.simulated?.reset();
                  if (mounted) setState(() {});
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
