import 'package:flutter/material.dart';

import '../../theme/brand.dart';
import '../../content/creation.dart';
import '../../widgets/grouped_list.dart';
import '../../widgets/nature_photo.dart';

/// Carousel lines from plan/inspiration-content.md.
/// These are draft paraphrases. Swap in exact verse text once the translation (S-05) is chosen.
class Encouragement {
  const Encouragement(this.line, this.reference);

  final String line;
  final String reference;

  static const all = [
    Encouragement('The rainbow is his promise. His love is steadfast.', 'Genesis 9:13'),
    Encouragement('Be steadfast, immovable. Your labor is not in vain.', '1 Corinthians 15:58'),
    Encouragement("No temptation is bigger than God's faithfulness. There is always a way out.", '1 Corinthians 10:13'),
    Encouragement('Turn my eyes from worthless things.', 'Psalm 119:37'),
    Encouragement('When one falls, the other lifts him up.', 'Ecclesiastes 4:9–10'),
    Encouragement('Carry each other. Accountability is love, not surveillance.', 'Galatians 6:2'),
    Encouragement('Confession leads to healing.', 'James 5:16'),
    Encouragement("A relapse isn't the end of your story.", 'Romans 8:1'),
    Encouragement('His mercies are new every morning. Today is a fresh start.', 'Lamentations 3:22–23'),
  ];

  /// One per day, so it doesn't change every time the app opens.
  static Encouragement forToday([DateTime? now]) => pickForDay(all, now);

  static T pickForDay<T>(List<T> items, [DateTime? now]) {
    final d = now ?? DateTime.now();
    final dayOfYear = d.difference(DateTime(d.year)).inDays;
    return items[dayOfYear % items.length];
  }

  /// Collections from plan/inspiration-content.md, "Verse library by moment".
  static const collections = <String, List<Encouragement>>{
    'When tempted': [
      Encouragement("No temptation is bigger than God's faithfulness. There is always a way out.", '1 Corinthians 10:13'),
      Encouragement('Watch and pray. The spirit is willing, but the flesh is weak.', 'Matthew 26:41'),
      Encouragement('Resist the devil, and he will flee from you.', 'James 4:7'),
      Encouragement('Jesus was tempted too. Come to him with confidence.', 'Hebrews 4:15–16'),
      Encouragement('Flee, and run alongside people who call on the Lord.', '2 Timothy 2:22'),
    ],
    'After a fall': [
      Encouragement('There is no condemnation for those in Christ Jesus.', 'Romans 8:1'),
      Encouragement('Confess it. He is faithful to forgive and to make you clean.', '1 John 1:9'),
      Encouragement('When I fall, I will rise.', 'Micah 7:8'),
      Encouragement('The righteous fall seven times and rise again.', 'Proverbs 24:16'),
      Encouragement('His mercies are new every morning.', 'Lamentations 3:22–23'),
    ],
    'Why guardrails': [
      Encouragement('Put a railing around your roof, so that no one falls from it.', 'Deuteronomy 22:8'),
      Encouragement('Guard your heart. Everything you do flows from it.', 'Proverbs 4:23'),
      Encouragement('Make no provision for the flesh.', 'Romans 13:14'),
      Encouragement('The prudent see danger and take refuge.', 'Proverbs 22:3'),
      Encouragement('The boundary lines have fallen for me in pleasant places.', 'Psalm 16:6'),
    ],
    'Creation': [
      Encouragement('I praise you, for I am fearfully and wonderfully made.', 'Psalm 139:14'),
      Encouragement('The heavens declare the glory of God; the skies proclaim the work of his hands.', 'Psalm 19:1'),
      Encouragement('How many are your works, Lord! In wisdom you made them all.', 'Psalm 104:24'),
      Encouragement('His eternal power and divine nature are clearly seen in what has been made.', 'Romans 1:20'),
      Encouragement('Ask the animals, and they will teach you. The hand of the Lord has done this.', 'Job 12:7–9'),
    ],
    'For parents': [
      Encouragement('Talk about his ways at home, on the road, at bedtime and in the morning.', 'Deuteronomy 6:6–7'),
      Encouragement('Train up a child in the way he should go.', 'Proverbs 22:6'),
      Encouragement('Children are a gift from the Lord.', 'Psalm 127:3'),
      Encouragement('Let the little children come to me.', 'Matthew 19:14'),
    ],
  };

  /// Gentle verses for a child's own screen. Never "obey your parents" (see inspiration-content.md).
  static const forKids = [
    Encouragement('Be kind to one another, tenderhearted, forgiving one another.', 'Ephesians 4:32'),
    Encouragement('Love is patient, love is kind.', '1 Corinthians 13:4'),
    Encouragement('Your word is a lamp for my feet.', 'Psalm 119:105'),
    Encouragement('Trust in the Lord with all your heart.', 'Proverbs 3:5'),
    Encouragement("Don't let anyone look down on you because you're young. Set an example.", '1 Timothy 4:12'),
  ];

  /// Public-domain quotes. Check wording against a source edition before release.
  static const quotes = [
    Encouragement('Be killing sin, or it will be killing you.', 'John Owen, 1656'),
    Encouragement('Our heart is restless until it rests in you.', 'Augustine, Confessions'),
    Encouragement('By perseverance the snail reached the ark.', 'Charles Spurgeon, 1869'),
  ];
}

class EncouragementCard extends StatelessWidget {
  const EncouragementCard({super.key, required this.verse, this.title = "Today's verse"});

  final Encouragement verse;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Brand.sub.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(verse.line, style: Brand.verse()),
          const SizedBox(height: 8),
          Text(verse.reference, style: Brand.reference),
        ],
      ),
    );
  }
}

/// A closing verse at the foot of a screen: quiet, centered, no card.
class VerseFooter extends StatelessWidget {
  const VerseFooter({super.key, required this.verse});

  final Encouragement verse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: Brand.line))),
      child: Column(
        children: [
          Text(
            verse.line,
            textAlign: TextAlign.center,
            style: Brand.scripture(size: 17, italic: true, color: Brand.ink2),
          ),
          const SizedBox(height: 8),
          Text(verse.reference, style: Brand.reference),
        ],
      ),
    );
  }
}

/// A verse over today's creation photo, with where the photo was taken.
class PhotoVerseCard extends StatelessWidget {
  const PhotoVerseCard({super.key, required this.verse, this.title = "Today's verse", this.photo, this.minHeight = 168});

  final Encouragement verse;
  final String title;
  final CreationPhoto? photo;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final p = photo ?? CreationPhoto.forToday();
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: NaturePhoto(
        photo: p,
        showPlace: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 48, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.7, color: Brand.heroInk2),
              ),
              const SizedBox(height: 8),
              Text(verse.line, style: Brand.scripture(size: 19, color: Colors.white)),
              const SizedBox(height: 8),
              Text(verse.reference.toUpperCase(), style: Brand.reference.copyWith(color: Brand.heroInk2)),
            ],
          ),
        ),
      ),
    );
  }
}
