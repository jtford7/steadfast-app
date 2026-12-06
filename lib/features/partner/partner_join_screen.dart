import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../backend/backend.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// A partner joins: sign in with email, enter the invite code, and set the lock password.
/// Also used later from the partner's People tab to walk with someone else.
class PartnerJoinScreen extends StatefulWidget {
  const PartnerJoinScreen({super.key, this.onboarding = true});

  final bool onboarding;

  @override
  State<PartnerJoinScreen> createState() => _PartnerJoinScreenState();
}

class _PartnerJoinScreenState extends State<PartnerJoinScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _lock = TextEditingController(text: Backend.prefillTestPassword ? Backend.testPassword : '');
  final _again = TextEditingController(text: Backend.prefillTestPassword ? Backend.testPassword : '');
  bool _busy = false;
  String? _error;
  String? _signedInAs;

  @override
  void initState() {
    super.initState();
    Backend.ensureReady().then((_) {
      if (mounted) setState(() => _signedInAs = Backend.partnerEmail);
    });
  }

  @override
  void dispose() {
    for (final c in [_email, _code, _lock, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signIn() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter your email address.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await Backend.signInPartner(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      _signedInAs = err == null ? Backend.partnerEmail : null;
    });
    if (err == null && !Backend.usesEmulators) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Check $email for a sign-in link.')));
    }
  }

  Future<void> _accept() async {
    final code = _code.text.trim().toUpperCase().replaceAll(' ', '');
    if (code.length != 6) {
      setState(() => _error = 'The code has 6 letters and numbers.');
      return;
    }
    if (_lock.text.length < Backend.lockMinLength) {
      setState(() => _error = 'Use at least ${Backend.lockMinLength} characters for the lock password.');
      return;
    }
    if (_lock.text != _again.text) {
      setState(() => _error = 'The two lock passwords don\'t match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = await Backend.acceptInvite(code, _lock.text);
      if (!mounted) return;
      final settings = AppScope.of(context);
      if (widget.onboarding) {
        await settings.setMode(AppMode.partner);
        if (!mounted) return;
        goHome(context, AppMode.partner);
      } else {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You\'re walking with $name.')));
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = _signedInAs != null;
    return ActionScaffold(
      appBar: brandAppBar(context, title: widget.onboarding ? 'Become a partner' : 'Walk with someone'),
      action: FilledButton(
        onPressed: _busy ? null : (signedIn ? _accept : _signIn),
        child: Text(_busy ? 'One moment…' : (signedIn ? 'Accept and set the lock' : 'Continue with email')),
      ),
      children: [
        const SizedBox(height: 8),
        Text(signedIn ? 'Enter the invite code' : 'Walk with someone', style: Brand.title()),
        const SizedBox(height: 8),
        Text(
          signedIn
              ? 'They shared a 6-character code with you. You\'ll also choose the lock password. They\'ll need it '
                    'from you to turn protection off.'
              : 'You\'ll hear from Steadfast only when it matters: protection turned off, a phone gone quiet, '
                    'a blocked site, or when they reach out.',
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 20),
        if (!signedIn) ...[
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              onSubmitted: (_) => _signIn(),
              decoration: const InputDecoration(hintText: 'Your email', border: InputBorder.none),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            Backend.usesEmulators
                ? 'Testing: the emulator signs you in right away, with no email sent.'
                : 'We\'ll email you a link. No password to remember.',
            style: Brand.sub,
          ),
        ] else ...[
          Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 18, color: Brand.ok),
              const SizedBox(width: 8),
              Expanded(child: Text('Signed in as $_signedInAs', style: Brand.sub)),
            ],
          ),
          const SizedBox(height: 14),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              maxLength: 6,
              style: Brand.display(24).copyWith(letterSpacing: 4),
              decoration: const InputDecoration(hintText: 'CODE', border: InputBorder.none, counterText: ''),
            ),
          ),
          const SizedBox(height: 18),
          Section(
            label: 'Lock password',
            footnote: Backend.prefillTestPassword
                ? 'Testing default: ${Backend.testPassword}.'
                : 'Keep it to yourself. They\'ll ask you for it if they need to turn protection off.',
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  TextField(
                    controller: _lock,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'Lock password', border: InputBorder.none),
                  ),
                  const Divider(),
                  TextField(
                    controller: _again,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'Type it again', border: InputBorder.none),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Section(
            label: 'What you\'ll see',
            footnote: 'Never their screen, messages or everyday browsing.',
            child: GroupedList(
              rows: [
                ListRow(leading: IconTile(Icons.shield_outlined), title: 'Protection turned off or on'),
                ListRow(leading: IconTile(Icons.sync_problem_rounded), title: 'Their phone going quiet'),
                ListRow(leading: IconTile(Icons.flag_outlined), title: 'Blocked sites, by category'),
                ListRow(leading: IconTile.gold(Icons.chat_bubble_outline_rounded), title: 'When they reach out'),
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Brand.danger, fontSize: 14)),
        ],
        const SizedBox(height: 24),
        const VerseFooter(
          verse: Encouragement(
            'Two are better than one. If either of them falls, one can help the other up.',
            'Ecclesiastes 4:9–10',
          ),
        ),
      ],
    );
  }
}
