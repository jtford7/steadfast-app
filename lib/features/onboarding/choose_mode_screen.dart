import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import 'child_setup_screen.dart';
import '../partner/partner_join_screen.dart';
import 'invite_partner_screen.dart';

class ChooseModeScreen extends StatefulWidget {
  const ChooseModeScreen({super.key});

  @override
  State<ChooseModeScreen> createState() => _ChooseModeScreenState();
}

class _ChooseModeScreenState extends State<ChooseModeScreen> {
  AppMode _mode = AppMode.adult;

  void _continue() {
    final next = switch (_mode) {
      AppMode.adult => const InvitePartnerScreen(onboarding: true),
      AppMode.child => const ChildSetupScreen(),
      AppMode.parent => null,
      AppMode.partner => const PartnerJoinScreen(),
    };
    if (next == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => next));
  }

  Future<void> _setUpAsParent() async {
    await AppScope.of(context).setMode(AppMode.parent);
    if (mounted) goHome(context, AppMode.parent);
  }

  @override
  Widget build(BuildContext context) {
    return ActionScaffold(
      appBar: brandAppBar(context, title: 'Step 1 of 2'),
      action: FilledButton(onPressed: _continue, child: const Text('Continue')),
      children: [
        const StepProgress(step: 1, of: 2),
        const SizedBox(height: 22),
        Text('Who will use this phone?', style: Brand.title()),
        const SizedBox(height: 8),
        Text(
          'Steadfast sets itself up differently for adults and for children. You can change this later.',
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 22),
        OptionCard(
          selected: _mode == AppMode.adult,
          onTap: () => setState(() => _mode = AppMode.adult),
          leading: _Tile(Icons.favorite_border_rounded, Brand.primarySoft, Brand.primary),
          title: 'Me',
          tag: const Tag('Accountability'),
          body: 'Filter adult content and walk with a trusted partner who hears from us if protection changes.',
        ),
        const SizedBox(height: 12),
        OptionCard(
          selected: _mode == AppMode.child,
          onTap: () => setState(() => _mode = AppMode.child),
          leading: _Tile(Icons.child_care_rounded, Brand.accentSoft, Brand.accentText),
          title: 'My child',
          tag: const Tag('Parental controls', tone: TagTone.gold),
          body: 'Age-based filters, app rules, screen time limits and bedtime, set up on this phone.',
        ),
        const SizedBox(height: 12),
        OptionCard(
          selected: _mode == AppMode.partner,
          onTap: () => setState(() => _mode = AppMode.partner),
          leading: const _Tile(Icons.people_outline_rounded, null, null),
          title: 'I\'m someone\'s partner',
          body: 'Someone invited you to walk with them. Get their alerts and hold the lock password.',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(Brand.radiusCard)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, size: 18, color: Brand.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Adult and child modes include safety protection. ',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: 'Adult content, malware and filter-bypass tools are always blocked.'),
                    ],
                  ),
                  style: TextStyle(fontSize: 14, height: 1.45, color: Color(0xFF173A66)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _setUpAsParent,
          child: const Text("I'm a parent watching over my kids' phones", style: TextStyle(fontSize: 14)),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.background, this.color);

  final IconData icon;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: background ?? Brand.okSoft, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: color ?? Brand.ok, size: 22),
    );
  }
}
