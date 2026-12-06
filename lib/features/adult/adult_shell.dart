import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../home/home_screen.dart';
import 'partners_screen.dart';
import 'settings_screen.dart';
import 'verses_screen.dart';

/// Adult mode tabs: Home, Partners, Verses, Settings.
class AdultShell extends StatefulWidget {
  const AdultShell({super.key});

  @override
  State<AdultShell> createState() => _AdultShellState();
}

class _AdultShellState extends State<AdultShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Rebuilt on every switch so each tab re-reads the latest status and events.
      body: switch (_tab) {
        0 => const HomeScreen(),
        1 => const PartnersScreen(),
        2 => const VersesScreen(),
        _ => const SettingsScreen(),
      },
      bottomNavigationBar: BrandTabBar(
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
        items: const [
          (Icons.shield_outlined, Icons.shield_rounded, 'Home'),
          (Icons.people_outline_rounded, Icons.people_rounded, 'Partners'),
          (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Verses'),
          (Icons.tune_rounded, Icons.tune_rounded, 'Settings'),
        ],
      ),
    );
  }
}

/// Bottom tabs with a hairline on top, shared by adult and parent modes.
class BrandTabBar extends StatelessWidget {
  const BrandTabBar({super.key, required this.index, required this.onChanged, required this.items, this.badges});

  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, IconData, String)> items;

  /// A count per tab, shown on the icon when above zero (e.g. unread alerts).
  final List<int>? badges;

  @override
  Widget build(BuildContext context) {
    Widget badged(int i, IconData icon) {
      final n = badges != null && i < badges!.length ? badges![i] : 0;
      if (n <= 0) return Icon(icon);
      // Primary, not red: red means "protection off", and not every alert is that.
      return Badge(
        label: Text(n > 9 ? '9+' : '$n'),
        backgroundColor: Brand.primary,
        textColor: Brand.onPrimary,
        child: Icon(icon),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Brand.line)),
      ),
      child: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onChanged,
        destinations: [
          for (final (i, (icon, selected, label)) in items.indexed)
            NavigationDestination(icon: badged(i, icon), selectedIcon: badged(i, selected), label: label),
        ],
      ),
    );
  }
}
