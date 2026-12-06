import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../../widgets/wordmark.dart';
import '../home/encouragement.dart';
import 'kid_request_screen.dart';
import 'parent_hub_screen.dart';
import 'pin_screen.dart';

/// What the child sees on their own phone: time left, requests, and people they can always reach.
class KidHomeScreen extends StatefulWidget {
  const KidHomeScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<KidHomeScreen> createState() => _KidHomeScreenState();
}

class _KidHomeScreenState extends State<KidHomeScreen> with WidgetsBindingObserver {
  ProtectionStatus? _status;
  Map<String, int>? _usage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await widget.channel.status();
    final u = await widget.channel.usageToday();
    if (!mounted) return;
    setState(() {
      _status = s;
      _usage = u;
    });
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) => _refresh());

  /// Parent controls always open behind the PIN. Older installs without one create it first.
  void _openParentControls() {
    final settings = AppScope.of(context);
    void openHub(BuildContext from) =>
        Navigator.of(from).pushReplacement(MaterialPageRoute<void>(builder: (_) => const ParentHubScreen()));
    _push(
      Builder(
        builder: (pinContext) => settings.hasPin
            ? PinScreen.unlock(onUnlocked: () => openHub(pinContext))
            : PinScreen.create(
                title: 'Create a parent PIN',
                subtitle: 'Parent controls need a PIN so only you can change the rules.',
                onCreated: (pin) async {
                  await settings.setPin(pin);
                  if (pinContext.mounted) openHub(pinContext);
                },
              ),
      ),
    );
  }

  Future<void> _askForApp(String parent) async {
    final controller = TextEditingController();
    final app = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ask for a new app'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Which app?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, controller.text.trim()), child: Text('Ask $parent')),
        ],
      ),
    );
    controller.dispose();
    if (app == null || app.isEmpty) return;
    await widget.channel.logCheckin('Asked for a new app: $app');
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Saved. $parent will get requests once accounts are live.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final child = settings.child!;
    final rules = settings.rules!;
    final parent = child.parentName.isEmpty ? 'your parent' : child.parentName;
    final protectedNow = _status?.vpnOn ?? false;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Wordmark(),
                  const Spacer(),
                  if (_status != null)
                    protectedNow
                        ? Tag(
                            ProtectionChannel.isSimulated ? 'Protected (simulated)' : 'Protected',
                            icon: Icons.verified_user_outlined,
                          )
                        : !_status!.supported
                        ? const Tag('iPhone support coming', tone: TagTone.neutral)
                        : Container(
                            height: 24,
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Brand.dangerSoft, borderRadius: BorderRadius.circular(12)),
                            child: Text(
                              'Protection off',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.danger),
                            ),
                          ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Parent controls',
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    onPressed: _openParentControls,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Hi, ${child.name}', style: Brand.title()),
              const SizedBox(height: 18),
              _TimeCard(rules: rules, usage: _usage),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _push(KidRequestScreen(parentName: parent, channel: widget.channel)),
                icon: const Icon(Icons.schedule_rounded, size: 18),
                label: const Text('Ask for more time'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => _askForApp(parent),
                style: FilledButton.styleFrom(backgroundColor: Brand.primarySoft, foregroundColor: Brand.primary),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Ask for a new app'),
              ),
              const SizedBox(height: 22),
              Section(
                label: 'Always available',
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      if (child.parentPhone.isNotEmpty) ...[
                        _Shortcut(
                          Icons.phone_outlined,
                          'Call ${child.parentName.isEmpty ? 'parent' : child.parentName}',
                          () => openContact(context, 'tel', child.parentPhone),
                        ),
                        _Shortcut(
                          Icons.chat_bubble_outline_rounded,
                          'Text',
                          () => openContact(context, 'smsto', child.parentPhone),
                        ),
                      ],
                      _Shortcut(
                        Icons.emergency_outlined,
                        'Emergency',
                        () => openContact(context, 'tel', '911'),
                        neutral: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PhotoVerseCard(
                title: 'Verse for today',
                verse: Encouragement.pickForDay(Encouragement.forKids),
                minHeight: 140,
              ),
              const SizedBox(height: 20),
              Text(
                '${child.parentName.isEmpty ? 'Your parents' : child.parentName} can see your time and blocked sites. '
                "They can't read your messages.",
                textAlign: TextAlign.center,
                style: Brand.sub,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({required this.rules, required this.usage});

  final ChildRules rules;

  /// Null when usage access hasn't been granted.
  final Map<String, int>? usage;

  @override
  Widget build(BuildContext context) {
    final u = usage;
    final used = u == null ? 0 : u.values.fold(0, (a, b) => a + b);
    final left = math.max(0, rules.totalMinutes - used);
    String leftFor(String key) {
      final limit = rules.limits[key]!;
      if (u == null) return formatMinutes(limit);
      return formatMinutes(math.max(0, math.min(limit - (u[key] ?? 0), left)));
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: CustomPaint(
                  painter: _RingPainter(u == null ? 1 : left / rules.totalMinutes),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatMinutes(u == null ? rules.totalMinutes : left), style: Brand.display(22)),
                        Text(u == null ? 'limit today' : 'left today', style: Brand.sub.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _line(Icons.sports_esports_outlined, 'Games', leftFor('games')),
                    const SizedBox(height: 8),
                    _line(Icons.smart_display_outlined, 'Video', leftFor('video')),
                    if (rules.bedtime) ...[
                      const SizedBox(height: 8),
                      _line(Icons.bedtime_outlined, 'Bedtime', '8:30', muted: true),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (u == null) ...[
            const SizedBox(height: 14),
            Text('Time used shows once a parent allows usage access.', style: Brand.sub),
          ],
        ],
      ),
    );
  }

  Widget _line(IconData icon, String label, String value, {bool muted = false}) {
    final color = muted ? Brand.ink2 : Brand.ink;
    return Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 14, color: color)),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final track = Paint()
      ..color = Brand.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fill = Paint()
      ..color = Brand.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction.clamp(0, 1), false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction;
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.label, this.onTap, {this.neutral = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            IconTile(
              icon,
              size: 44,
              background: neutral ? Brand.surface2 : Brand.primarySoft,
              color: neutral ? Brand.ink : Brand.primary,
            ),
            const SizedBox(height: 6),
            Text(label, style: Brand.sub.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
