import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/routes.dart';
import '../../backend/backend.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';

/// Last setup step for an adult: a temporary lock password (until the partner sets theirs), then
/// protection turns on. Protection is on by default from here.
class LockSetupScreen extends StatefulWidget {
  const LockSetupScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<LockSetupScreen> createState() => _LockSetupScreenState();
}

class _LockSetupScreenState extends State<LockSetupScreen> {
  // Testing default: 1234 (debug builds only).
  final _password = TextEditingController(text: Backend.prefillTestPassword ? Backend.testPassword : '');
  final _again = TextEditingController(text: Backend.prefillTestPassword ? Backend.testPassword : '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final settings = AppScope.of(context);
    if (Backend.available) {
      if (_password.text.length < Backend.lockMinLength) {
        setState(() => _error = 'Use at least ${Backend.lockMinLength} characters.');
        return;
      }
      if (_password.text != _again.text) {
        setState(() => _error = 'The two passwords don\'t match.');
        return;
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      final problem = await Backend.setTemporaryLock(settings, _password.text);
      if (!mounted) return;
      if (problem != null) {
        setState(() {
          _busy = false;
          _error = problem;
        });
        return;
      }
    }
    await settings.setMode(AppMode.adult);
    await widget.channel.startProtection(); // Android asks once for VPN permission
    await widget.channel.enableUninstallGuard(); // then once for uninstall protection
    if (mounted) goHome(context, AppMode.adult);
  }

  @override
  Widget build(BuildContext context) {
    final partner = AppScope.of(context).primaryPartner?.name.split(' ').first;
    return ActionScaffold(
      appBar: brandAppBar(context, title: 'Last step'),
      action: FilledButton.icon(
        onPressed: _busy ? null : _finish,
        icon: const Icon(Icons.verified_user_outlined, size: 18),
        label: Text(_busy ? 'Locking…' : 'Lock and turn on protection'),
      ),
      children: [
        const SizedBox(height: 8),
        Text('Lock Steadfast', style: Brand.title()),
        const SizedBox(height: 8),
        Text(
          partner == null
              ? 'Choose a temporary lock password. When a partner accepts your invite, they set their own and '
                    'this one stops working.'
              : 'Choose a temporary lock password. When $partner accepts your invite, $partner sets their own '
                    'and this one stops working.',
          style: Brand.body.copyWith(color: Brand.ink2),
        ),
        const SizedBox(height: 20),
        if (Backend.available)
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(hintText: 'Temporary password', border: InputBorder.none),
                ),
                const Divider(),
                TextField(
                  controller: _again,
                  obscureText: true,
                  onSubmitted: (_) => _finish(),
                  decoration: const InputDecoration(hintText: 'Type it again', border: InputBorder.none),
                ),
              ],
            ),
          )
        else
          const InfoNote('The lock password needs Steadfast accounts, which aren\'t in this build yet.'),
        if (Backend.prefillTestPassword && Backend.available) ...[
          const SizedBox(height: 8),
          Text('Testing default: ${Backend.testPassword}.', style: Brand.sub),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Brand.danger, fontSize: 14)),
        ],
        const SizedBox(height: 20),
        const Section(
          label: 'The lock password is needed to',
          footnote:
              'Turning the VPN off in Android Settings can\'t be blocked by any app, so your partner is told '
              'right away if that happens.',
          child: GroupedList(
            rows: [
              ListRow(leading: IconTile(Icons.power_settings_new_rounded), title: 'Turn off protection'),
              ListRow(leading: IconTile(Icons.restart_alt_rounded), title: 'Start over or change mode'),
              ListRow(leading: IconTile(Icons.person_remove_outlined), title: 'Remove a partner'),
            ],
          ),
        ),
      ],
    );
  }
}
