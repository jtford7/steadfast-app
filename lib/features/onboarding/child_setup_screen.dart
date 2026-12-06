import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../child/pin_screen.dart';
import 'invite_partner_screen.dart';

/// Child mode setup, done by the parent on the child's phone: who it's for and an age preset.
class ChildSetupScreen extends StatefulWidget {
  const ChildSetupScreen({super.key});

  @override
  State<ChildSetupScreen> createState() => _ChildSetupScreenState();
}

class _ChildSetupScreenState extends State<ChildSetupScreen> {
  final _child = TextEditingController();
  final _parent = TextEditingController();
  final _phone = TextEditingController();
  AgeBand _band = AgeBand.preteen;

  @override
  void initState() {
    super.initState();
    _child.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _child.dispose();
    _parent.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_child.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Add your child's name.")));
      return;
    }
    final settings = AppScope.of(context);
    final profile =
        ChildProfile(name: _child.text.trim(), band: _band, parentName: _parent.text.trim(), parentPhone: _phone.text.trim());
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pinContext) => PinScreen.create(
          title: 'Create a parent PIN',
          subtitle: '${profile.name} will need it to change these rules. Keep it to yourself.',
          onCreated: (pin) async {
            await settings.setUpChild(profile, pin: pin);
            await const ProtectionChannel().startProtection(); // on by default; Android asks once
            await const ProtectionChannel().enableUninstallGuard(); // so it can't be quietly deleted
            if (pinContext.mounted) goHome(pinContext, AppMode.child);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _child.text.trim().isEmpty ? 'your child' : _child.text.trim();
    final preset = ChildRules.forBand(_band);
    return ActionScaffold(
      appBar: brandAppBar(context, title: 'Step 2 of 2'),
      action: FilledButton(onPressed: _finish, child: const Text('Protect this phone')),
      children: [
        const StepProgress(step: 2, of: 2),
        const SizedBox(height: 22),
        Text("Set up $name's phone", style: Brand.title()),
        const SizedBox(height: 8),
        Text(
          "We'll start with protections that fit their age. You can change any of them later.",
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 22),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              LabeledField(label: 'Child', controller: _child, hint: 'Ella'),
              const Divider(),
              LabeledField(label: 'You', controller: _parent, hint: 'Mom'),
              const Divider(),
              LabeledField(label: 'Your phone', controller: _phone, hint: 'For "Call Mom"', keyboard: TextInputType.phone),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Section(
          label: 'Age',
          child: Container(
            decoration: Brand.card(),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final band in AgeBand.values) ...[
                    if (band != AgeBand.young) const Divider(indent: 50),
                    InkWell(
                      onTap: () => setState(() => _band = band),
                      child: Container(
                        color: band == _band ? const Color(0xFFF7FAFE) : null,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RadioMark(selected: band == _band),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(TextSpan(children: [
                                    TextSpan(text: band.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    TextSpan(text: ' · ${band.style}', style: TextStyle(color: Brand.ink2)),
                                  ]), style: Brand.rowTitle),
                                  const SizedBox(height: 2),
                                  Text(band.summary, style: Brand.sub),
                                ],
                              ),
                            ),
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
        const SizedBox(height: 22),
        Section(
          label: 'Blocked from day one',
          footnote: 'Locked categories stay blocked in every mode.',
          child: SurfaceCard(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in ['Adult content', 'Malware & scams', 'Proxies & VPNs'])
                  Tag(t, tone: TagTone.neutral, icon: Icons.lock_outline_rounded),
                for (final c in SiteCategory.values)
                  if (preset.sites[c]!) Tag(c.label),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
