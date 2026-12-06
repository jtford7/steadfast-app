import 'package:flutter/material.dart';

import '../../platform/protection_channel.dart';
import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';

/// The protections every mode gets, each marked on, off, or not built yet.
class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key, this.channel = const ProtectionChannel()});

  final ProtectionChannel channel;

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

enum _State { on, off, coming }

class _SafetyScreenState extends State<SafetyScreen> {
  ProtectionStatus? _status;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await widget.channel.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _enableGuard() async {
    await widget.channel.enableUninstallGuard();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    final vpn = s != null && s.vpnOn;
    // iPhone protection isn't built yet (Phase 1b): show it as coming, not as switched off.
    final off = s == null || s.supported ? _State.off : _State.coming;
    final filtering = [
      (Icons.visibility_off_outlined, 'Adult content', 'Blocked in every browser and app', vpn ? _State.on : off),
      (Icons.bug_report_outlined, 'Malware, phishing & scams', 'Known bad sites never load', vpn ? _State.on : off),
      (Icons.search_rounded, 'SafeSearch', 'Forced on Google, Bing and DuckDuckGo', vpn ? _State.on : off),
      (Icons.smart_display_outlined, 'YouTube Restricted Mode', 'Hides mature videos and comments', _State.coming),
    ];
    final tamper = [
      (
        Icons.hub_outlined,
        'Bypass tools blocked',
        s != null && s.privateDnsStrict ? 'Private DNS is going around the filter' : 'VPNs, proxies and private DNS',
        vpn && !(s.privateDnsStrict) ? _State.on : off,
      ),
      (
        Icons.delete_forever_outlined,
        'Uninstall protection',
        s != null && s.supported && !s.uninstallGuard ? 'Tap to turn on' : 'Can\'t be deleted without your partner knowing',
        s != null && s.uninstallGuard ? _State.on : off,
      ),
      (Icons.notifications_active_outlined, 'Removal alerts', 'Partner told if Steadfast goes quiet', _State.coming),
    ];
    final all = [...filtering, ...tamper];
    final on = all.where((r) => r.$4 == _State.on).length;

    return Scaffold(
      appBar: brandAppBar(context, title: 'Safety'),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: Brand.hero, borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0x2E4CC38A),
                          border: Border.all(color: const Color(0x595BD39A)),
                        ),
                        child: const Icon(Icons.verified_user_outlined, color: Color(0xFF5BD39A), size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.supported ? '$on of ${all.length} protections on' : 'Coming to iPhone',
                              style: Brand.display(19, color: Brand.heroInk),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ProtectionChannel.isSimulated
                                  ? 'Simulated for testing. Nothing is filtered'
                                  : s.supported
                                  ? 'Included in every mode, adult or child'
                                  : 'Runs on Android today. iPhone needs Apple\'s Screen Time and VPN approval first.',
                              style: TextStyle(fontSize: 13, color: Brand.heroInk2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Section(
                  label: 'Filtering',
                  child: GroupedList(rows: [for (final r in filtering) _row(r)]),
                ),
                const SizedBox(height: 20),
                Section(
                  label: 'Tamper protection',
                  footnote: 'Filtering happens on this phone. Your browsing is never sent to Steadfast.',
                  child: GroupedList(
                    rows: [
                      for (final r in tamper)
                        _row(r, onTap: r.$2 == 'Uninstall protection' && r.$4 == _State.off ? _enableGuard : null),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  ListRow _row((IconData, String, String, _State) r, {VoidCallback? onTap}) {
    final (icon, title, sub, state) = r;
    return ListRow(
      onTap: onTap,
      leading: state == _State.coming ? IconTile.neutral(icon) : IconTile(icon),
      title: title,
      subtitle: sub,
      trailing: switch (state) {
        _State.on => Icon(Icons.check_rounded, color: Brand.ok),
        _State.off => Text(
          'Off',
          style: TextStyle(fontWeight: FontWeight.w600, color: Brand.danger),
        ),
        _State.coming => const Tag('Coming', tone: TagTone.neutral),
      },
    );
  }
}
