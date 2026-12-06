import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// What to do when the Sunday reminder fires. The history lives in YouTube Kids, not Steadfast.
class ReviewGuideScreen extends StatelessWidget {
  const ReviewGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: brandAppBar(context, title: 'Weekly review'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Five minutes on Sunday', style: Brand.title()),
          const SizedBox(height: 8),
          Text(
            "What your kids watched stays in YouTube Kids. Steadfast never sees it, so you look at it there.",
            style: Brand.body.copyWith(color: Brand.ink2),
          ),
          const SizedBox(height: 20),
          const Section(
            label: 'On their phone',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: IconTile(Icons.looks_one_outlined),
                  title: 'Open YouTube Kids',
                  subtitle: "Pick your child's profile",
                ),
                ListRow(
                  leading: IconTile(Icons.looks_two_outlined),
                  title: 'Go to "Watch it Again"',
                  subtitle: 'Everything they watched recently',
                ),
                ListRow(
                  leading: IconTile(Icons.looks_3_outlined),
                  title: "Block anything you don't want",
                  subtitle: 'Use the menu on the video or channel',
                ),
                ListRow(
                  leading: IconTile.gold(Icons.chat_bubble_outline_rounded),
                  title: 'Talk about it',
                  subtitle: 'Ask what they liked, and why something is off-limits',
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const VerseFooter(
            verse: Encouragement('Talk of them when you sit in your house and when you walk by the way.', 'Deuteronomy 6:7'),
          ),
        ],
      ),
    );
  }
}
