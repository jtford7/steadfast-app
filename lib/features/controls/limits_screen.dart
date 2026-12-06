import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';

/// Schedules and daily limits for the child's phone.
class LimitsScreen extends StatefulWidget {
  const LimitsScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends State<LimitsScreen> {
  Map<String, int>? _usage;

  static final _limitRows = [
    ('games', Icons.sports_esports_outlined, 'Games', const Color(0xFF3FA15A)),
    ('video', Icons.smart_display_outlined, 'Video', Brand.accent),
    ('web', Icons.language_rounded, 'Web browsing', Brand.primary),
  ];

  @override
  void initState() {
    super.initState();
    widget.channel.usageToday().then((u) {
      if (mounted) setState(() => _usage = u);
    });
  }

  Future<int?> _pickMinutes(String title, int current, List<int> options) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.surface,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Brand.headline),
            const SizedBox(height: 8),
            for (final m in options)
              ListTile(
                title: Text(formatMinutes(m)),
                trailing: m == current ? Icon(Icons.check_rounded, color: Brand.primary) : null,
                onTap: () => Navigator.pop(sheet, m),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final rules = settings.rules!;
    final name = settings.child!.name;

    ListRow schedule(IconData icon, String title, String when, bool value, void Function(bool) set) => ListRow(
          leading: IconTile(icon),
          title: title,
          subtitle: when,
          trailing: Switch(
            value: value,
            onChanged: (v) {
              set(v);
              settings.save();
            },
          ),
        );

    return Scaffold(
      appBar: brandAppBar(context, title: '$name · Time'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const InfoNote('Limits are saved now and start working when app blocking ships.'),
          const SizedBox(height: 16),
          Section(
            label: 'Schedules',
            footnote: 'During a schedule, only calls, family messages and apps you allow will open.',
            child: GroupedList(
              rows: [
                schedule(Icons.bedtime_outlined, 'Bedtime', 'Every day · 8:30 PM – 7:00 AM', rules.bedtime, (v) => rules.bedtime = v),
                schedule(Icons.school_outlined, 'School time', 'Mon–Fri · 8:00 AM – 3:00 PM', rules.schoolTime,
                    (v) => rules.schoolTime = v),
                schedule(Icons.wb_sunny_outlined, 'Sunday rest', 'Sundays · until 12:00 PM', rules.sundayRest,
                    (v) => rules.sundayRest = v),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Section(
            label: 'Daily limits',
            child: Container(
              decoration: Brand.card(),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final (i, (key, icon, label, color)) in _limitRows.indexed) ...[
                      if (i > 0) const Divider(indent: 60),
                      InkWell(
                        onTap: () async {
                          final m = await _pickMinutes(label, rules.limits[key]!, [15, 30, 60, 90, 120, 180]);
                          if (m == null) return;
                          rules.limits[key] = m;
                          await settings.save();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  IconTile(icon),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(label, style: Brand.rowTitle)),
                                  Text(formatMinutes(rules.limits[key]!), style: TextStyle(fontSize: 15, color: Brand.ink2)),
                                  const Chevron(),
                                ],
                              ),
                              if (_usage != null) ...[
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.only(left: 44),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Meter(fraction: (_usage![key] ?? 0) / rules.limits[key]!, color: color),
                                      const SizedBox(height: 4),
                                      Text('${_usage![key] ?? 0} of ${rules.limits[key]} min used today',
                                          style: Brand.sub.copyWith(fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GroupedList(
            rows: [
              ListRow(
                title: 'Total screen time',
                subtitle: 'All apps together',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatMinutes(rules.totalMinutes), style: TextStyle(fontSize: 15, color: Brand.ink2)),
                    const Chevron(),
                  ],
                ),
                onTap: () async {
                  final m = await _pickMinutes('Total screen time', rules.totalMinutes, [60, 90, 120, 180, 240, 300]);
                  if (m == null) return;
                  rules.totalMinutes = m;
                  await settings.save();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
