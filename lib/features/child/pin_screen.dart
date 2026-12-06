import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';

/// Four-digit parent PIN. [PinScreen.create] asks twice; [PinScreen.unlock] checks it.
class PinScreen extends StatefulWidget {
  const PinScreen.create({super.key, required this.title, required this.subtitle, required this.onCreated})
    : onUnlocked = null;

  const PinScreen.unlock({super.key, required this.onUnlocked})
    : title = 'Enter parent PIN',
      subtitle = 'Parent controls are locked.',
      onCreated = null;

  static const length = 4;

  final String title;
  final String subtitle;
  final Future<void> Function(String pin)? onCreated;
  final VoidCallback? onUnlocked;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _entry = '';
  String? _first;
  String? _error;
  bool _busy = false;
  Timer? _tick;

  bool get _creating => widget.onCreated != null;

  @override
  void initState() {
    super.initState();
    // Keeps the lockout countdown current and re-enables the keypad when it ends.
    if (!_creating) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _press(String digit) {
    if (_busy || _entry.length >= PinScreen.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entry += digit;
      _error = null;
    });
    if (_entry.length == PinScreen.length) _complete();
  }

  void _delete() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _complete() async {
    final pin = _entry;
    if (_creating) {
      if (_first == null) {
        setState(() {
          _first = pin;
          _entry = '';
        });
        return;
      }
      if (pin != _first) {
        HapticFeedback.heavyImpact();
        setState(() {
          _first = null;
          _entry = '';
          _error = "Those didn't match. Start again.";
        });
        return;
      }
      setState(() => _busy = true);
      await widget.onCreated!(pin);
      return;
    }

    setState(() => _busy = true);
    final settings = AppScope.of(context);
    final result = await settings.checkPin(pin);
    if (!mounted) return;
    if (result == PinCheck.ok) {
      widget.onUnlocked!();
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _busy = false;
      _entry = '';
      _error = result == PinCheck.wrong
          ? 'Wrong PIN. ${settings.pinAttemptsLeft} ${settings.pinAttemptsLeft == 1 ? 'try' : 'tries'} left.'
          : null;
    });
  }

  void _forgot() {
    showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Forgot the PIN?'),
        content: const Text(
          'Once accounts are live, you\'ll reset it from your own phone. Until then, the only way to '
          'clear it is to remove and reinstall Steadfast, and protection turning off is recorded.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lockedUntil = _creating ? null : AppScope.of(context).pinLockedUntil;
    final locked = lockedUntil != null;
    final wait = locked ? lockedUntil.difference(DateTime.now()).inSeconds + 1 : 0;
    final heading = _creating && _first != null ? 'Enter it again' : widget.title;
    final message = locked
        ? 'Too many wrong tries. Try again in ${wait >= 60 ? '${(wait / 60).ceil()} min' : '$wait s'}.'
        : _error ??
              (_creating && _first != null ? 'To make sure it\'s right.' : widget.subtitle) +
                  (kDebugMode ? '\nTesting default: 1234.' : '');

    return Scaffold(
      appBar: brandAppBar(context, icon: Icons.close_rounded),
      body: SafeArea(
        top: false,
        // Scrolls on short screens or large text; otherwise the keypad sits at the bottom.
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Brand.primarySoft,
                      child: Icon(Icons.lock_outline_rounded, color: Brand.primary, size: 26),
                    ),
                    const SizedBox(height: 16),
                    Text(heading, style: Brand.display(26), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: Brand.body.copyWith(color: _error != null || locked ? Brand.danger : Brand.ink2),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      label: '${_entry.length} of ${PinScreen.length} digits entered',
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < PinScreen.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < _entry.length ? Brand.primary : Colors.transparent,
                                border: Border.all(
                                  color: i < _entry.length ? Brand.primary : const Color(0xFFC9CCD3),
                                  width: 2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _Keypad(enabled: !locked && !_busy, onDigit: _press, onDelete: _delete),
                    const SizedBox(height: 8),
                    if (!_creating)
                      TextButton(
                        onPressed: _forgot,
                        child: const Text('Forgot PIN?', style: TextStyle(fontSize: 14)),
                      )
                    else
                      const SizedBox(height: 44),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.enabled, required this.onDigit, required this.onDelete});

  final bool enabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    Widget key(String d) => _Key(label: d, onTap: enabled ? () => onDigit(d) : null);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Column(
        children: [
          for (final row in [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in row) key(d)]),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(width: 96, height: 84),
              key('0'),
              SizedBox(
                width: 96,
                height: 84,
                child: IconButton(
                  tooltip: 'Delete',
                  style: IconButton.styleFrom(backgroundColor: Colors.transparent, fixedSize: const Size(72, 72)),
                  onPressed: enabled ? onDelete : null,
                  icon: const Icon(Icons.backspace_outlined, size: 24),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: Brand.surface,
          shape: BoxShape.circle,
          border: Border.all(color: Brand.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: Brand.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
