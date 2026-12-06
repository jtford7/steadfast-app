import 'package:flutter/material.dart';

import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// A child asks for more time instead of hunting for loopholes.
class KidRequestScreen extends StatefulWidget {
  const KidRequestScreen({super.key, required this.parentName, this.channel = const ProtectionChannel()});

  final String parentName;
  final ProtectionChannel channel;

  @override
  State<KidRequestScreen> createState() => _KidRequestScreenState();
}

class _KidRequestScreenState extends State<KidRequestScreen> {
  static const _amounts = [15, 30, 60];
  static const _reasons = [
    (Icons.sports_esports_outlined, 'Games'),
    (Icons.smart_display_outlined, 'Video'),
    (Icons.school_outlined, 'Homework'),
  ];

  int _minutes = 30;
  String _for = 'Games';
  final _why = TextEditingController();

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final why = _why.text.trim();
    await widget.channel.logCheckin(
      'Asked for ${formatMinutes(_minutes)} more for ${_for.toLowerCase()}${why.isEmpty ? '' : ': $why'}',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved. ${widget.parentName} will get requests once accounts are live.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ActionScaffold(
      appBar: brandAppBar(context, title: 'Ask for more time', icon: Icons.close_rounded),
      action: FilledButton.icon(
        onPressed: _send,
        icon: const Icon(Icons.send_rounded, size: 18),
        label: Text('Send to ${widget.parentName}'),
      ),
      children: [
        const SizedBox(height: 8),
        Section(
          label: 'How much?',
          child: Row(
            children: [
              for (final (i, m) in _amounts.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: QuickChip(
                    label: m == 60 ? '1 hour' : '$m min',
                    selected: _minutes == m,
                    expand: true,
                    onTap: () => setState(() => _minutes = m),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Section(
          label: 'For what?',
          child: GroupedList(
            rows: [
              for (final (icon, label) in _reasons)
                ListRow(
                  leading: IconTile(icon),
                  title: label,
                  trailing: _for == label ? Icon(Icons.check_rounded, color: Brand.primary) : const SizedBox(width: 24),
                  onTap: () => setState(() => _for = label),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Section(
          label: 'Say why (optional)',
          child: SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _why,
              minLines: 2,
              maxLines: 4,
              style: Brand.body,
              decoration: const InputDecoration(hintText: 'Almost done with my level!', border: InputBorder.none),
            ),
          ),
        ),
        const SizedBox(height: 28),
        const VerseFooter(verse: Encouragement('Love is patient, love is kind.', '1 Corinthians 13:4')),
      ],
    );
  }
}
