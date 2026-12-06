import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../adult/partners_screen.dart' show LockedValue;

/// Websites and apps a parent blocks on the child's phone.
class ContentScreen extends StatefulWidget {
  const ContentScreen({super.key});

  @override
  State<ContentScreen> createState() => _ContentScreenState();
}

class _ContentScreenState extends State<ContentScreen> {
  int _tab = 0;

  static const _siteIcons = {
    SiteCategory.gambling: Icons.casino_outlined,
    SiteCategory.violence: Icons.warning_amber_rounded,
    SiteCategory.dating: Icons.favorite_border_rounded,
    SiteCategory.social: Icons.share_outlined,
    SiteCategory.strangerChat: Icons.forum_outlined,
    SiteCategory.video: Icons.smart_display_outlined,
  };

  static const _appColors = {
    AppCategory.social: Color(0xFF2E63A8),
    AppCategory.strangerMessaging: Color(0xFF7B4FC9),
    AppCategory.dating: Color(0xFFE5484D),
    AppCategory.games: Color(0xFF3FA15A),
    AppCategory.video: Color(0xFFF28C28),
    AppCategory.otherBrowsers: Color(0xFF525D6E),
  };

  Future<void> _pickRule(AppSettings settings, AppCategory c) async {
    final rule = await showModalBottomSheet<AppRule>(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.surface,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(c.label, style: Brand.headline),
            const SizedBox(height: 8),
            for (final r in AppRule.values)
              ListTile(
                title: Text(r.label),
                subtitle: Text(switch (r) {
                  AppRule.blocked => "Can't be opened",
                  AppRule.limited => 'Allowed within the daily limit',
                  AppRule.allowed => 'No limit',
                }),
                trailing: settings.rules!.apps[c] == r ? Icon(Icons.check_rounded, color: Brand.primary) : null,
                onTap: () => Navigator.pop(sheet, r),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (rule == null) return;
    settings.rules!.apps[c] = rule;
    await settings.save();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final rules = settings.rules!;
    final name = settings.child!.name;
    return Scaffold(
      appBar: brandAppBar(context, title: '$name · Content'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          SegmentedTabs(labels: const ['Websites', 'Apps'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 16),
          const InfoNote(
            'Adult content, malware, bypass tools and regular YouTube (if you block it) are blocked today. '
            'Other category and app rules are saved now and start working when app blocking ships.',
          ),
          const SizedBox(height: 16),
          if (_tab == 0) ...[
            const Section(
              label: 'Always blocked',
              child: GroupedList(
                rows: [
                  ListRow(leading: IconTile.neutral(Icons.visibility_off_outlined), title: 'Adult content', trailing: LockedValue()),
                  ListRow(leading: IconTile.neutral(Icons.bug_report_outlined), title: 'Malware, phishing & scams', trailing: LockedValue()),
                  ListRow(leading: IconTile.neutral(Icons.hub_outlined), title: 'Proxies & VPNs', trailing: LockedValue()),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Section(
              label: 'Categories',
              child: GroupedList(
                rows: [
                  for (final c in SiteCategory.values)
                    ListRow(
                      leading: IconTile(_siteIcons[c]!),
                      title: c.label,
                      subtitle: c == SiteCategory.video && !rules.sites[c]! ? 'Allowed · Restricted Mode' : null,
                      trailing: Switch(
                        value: rules.sites[c]!,
                        onChanged: (v) {
                          rules.sites[c] = v;
                          settings.save();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ] else ...[
            GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.download_rounded),
                  title: 'Ask before new apps',
                  subtitle: '$name sends you a request',
                  trailing: Switch(
                    value: rules.askBeforeNewApps,
                    onChanged: (v) {
                      rules.askBeforeNewApps = v;
                      settings.save();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Section(
              label: 'By category',
              footnote: 'Phone, messages with family and emergency calls are always allowed.',
              child: GroupedList(
                rows: [
                  for (final c in AppCategory.values)
                    ListRow(
                      leading: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _appColors[c], borderRadius: BorderRadius.circular(8)),
                        child: Text(c.label[0],
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                      title: c.label,
                      subtitle: c.detail,
                      trailing: _ruleTag(rules, c),
                      onTap: () => _pickRule(settings, c),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ruleTag(ChildRules rules, AppCategory c) {
    final rule = rules.apps[c]!;
    if (rule == AppRule.limited) {
      final key = c == AppCategory.games ? 'games' : (c == AppCategory.video ? 'video' : 'web');
      return Tag('${formatMinutes(rules.limits[key]!)}/day', tone: TagTone.gold);
    }
    return Tag(rule.label, tone: rule == AppRule.blocked ? TagTone.neutral : TagTone.blue);
  }
}
