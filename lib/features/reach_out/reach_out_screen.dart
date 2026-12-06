import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// "I'm struggling": pick a quick message, optionally add a note, send to the partner.
class ReachOutScreen extends StatefulWidget {
  const ReachOutScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<ReachOutScreen> createState() => _ReachOutScreenState();
}

class _ReachOutScreenState extends State<ReachOutScreen> {
  static const _quick = [
    'Please pray for me',
    'Can you call me?',
    "I'm tempted right now",
    'I slipped. Can we talk?',
  ];

  final _note = TextEditingController(text: _quick.first);
  String _picked = _quick.first;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _pick(String message) {
    setState(() => _picked = message);
    _note.text = message;
  }

  Future<void> _send() async {
    final message = _note.text.trim();
    if (message.isEmpty) return;
    await widget.channel.logCheckin(message);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved. Delivery to your partner starts once accounts are live.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final partner = AppScope.of(context).primaryPartner;
    final who = partner?.name.split(' ').first;
    return Scaffold(
      appBar: brandAppBar(context, title: 'Reach out', icon: Icons.close_rounded),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text("You're not alone.", style: Brand.title()),
          const SizedBox(height: 8),
          Text(
            'Reaching out takes strength. ${who ?? 'Your partner'} gets your message right away.',
            style: Brand.body.copyWith(color: Brand.ink2),
          ),
          const SizedBox(height: 24),
          Section(
            label: 'Choose a message',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final m in _quick) QuickChip(label: m, selected: _picked == m, onTap: () => _pick(m))],
            ),
          ),
          const SizedBox(height: 24),
          Section(
            label: 'Add a note',
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _note,
                minLines: 3,
                maxLines: 5,
                style: Brand.body,
                decoration: const InputDecoration(
                  hintText: 'Optional',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _send,
            icon: const Icon(Icons.send_rounded, size: 18),
            label: Text(who == null ? 'Send to my partner' : 'Send to $who'),
          ),
          if (partner != null && partner.hasPhone)
            TextButton.icon(
              onPressed: () => openContact(context, 'tel', partner.contact),
              icon: const Icon(Icons.phone_outlined, size: 18),
              label: Text('Call $who instead'),
            ),
          const SizedBox(height: 16),
          GroupedList(
            rows: [
              ListRow(
                leading: const IconTile.neutral(Icons.favorite_border_rounded),
                title: 'Talk to someone now',
                subtitle: 'Call or text 988, any time, free',
                onTap: () => openContact(context, 'tel', '988'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const VerseFooter(
            verse: Encouragement('There is therefore now no condemnation for those who are in Christ Jesus.', 'Romans 8:1'),
          ),
        ],
      ),
    );
  }
}
