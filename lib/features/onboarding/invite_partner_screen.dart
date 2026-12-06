import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_settings.dart';
import '../../backend/backend.dart';
import 'lock_setup_screen.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';

/// Adds an accountability partner. In onboarding it also finishes adult setup.
class InvitePartnerScreen extends StatefulWidget {
  const InvitePartnerScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  State<InvitePartnerScreen> createState() => _InvitePartnerScreenState();
}

class _InvitePartnerScreenState extends State<InvitePartnerScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _you = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_you.text.isEmpty) _you.text = AppScope.of(context).userName;
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _you.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool save}) async {
    final settings = AppScope.of(context);
    final name = _name.text.trim();
    if (save) {
      if (name.isEmpty || _contact.text.trim().isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Add their name and a phone number or email.')));
        return;
      }
      if (_you.text.trim().isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Add your first name so they know it\'s you.')));
        return;
      }
      setState(() => _busy = true);
      settings.userName = _you.text.trim();
      if (widget.onboarding) settings.mode = AppMode.adult; // registration needs the mode
      await settings.save();
      final code = await Backend.createInvite(settings, name);
      final partner = Partner(name: name, contact: _contact.text.trim(), inviteCode: code);
      await settings.addPartner(partner);
      if (!mounted) return;
      setState(() => _busy = false);
      if (code != null) await showInviteCode(context, partner, settings.userName);
    }
    if (!mounted) return;
    if (widget.onboarding) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LockSetupScreen()));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = _name.text.trim().split(' ').first;
    final who = first.isEmpty ? 'Your partner' : first;
    return ActionScaffold(
      appBar: brandAppBar(
        context,
        title: widget.onboarding ? 'Step 2 of 2' : 'Invite a partner',
        actions: [
          if (widget.onboarding)
            TextButton(
              onPressed: () => _finish(save: false),
              style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
              child: const Text('Skip', style: TextStyle(fontWeight: FontWeight.w500)),
            ),
        ],
      ),
      action: FilledButton(
        onPressed: _busy ? null : () => _finish(save: true),
        child: Text(_busy ? 'Creating invite…' : 'Add partner'),
      ),
      children: [
        if (widget.onboarding) ...[const StepProgress(step: 2, of: 2), const SizedBox(height: 22)],
        Text(widget.onboarding ? 'Invite a partner' : 'Add another partner', style: Brand.title()),
        const SizedBox(height: 8),
        Text(
          "Choose someone you trust. They'll hear from Steadfast only when it matters.",
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 22),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              _Field(label: 'You', controller: _you, hint: 'Your first name', capitalize: true),
              const Divider(),
              _Field(label: 'Partner', controller: _name, hint: 'Mark Reynolds', capitalize: true),
              const Divider(),
              _Field(
                label: 'Phone',
                controller: _contact,
                hint: 'Phone or email',
                keyboard: TextInputType.emailAddress,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Section(
          label: 'What ${first.isEmpty ? 'your partner' : first} will see',
          footnote:
              '$who never sees your screen, your messages or your everyday browsing. '
              'The invite goes out once accounts are live.',
          child: const GroupedList(
            rows: [
              ListRow(leading: IconTile(Icons.shield_outlined), title: 'A protection is turned off'),
              ListRow(leading: IconTile(Icons.sync_problem_rounded), title: 'Your phone stops checking in'),
              ListRow(leading: IconTile(Icons.flag_outlined), title: 'Flagged sites, like adult or VPN'),
              ListRow(leading: IconTile(Icons.chat_bubble_outline_rounded), title: 'Messages you choose to send'),
            ],
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboard,
    this.capitalize = false,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboard;
  final bool capitalize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 84, child: Text(label, style: Brand.rowTitle)),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: keyboard,
            textCapitalization: capitalize ? TextCapitalization.words : TextCapitalization.none,
            style: Brand.body,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF8A93A1)),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}

/// Labeled one-line field in a card, reused by child setup.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.controller, required this.hint, this.keyboard});

  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) =>
      _Field(label: label, controller: controller, hint: hint, keyboard: keyboard, capitalize: keyboard == null);
}

/// Shows the partner's invite code with ways to send it.
Future<void> showInviteCode(BuildContext context, Partner partner, String you) {
  final first = partner.name.split(' ').first;
  final code = partner.inviteCode!;
  final message =
      'Hi $first, I\'m using Steadfast and would like you to walk with me. Install Steadfast, choose '
      '"I\'m someone\'s partner", and enter the code $code. You\'ll only hear from it when it matters. - $you';
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Brand.surface,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Invite $first', style: Brand.display(22)),
            const SizedBox(height: 6),
            Text('They enter this code in Steadfast. It works once, for 7 days.', style: Brand.sub),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: Brand.primarySoft,
                borderRadius: BorderRadius.circular(Brand.radiusCard),
              ),
              alignment: Alignment.center,
              child: Text(
                code.split('').join(' '),
                style: Brand.display(34, color: Brand.primaryText).copyWith(letterSpacing: 4),
                semanticsLabel: code,
              ),
            ),
            const SizedBox(height: 16),
            if (partner.hasPhone)
              FilledButton.icon(
                onPressed: () =>
                    launchUrl(Uri(scheme: 'sms', path: partner.contact, queryParameters: {'body': message})),
                icon: const Icon(Icons.sms_outlined, size: 18),
                label: Text('Text it to $first'),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: message));
                Navigator.pop(sheet);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite copied')));
              },
              style: FilledButton.styleFrom(backgroundColor: Brand.primarySoft, foregroundColor: Brand.primaryText),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy the invite'),
            ),
          ],
        ),
      ),
    ),
  );
}
