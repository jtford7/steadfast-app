import 'package:flutter/widgets.dart';

/// National parks and natural wonders shown behind verses: a reminder that the God who made
/// these made us too (Psalm 139:14). Files in assets/nature/, credits in assets/nature/credits.json.
class CreationPhoto {
  const CreationPhoto(this.key, this.place, {this.focus = Alignment.center});

  final String key;
  final String place;

  /// Where to keep the subject when the photo is cropped to a tall screen.
  final Alignment focus;

  String get asset => 'assets/nature/$key.jpg';

  static const all = [
    CreationPhoto('teton-oxbow', 'Grand Teton National Park, Wyoming', focus: Alignment(0.2, 0)),
    CreationPhoto('moraine-lake', 'Moraine Lake, Banff National Park'),
    CreationPhoto('matterhorn', 'The Matterhorn, Swiss Alps', focus: Alignment(0.1, 0)),
    CreationPhoto('grand-canyon-blue', 'Grand Canyon National Park, Arizona', focus: Alignment(-0.3, 0)),
    CreationPhoto('mount-fuji', 'Mount Fuji, Japan'),
    CreationPhoto('bryce-hoodoos', 'Bryce Canyon National Park, Utah', focus: Alignment(-0.2, 0)),
    CreationPhoto('aurora', 'Northern lights'),
    CreationPhoto('zion-kolob', 'Zion National Park, Utah', focus: Alignment(0.4, 0)),
    CreationPhoto('grand-prismatic', 'Yellowstone National Park, Wyoming'),
  ];

  /// One per day, so the home screen stays the same through the day.
  static CreationPhoto forToday([DateTime? now]) {
    final d = now ?? DateTime.now();
    return all[d.difference(DateTime(d.year)).inDays % all.length];
  }

  /// Cycles through the set, e.g. a new photo each launch.
  static CreationPhoto at(int index) => all[index % all.length];
}
