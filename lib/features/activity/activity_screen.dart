import 'package:flutter/material.dart';

import '../../platform/protection_channel.dart';
import '../../app/app_settings.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../adult/blocked_screen.dart';

/// Everything recorded on this device: exactly what a partner will be able to see.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.channel = const ProtectionChannel(), this.standalone = false});

  final ProtectionChannel channel;

  /// Pushed from Settings (own app bar) rather than shown as a tab.
  final bool standalone;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  List<ProtectionEvent>? _events;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final events = await widget.channel.recentEvents();
    if (mounted) setState(() => _events = events);
  }

  @override
  Widget build(BuildContext context) {
    final events = _events;
    final child = AppScope.of(context).mode == AppMode.child;
    final body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (!widget.standalone) ...[Text('Activity', style: Brand.title()), const SizedBox(height: 6)],
            Text(child ? 'Everything a parent will be able to see.' : 'Everything your partner will be able to see.', style: Brand.body.copyWith(color: Brand.ink2)),
            const SizedBox(height: 20),
            if (events == null)
              const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            else if (events.isEmpty)
              SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Column(
                  children: [
                    const IconTile(Icons.history_rounded, size: 44),
                    const SizedBox(height: 12),
                    Text('Nothing recorded yet', style: Brand.headline),
                    const SizedBox(height: 4),
                    Text(
                      'Protection changes, flagged sites and messages you send will appear here.',
                      textAlign: TextAlign.center,
                      style: Brand.sub,
                    ),
                  ],
                ),
              )
            else
              Section(
                label: 'Recent',
                footnote: child
                    ? 'Parents see blocked sites and requests, never the screen or messages.'
                    : 'Your partner never sees your screen or everyday browsing.',
                child: GroupedList(rows: [for (final e in events) _eventRow(context, e)]),
              ),
          ],
        ),
    );
    if (widget.standalone) return Scaffold(appBar: brandAppBar(context, title: child ? 'Activity' : 'What partners see'), body: body);
    return SafeArea(bottom: false, child: body);
  }
}

ListRow _eventRow(BuildContext context, ProtectionEvent event) {
  final bypass = event.fields['category'] == 'filter_bypass';
  final parentRule = event.fields['category'] == 'parent_rule';
  final (title, subtitle, tile) = switch (event.type) {
    'flagged_domain' => (
        '${event.fields['domain']}',
        bypass ? 'Filter-bypass tool' : (parentRule ? 'Blocked by a parent rule' : 'Blocked by the family filter'),
        bypass
            ? IconTile(Icons.flag_outlined, background: Brand.dangerSoft, color: Brand.danger)
            : const IconTile.gold(Icons.flag_outlined),
      ),
    'vpn_state_changed' when event.fields['state'] == 'on' => (
        'Protection turned on',
        null,
        const IconTile(Icons.verified_user_outlined),
      ),
    'vpn_state_changed' => (
        'Protection turned off',
        null,
        IconTile(Icons.gpp_maybe_outlined, background: Brand.dangerSoft, color: Brand.danger),
      ),
    'tamper_detected' => (
        'Uninstall protection turned off',
        'Steadfast could then be deleted',
        IconTile(Icons.gpp_maybe_outlined, background: Brand.dangerSoft, color: Brand.danger),
      ),
    'user_checkin' => (
        'Reached out',
        '“${event.fields['message']}”',
        const IconTile.gold(Icons.chat_bubble_outline_rounded),
      ),
    _ => (event.type, null, const IconTile.neutral(Icons.circle_outlined)),
  };
  return ListRow(
    leading: tile,
    title: title,
    subtitle: subtitle,
    trailing: Text(_when(event.at), style: Brand.sub),
    onTap: event.type == 'flagged_domain' && AppScope.of(context).mode == AppMode.adult
        ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BlockedScreen(event: event)))
        : null,
  );
}

/// Time for today, "9/20" for earlier days.
String _when(DateTime t) {
  final now = DateTime.now();
  if (t.year != now.year || t.month != now.month || t.day != now.day) return '${t.month}/${t.day}';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}
