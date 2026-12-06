import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';
import '../home/home_screen.dart' show dateLine;

/// The last 7 days, counted from the on-device event log. Counts only, never content.
class WeeklySummaryScreen extends StatefulWidget {
  const WeeklySummaryScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<WeeklySummaryScreen> createState() => _WeeklySummaryScreenState();
}

class WeekCounts {
  const WeekCounts({required this.blocked, required this.bypass, required this.turnedOff, required this.reachedOut});

  final int blocked;
  final int bypass;
  final int turnedOff;
  final int reachedOut;

  factory WeekCounts.from(List<ProtectionEvent> events, DateTime now) {
    final recent = events.where((e) => now.difference(e.at).inDays < 7).toList();
    int count(bool Function(ProtectionEvent) test) => recent.where(test).length;
    return WeekCounts(
      blocked: count((e) => e.type == 'flagged_domain'),
      bypass: count((e) => e.type == 'flagged_domain' && e.fields['category'] == 'filter_bypass'),
      turnedOff: count((e) =>
          (e.type == 'vpn_state_changed' && e.fields['state'] != 'on') ||
          e.type == 'stopped_unexpectedly' ||
          e.type == 'tamper_detected'),
      reachedOut: count((e) => e.type == 'user_checkin'),
    );
  }
}

class _WeeklySummaryScreenState extends State<WeeklySummaryScreen> {
  WeekCounts? _counts;

  @override
  void initState() {
    super.initState();
    widget.channel.recentEvents(limit: 500).then((events) {
      if (mounted) setState(() => _counts = WeekCounts.from(events, DateTime.now()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _counts;
    final now = DateTime.now();
    final partners = AppScope.of(context).partners;
    final names = partners.map((p) => p.name.split(' ').first).join(' and ');
    return Scaffold(
      appBar: brandAppBar(context, title: 'This week'),
      body: c == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text('${dateLine(now.subtract(const Duration(days: 6)))} – today', style: Brand.sub),
                const SizedBox(height: 2),
                Text(c.turnedOff == 0 ? 'A steady week' : 'Keep walking', style: Brand.display(28)),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.7,
                  children: [
                    StatTile(label: 'Sites blocked', value: '${c.blocked}', detail: 'By the family filter'),
                    StatTile(label: 'Bypass attempts', value: '${c.bypass}', detail: 'VPN and DNS tools'),
                    StatTile(label: 'Protection off', value: '${c.turnedOff}', detail: c.turnedOff == 0 ? 'Never turned off' : 'Times it stopped'),
                    StatTile(label: 'Reached out', value: '${c.reachedOut}', detail: 'Messages you sent'),
                  ],
                ),
                const SizedBox(height: 20),
                Section(
                  label: 'Highlights',
                  footnote: partners.isEmpty
                      ? 'Add a partner and this goes to them every Sunday once accounts are live.'
                      : 'Goes to $names every Sunday once accounts are live.',
                  child: GroupedList(
                    rows: [
                      ListRow(
                        leading: c.turnedOff == 0
                            ? const IconTile(Icons.verified_user_outlined)
                            : IconTile(Icons.gpp_maybe_outlined, background: Brand.dangerSoft, color: Brand.danger),
                        title: c.turnedOff == 0 ? 'No protection changes' : 'Protection stopped ${c.turnedOff}×',
                        subtitle: c.turnedOff == 0 ? 'The filter stayed on all week' : 'Your partner would be told each time',
                      ),
                      if (c.reachedOut > 0)
                        ListRow(
                          leading: const IconTile.gold(Icons.chat_bubble_outline_rounded),
                          title: 'You reached out ${c.reachedOut == 1 ? 'once' : '${c.reachedOut} times'}',
                          subtitle: 'That takes strength',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const EncouragementCard(
                  title: 'For the week ahead',
                  verse: Encouragement('Let us consider how to stir up one another to love and good works.', 'Hebrews 10:24'),
                ),
              ],
            ),
    );
  }
}
