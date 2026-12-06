import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../home/encouragement.dart';

/// Verse of the day, collections for hard moments, and a quote.
class VersesScreen extends StatefulWidget {
  const VersesScreen({super.key, this.standalone = false, this.initialCollection});

  /// Pushed from another screen (with a back button) rather than shown as a tab.
  final bool standalone;
  final String? initialCollection;

  @override
  State<VersesScreen> createState() => _VersesScreenState();
}

class _VersesScreenState extends State<VersesScreen> {
  late String _collection = widget.initialCollection ?? Encouragement.collections.keys.first;

  @override
  Widget build(BuildContext context) {
    final today = Encouragement.forToday();
    final quote = Encouragement.pickForDay(Encouragement.quotes);
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        if (!widget.standalone) ...[Text('Encouragement', style: Brand.title()), const SizedBox(height: 16)],
        PhotoVerseCard(verse: today, title: 'Verse of the day', minHeight: 230),
        const SizedBox(height: 16),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final name in Encouragement.collections.keys) ...[
                QuickChip(label: name, selected: name == _collection, onTap: () => setState(() => _collection = name)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: Brand.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, v) in Encouragement.collections[_collection]!.indexed) ...[
                if (i > 0) const Divider(indent: 16),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.line, style: Brand.verse(size: 16)),
                      const SizedBox(height: 4),
                      Text(v.reference, style: Brand.reference.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Brand.accentSoft,
            borderRadius: BorderRadius.circular(Brand.radiusCard),
            border: Border.all(color: Brand.accentText.withValues(alpha: 0.12)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('“', style: Brand.display(40, color: Brand.accentText).copyWith(height: 0.9)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quote.line, style: Brand.verse(size: 16)),
                    const SizedBox(height: 4),
                    Text(quote.reference, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.accentText)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (!widget.standalone) return SafeArea(bottom: false, child: list);
    return Scaffold(appBar: brandAppBar(context, title: 'Encouragement'), body: list);
  }
}
