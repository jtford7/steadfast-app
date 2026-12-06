import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../content/creation.dart';
import '../../widgets/grouped_list.dart';
import '../../widgets/nature_photo.dart';
import '../reach_out/reach_out_screen.dart';
import 'verses_screen.dart';

/// Shown for a flagged-site event: grace, a verse, and a way to reach out.
/// DNS blocking can't draw a page inside the browser, so this opens from the app (later a notification).
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key, required this.event, this.channel = const ProtectionChannel()});

  final ProtectionEvent event;
  final ProtectionChannel channel;

  @override
  Widget build(BuildContext context) {
    final category = switch (event.fields['category']) {
      'filter_bypass' => 'filter-bypass tool',
      'parent_rule' => 'site blocked by a family rule',
      _ => 'adult or unsafe site',
    };
    final article = category.startsWith(RegExp('[aeiou]')) ? 'An' : 'A';
    final partner = AppScope.of(context).primaryPartner;
    final who = partner?.name.split(' ').first;
    final t = event.at;
    final time =
        '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
    final photo = CreationPhoto.at(t.day + t.hour);
    // White status bar text over the photo, in light and dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: NaturePhoto(photo: photo, radius: 0, scrimFrom: 0.35)),
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Close',
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0x29FFFFFF),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                        const Spacer(),
                        PlaceLabel(photo.place),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '“God is faithful. He will provide the way of escape, that you may be able to endure it.”',
                          style: Brand.scripture(size: 22, color: Colors.white, italic: true),
                        ),
                        const SizedBox(height: 8),
                        Text('1 CORINTHIANS 10:13', style: Brand.reference.copyWith(color: Brand.heroInk2)),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 20 + MediaQuery.paddingOf(context).bottom),
                    decoration: BoxDecoration(
                      color: Brand.bg,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const IconTile.ok(Icons.verified_user_outlined, size: 40),
                            const SizedBox(width: 12),
                            Expanded(child: Text('We blocked that for you', style: Brand.display(22))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: '$article '),
                              TextSpan(
                                text: category,
                                style: TextStyle(fontWeight: FontWeight.w600, color: Brand.ink),
                              ),
                              TextSpan(text: ' was stopped at $time. Nothing loaded. You\'re still loved.'),
                            ],
                          ),
                          style: Brand.body.copyWith(color: Brand.ink2),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(
                            context,
                          ).pushReplacement(MaterialPageRoute<void>(builder: (_) => ReachOutScreen(channel: channel))),
                          style: FilledButton.styleFrom(
                            backgroundColor: Brand.accentSoft,
                            foregroundColor: Brand.accentText,
                          ),
                          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                          label: Text(who == null ? "I'm struggling. Reach out" : "I'm struggling. Reach out to $who"),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const VersesScreen(standalone: true, initialCollection: 'When tempted'),
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Brand.primarySoft,
                            foregroundColor: Brand.primaryText,
                          ),
                          icon: const Icon(Icons.menu_book_outlined, size: 18),
                          label: const Text("Verses for when you're tempted"),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '${who ?? 'Your partner'} sees that a site was blocked, never which page you were on.',
                          textAlign: TextAlign.center,
                          style: Brand.sub.copyWith(fontSize: 12.5, color: Brand.ink3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
