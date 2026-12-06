import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_settings.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// Guides a parent through YouTube Kids "Approved Content Only" and blocks the routes around it.
/// Steadfast can't see inside YouTube Kids, so the steps are a checklist the parent ticks off.
class YouTubeKidsScreen extends StatelessWidget {
  const YouTubeKidsScreen({super.key});

  static const steps = [
    ('install', 'Install YouTube Kids', 'Free from the App Store or Google Play.'),
    ('profile', "Sign in and add {name}'s profile", 'Use your own Google account. You are the parent on it.'),
    (
      'approved',
      'Choose "Approved Content Only"',
      'Then hand-pick the channels, videos and collections {name} can watch. Nothing else plays, and search is off.',
    ),
    ('passcode', 'Set your own passcode', "In YouTube Kids' parent settings, so {name} can't change them."),
    ('review', 'Look through "Watch it Again" each week', 'Block any video or channel from its menu.'),
  ];

  static Uri get storeLink => defaultTargetPlatform == TargetPlatform.iOS
      ? Uri.parse('https://apps.apple.com/app/id936971630')
      : Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.apps.youtube.kids');

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final rules = settings.rules!;
    final name = settings.child!.name;
    final done = rules.youtubeKidsSteps;

    void toggle(String id) {
      done.contains(id) ? done.remove(id) : done.add(id);
      settings.save();
    }

    return Scaffold(
      appBar: brandAppBar(context, title: 'YouTube Kids'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Only videos you chose', style: Brand.title()),
          const SizedBox(height: 8),
          Text(
            "Steadfast can't see inside videos, so the safest setup is to pick what $name can watch "
            'ahead of time, then close the other ways in.',
            style: Brand.body.copyWith(color: Brand.ink2),
          ),
          const SizedBox(height: 20),
          Section(
            label: 'Set up YouTube Kids · ${done.length} of ${steps.length} done',
            footnote: 'Tick each step once you\'ve done it in YouTube Kids. Steadfast can\'t check these for you.',
            child: Container(
              decoration: Brand.card(),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final (i, (id, title, body)) in steps.indexed) ...[
                      if (i > 0) const Divider(indent: 56),
                      InkWell(
                        onTap: () => toggle(id),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Check(done: done.contains(id), number: i + 1),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title.replaceAll('{name}', name),
                                      style: Brand.rowTitle.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: done.contains(id) ? Brand.ink2 : Brand.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(body.replaceAll('{name}', name), style: Brand.sub.copyWith(fontSize: 14, height: 1.45)),
                                    if (id == 'install') ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 36,
                                        child: FilledButton.icon(
                                          onPressed: () => launchUrl(storeLink, mode: LaunchMode.externalApplication),
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 36),
                                            padding: const EdgeInsets.symmetric(horizontal: 14),
                                            backgroundColor: Brand.primarySoft,
                                            foregroundColor: Brand.primary,
                                            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                          ),
                                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                          label: const Text('Open the store'),
                                        ),
                                      ),
                                    ],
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
          const SizedBox(height: 20),
          Section(
            label: 'Close the other ways in',
            footnote: 'Blocking works in every browser on this phone today. The regular YouTube app shares '
                "Google's servers with YouTube Kids, so it can't be blocked this way. It's blocked by app "
                'rules once they ship.',
            child: GroupedList(
              rows: [
                ListRow(
                  leading: const IconTile(Icons.smart_display_outlined),
                  title: 'Block regular YouTube',
                  subtitle: 'youtube.com in every browser',
                  trailing: Switch(
                    value: rules.blockRegularYouTube,
                    onChanged: (v) {
                      rules.blockRegularYouTube = v;
                      settings.save();
                    },
                  ),
                ),
                ListRow(
                  leading: const IconTile.neutral(Icons.apps_rounded),
                  title: 'YouTube app',
                  subtitle: 'Follows your Video rule under Apps',
                  trailing: Tag(rules.apps[AppCategory.video]!.label, tone: TagTone.neutral),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const InfoNote(
            'For a Sunday reminder to look through what they watched, install Steadfast on your own phone '
            'and choose "I\'m a parent".',
            icon: Icons.notifications_none_rounded,
          ),
          const SizedBox(height: 28),
          const VerseFooter(verse: Encouragement('Train up a child in the way he should go.', 'Proverbs 22:6')),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.done, required this.number});

  final bool done;
  final int number;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? Brand.primary : Brand.surface,
        border: Border.all(color: done ? Brand.primary : const Color(0xFFC9CCD3), width: 2),
      ),
      child: done
          ? Icon(Icons.check_rounded, size: 16, color: Brand.surface)
          : Text('$number', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.ink2)),
    );
  }
}
