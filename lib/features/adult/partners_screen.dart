import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';
import '../lock/lock_prompt.dart';
import '../onboarding/invite_partner_screen.dart';

/// Partners who walk with you. The first is primary; the rest are backups.
class PartnersScreen extends StatelessWidget {
  const PartnersScreen({super.key});

  void _invite(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InvitePartnerScreen()));

  Future<void> _manage(BuildContext context, Partner p, bool primary) async {
    final settings = AppScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.surface,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.name, style: Brand.headline),
            const SizedBox(height: 8),
            if (!primary)
              ListTile(
                leading: Icon(Icons.star_outline_rounded, color: Brand.primary),
                title: const Text('Make primary'),
                onTap: () {
                  settings.makePrimary(p);
                  Navigator.pop(sheet);
                },
              ),
            ListTile(
              leading: Icon(Icons.person_remove_outlined, color: Brand.ink2),
              title: const Text('Remove partner'),
              subtitle: const Text('Needs the lock password'),
              onTap: () async {
                Navigator.pop(sheet);
                final holder = settings.primaryPartner?.name.split(' ').first;
                if (await confirmWithLock(context, action: 'remove ${p.name.split(' ').first}', partnerName: holder)) {
                  await settings.removePartner(p);
                }
              },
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
    final partners = settings.partners;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text('Partners', style: Brand.title()),
          const SizedBox(height: 6),
          Text(
            "People who walk with you. If one can't answer, the next one hears.",
            style: Brand.body.copyWith(color: Brand.ink2),
          ),
          const SizedBox(height: 20),
          GroupedList(
            leadingSize: 40,
            rows: [
              for (var i = 0; i < partners.length; i++)
                ListRow(
                  leading: _Avatar(partners[i].initials, backup: i > 0),
                  title: partners[i].name,
                  subtitle: partners[i].inviteCode != null
                      ? 'Invite code ${partners[i].inviteCode}'
                      : i == 0
                      ? 'Alerted right away'
                      : 'If ${partners.first.name.split(' ').first} doesn\'t respond in 2 hours',
                  trailing: Tag(i == 0 ? 'Primary' : 'Backup', tone: i == 0 ? TagTone.blue : TagTone.neutral),
                  onTap: () => _manage(context, partners[i], i == 0),
                ),
              ListRow(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Brand.primarySoft, width: 1.5),
                  ),
                  child: Icon(Icons.add_rounded, color: Brand.primary, size: 20),
                ),
                title: partners.isEmpty ? 'Invite a partner' : 'Invite another partner',
                trailing: const SizedBox.shrink(),
                onTap: () => _invite(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Section(
            label: 'What they receive',
            footnote: 'Partners never see your screen, your messages or your everyday browsing.',
            child: GroupedList(
              rows: [
                const ListRow(
                  title: 'Protection alerts',
                  subtitle: 'Turned off, removed or gone quiet',
                  trailing: _Locked(),
                ),
                ListRow(
                  title: 'Flagged sites',
                  subtitle: 'Category and time only',
                  trailing: Switch(
                    value: settings.shareFlaggedSites,
                    onChanged: (v) {
                      settings.shareFlaggedSites = v;
                      settings.save();
                    },
                  ),
                ),
                ListRow(
                  title: 'Weekly summary',
                  subtitle: 'Sundays at 6 PM',
                  trailing: Switch(
                    value: settings.shareWeeklySummary,
                    onChanged: (v) {
                      settings.shareWeeklySummary = v;
                      settings.save();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const VerseFooter(
            verse: Encouragement('As iron sharpens iron, so one person sharpens another.', 'Proverbs 27:17'),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.initials, {this.backup = false});

  final String initials;
  final bool backup;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: backup ? Brand.accentSoft : Brand.primarySoft,
      child: Text(
        initials,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: backup ? Brand.accentText : Brand.primary),
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.lock_outline_rounded, size: 14, color: Brand.ink2),
        const SizedBox(width: 4),
        Text(
          'Always',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Brand.ink2),
        ),
      ],
    );
  }
}

/// Exposed for other settings lists.
class LockedValue extends StatelessWidget {
  const LockedValue({super.key});

  @override
  Widget build(BuildContext context) => const _Locked();
}
