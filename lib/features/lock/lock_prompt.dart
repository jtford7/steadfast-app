import 'package:flutter/material.dart';

import '../../backend/backend.dart';
import '../../theme/brand.dart';

/// Asks for the lock password the partner set, before turning protection off, starting over or
/// removing a partner. Returns true when the password checks out.
///
/// Where the backend isn't available (release builds until launch, iOS), there's no partner lock
/// to check yet, so the action is allowed after a plain confirmation.
Future<bool> confirmWithLock(BuildContext context, {required String action, String? partnerName}) async {
  if (!Backend.available) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('${action[0].toUpperCase()}${action.substring(1)}?'),
        content: const Text('The partner lock password needs Steadfast accounts, which aren\'t in this build yet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Continue')),
        ],
      ),
    );
    return ok == true;
  }
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LockDialog(action: action, partnerName: partnerName),
  );
  return ok == true;
}

class _LockDialog extends StatefulWidget {
  const _LockDialog({required this.action, this.partnerName});

  final String action;
  final String? partnerName;

  @override
  State<_LockDialog> createState() => _LockDialogState();
}

class _LockDialogState extends State<_LockDialog> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;
  late String? _holder = widget.partnerName;

  @override
  void initState() {
    super.initState();
    // Name whoever actually holds the lock ("the password Mark set"), as the backend knows it.
    Backend.lockStatus().then((s) {
      if (mounted && s?.setBy == 'partner' && s?.partnerName != null) setState(() => _holder = s!.partnerName);
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await Backend.checkLock(_password.text);
    if (!mounted) return;
    if (r.ok) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _password.clear();
      _error = r.offline
          ? 'Can\'t check the password right now. Connect to the internet and try again.'
          : r.retryInSeconds != null
          ? 'Too many tries. Try again in ${r.retryInSeconds! >= 60 ? '${(r.retryInSeconds! / 60).ceil()} min' : '${r.retryInSeconds} s'}.'
          : 'That\'s not it. ${r.attemptsLeft} ${r.attemptsLeft == 1 ? 'try' : 'tries'} left.';
    });
    _focus.requestFocus(); // ready for another try without tapping the field
  }

  @override
  Widget build(BuildContext context) {
    final who = _holder;
    return AlertDialog(
      title: Text('Lock password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            who == null
                ? 'Enter the lock password to ${widget.action}.'
                : 'Enter the lock password $who set to ${widget.action}.',
            style: Brand.body,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            focusNode: _focus,
            obscureText: true,
            autofocus: true,
            readOnly: _busy, // stays focused while checking
            onSubmitted: (_) => _check(),
            decoration: InputDecoration(
              hintText: 'Password',
              errorText: _error,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: _busy ? null : _check, child: Text(_busy ? 'Checking…' : 'Unlock')),
      ],
    );
  }
}
