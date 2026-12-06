import 'package:flutter/material.dart';

import '../app/app_settings.dart';
import '../theme/brand.dart';
import 'controls.dart';

/// System / Light / Dark, as a segmented control in a card.
class AppearancePicker extends StatelessWidget {
  const AppearancePicker({super.key});

  static const _modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Brand.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTileLite(Icons.contrast_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text('Appearance', style: Brand.rowTitle)),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedTabs(
            labels: const ['System', 'Light', 'Dark'],
            index: _modes.indexOf(settings.themeMode),
            onChanged: (i) => settings.setThemeMode(_modes[i]),
          ),
        ],
      ),
    );
  }
}

/// Icon tile without importing grouped_list (avoids a cycle through controls).
class IconTileLite extends StatelessWidget {
  const IconTileLite(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, size: 17, color: Brand.primaryText),
      );
}
