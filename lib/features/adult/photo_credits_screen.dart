import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../content/creation.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// Who took each creation photo, and its license (CC BY requires this credit).
class PhotoCreditsScreen extends StatelessWidget {
  const PhotoCreditsScreen({super.key});

  Future<List<Map<String, dynamic>>> _load() async {
    final raw = await rootBundle.loadString('assets/nature/credits.json');
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: brandAppBar(context, title: 'Photo credits'),
      body: FutureBuilder(
        future: _load(),
        builder: (context, snap) {
          final credits = snap.data;
          if (credits == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                'National parks and natural wonders, a reminder that the God who made these made you too.',
                style: Brand.body.copyWith(color: Brand.ink2),
              ),
              const SizedBox(height: 20),
              Section(
                label: 'Photos',
                footnote: 'All photos are from Wikimedia Commons.',
                child: GroupedList(
                  leadingSize: 44,
                  rows: [
                    for (final c in credits)
                      ListRow(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            CreationPhoto.all.firstWhere((p) => p.key == c['key'], orElse: () => CreationPhoto.all.first).asset,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            cacheWidth: 132,
                          ),
                        ),
                        title: c['place'] as String,
                        subtitle: '${c['photographer']} · ${c['license']}',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const VerseFooter(
                verse: Encouragement('I praise you, for I am fearfully and wonderfully made.', 'Psalm 139:14'),
              ),
            ],
          );
        },
      ),
    );
  }
}
