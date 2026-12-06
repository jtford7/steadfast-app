import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/grouped_list.dart';
import '../../widgets/wordmark.dart';
import '../adult/weekly_summary_screen.dart';
import '../onboarding/invite_partner_screen.dart';
import '../reach_out/reach_out_screen.dart';
import 'encouragement.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  ProtectionStatus? _status;
  bool _busy = false;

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

  /// Coming back from Settings (VPN consent, usage access) should show the new state.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await widget.channel.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _turnOn() async {
    setState(() => _busy = true);
    await widget.channel.startProtection();
    // The service starts asynchronously; give it a moment before re-reading.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _enableGuard() async {
    await widget.channel.enableUninstallGuard();
    await _refresh();
  }

  void _openReachOut() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReachOutScreen(channel: widget.channel)));

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final now = DateTime.now();
    final partner = AppScope.of(context).primaryPartner;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Wordmark(),
            const SizedBox(height: 20),
            Text(dateLine(now), style: Brand.sub),
            const SizedBox(height: 2),
            Text(greeting(now), style: Brand.title()),
            const SizedBox(height: 20),
            if (status == null)
              const SizedBox(height: 140, child: Center(child: CircularProgressIndicator()))
            else
              _StatusCard(status: status, busy: _busy, onTurnOn: _turnOn),
            if (status != null && status.privateDnsStrict) ...[
              const SizedBox(height: 12),
              const _Notice(
                text:
                    'Private DNS is set to a specific provider, which can go around Steadfast. '
                    'Set it to Automatic in Settings > Network > Private DNS.',
              ),
            ],
            const SizedBox(height: 16),
            _StruggleButton(onTap: _openReachOut, partnerName: partner?.name.split(' ').first),
            const SizedBox(height: 20),
            Section(
              label: 'Accountability',
              child: GroupedList(
                leadingSize: 40,
                rows: [
                  if (partner == null)
                    ListRow(
                      leading: const IconTile(Icons.person_add_alt_outlined, size: 40),
                      title: 'Invite a partner',
                      subtitle: "Someone who hears from us if protection changes",
                      onTap: () => _push(const InvitePartnerScreen()),
                    )
                  else
                    ListRow(
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: Brand.primarySoft,
                        child: Text(
                          partner.initials,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.primary),
                        ),
                      ),
                      title: '${partner.name.split(' ').first} is walking with you',
                      subtitle: 'Invite sends once accounts are live',
                    ),
                  ListRow(
                    leading: const IconTile.neutral(Icons.insights_rounded, size: 40),
                    title: 'This week',
                    subtitle: status == null || !status.supported
                        ? 'Your last 7 days'
                        : '${status.flaggedToday} blocked today',
                    onTap: () => _push(WeeklySummaryScreen(channel: widget.channel)),
                  ),
                  if (status != null && status.supported && status.vpnOn && !status.uninstallGuard)
                    ListRow(
                      leading: const IconTile.neutral(Icons.delete_forever_outlined, size: 40),
                      title: 'Turn on uninstall protection',
                      subtitle: 'So Steadfast can\'t be quietly deleted',
                      onTap: _enableGuard,
                    ),
                  if (status != null && status.supported && !status.usageAccess)
                    ListRow(
                      leading: const IconTile.neutral(Icons.timer_outlined, size: 40),
                      title: 'Allow screen time access',
                      subtitle: 'See which apps you use, on this phone only',
                      onTap: widget.channel.openUsageAccessSettings,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            PhotoVerseCard(verse: Encouragement.forToday()),
          ],
        ),
      ),
    );
  }
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Monday, September 21"
String dateLine(DateTime d) => '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

String greeting(DateTime d) => switch (d.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.status, required this.busy, required this.onTurnOn});

  final ProtectionStatus status;
  final bool busy;
  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    if (status.error != null) {
      return _Notice(text: "Couldn't read this device's protection status: ${status.error}");
    }
    if (!status.supported) {
      return const _Notice(
        text:
            'Protection isn\'t available on iPhone yet. It needs Apple\'s approval for Screen Time '
            'and VPN apps, which comes next. Everything else here works.',
      );
    }
    return status.vpnOn ? _ProtectedCard(status: status) : _OffCard(busy: busy, onTurnOn: onTurnOn);
  }
}

class _ProtectedCard extends StatelessWidget {
  const _ProtectedCard({required this.status});

  final ProtectionStatus status;

  static const _rule = Brand.heroLine;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: Brand.hero,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x33101A40), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x2E4CC38A),
                  border: Border.all(color: const Color(0x595BD39A)),
                ),
                child: const Icon(Icons.verified_user_outlined, color: Color(0xFF5BD39A), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("You're protected", style: Brand.display(20, color: Brand.heroInk)),
                    const SizedBox(height: 2),
                    Text(
                      ProtectionChannel.isSimulated
                          ? 'Simulated for testing. Nothing is filtered'
                          : 'Family filter active on this device',
                      style: const TextStyle(fontSize: 13, color: Brand.heroInk2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: _rule),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _stat('Filter', 'On'),
                const VerticalDivider(color: _rule, width: 28),
                _stat('Flagged today', '${status.flaggedToday}'),
                const VerticalDivider(color: _rule, width: 28),
                _stat('Screen time', status.usageAccess ? 'Allowed' : 'Needed'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Brand.heroInk2)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Brand.heroInk),
        ),
      ],
    ),
  );
}

class _OffCard extends StatelessWidget {
  const _OffCard({required this.busy, required this.onTurnOn});

  final bool busy;
  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Brand.dangerSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Brand.danger.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(Icons.gpp_maybe_outlined, background: Brand.danger, color: Colors.white, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Protection is off',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Brand.danger),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Turn it on to filter adult content and flag bypass tools.',
                      style: TextStyle(fontSize: 14, height: 1.45, color: Brand.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: busy ? null : onTurnOn, child: Text(busy ? 'Starting…' : 'Turn on protection')),
        ],
      ),
    );
  }
}

class _StruggleButton extends StatelessWidget {
  const _StruggleButton({required this.onTap, this.partnerName});

  final VoidCallback onTap;
  final String? partnerName;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.accentSoft,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Brand.radiusCard), side: BorderSide.none),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Brand.accent,
                child: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFF2A1405)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "I'm struggling",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Brand.accentText),
                    ),
                    Text(
                      partnerName == null ? 'Reach out now' : 'Message $partnerName right now',
                      style: TextStyle(fontSize: 13, color: Brand.accentText),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Brand.accentText),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(Brand.radiusCard)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Brand.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 14, color: Brand.ink, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
