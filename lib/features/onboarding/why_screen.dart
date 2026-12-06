import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import 'choose_mode_screen.dart';

/// First onboarding step: the reason for guardrails (Deuteronomy 22:8).
class WhyScreen extends StatelessWidget {
  const WhyScreen({super.key, this.revisit = false});

  /// Opened again from Settings: no setup button, just a way back.
  final bool revisit;

  @override
  Widget build(BuildContext context) {
    return ActionScaffold(
      appBar: revisit ? brandAppBar(context) : null,
      action: revisit
          ? const SizedBox.shrink()
          : FilledButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChooseModeScreen())),
              child: const Text('Set up Steadfast'),
            ),
      children: [
        const SizedBox(height: 12),
        const Align(alignment: Alignment.centerLeft, child: Tag('Why Steadfast', tone: TagTone.gold)),
        const SizedBox(height: 12),
        Text('Guardrails,\nnot a cage.', style: Brand.display(34)),
        const SizedBox(height: 20),
        const PullQuote(
          text: 'When you build a new house, put a railing around the roof, so that no one falls from it.',
          reference: 'Deuteronomy 22:8',
        ),
        const SizedBox(height: 20),
        Text(
          'God told his people to build railings where a fall was likely. Not because they were weak, '
          'but because a fall is costly and prevention is love.',
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: Brand.card(),
          child: const Column(
            children: [
              _Reason(Icons.favorite_border_rounded, 'Guard your heart', 'What you let in shapes who you become.', 'Proverbs 4:23'),
              Divider(indent: 60),
              _Reason(Icons.shield_outlined, "Decide while you're strong",
                  'Plan today for the weak moment later, and leave no easy way in.', 'Romans 13:14'),
              Divider(indent: 60),
              _Reason(Icons.people_outline_rounded, "Don't walk alone", 'If one falls, the other lifts him up.',
                  'Ecclesiastes 4:9–10'),
            ],
          ),
        ),
      ],
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason(this.icon, this.title, this.body, this.reference);

  final IconData icon;
  final String title;
  final String body;
  final String reference;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 17, color: Brand.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Brand.rowTitle.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(body, style: Brand.sub.copyWith(fontSize: 14, height: 1.45)),
                const SizedBox(height: 4),
                Text(reference, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.accentText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
