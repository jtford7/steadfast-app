import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/brand.dart';
import '../../widgets/controls.dart';
import '../../widgets/grouped_list.dart';
import '../home/encouragement.dart';

/// A family DNS filter a parent can set in their router.
class NetworkFilter {
  const NetworkFilter({
    required this.name,
    required this.price,
    required this.summary,
    this.primary,
    this.secondary,
    this.setupUrl,
    this.testUrl,
    this.testHint,
  });

  final String name;
  final String price;
  final String summary;

  /// Router DNS addresses. Null when the service gives each family its own (NextDNS).
  final String? primary;
  final String? secondary;
  final String? setupUrl;
  final String? testUrl;
  final String? testHint;

  /// Checked 2026-09-21 against each provider's own documentation.
  static const all = [
    NetworkFilter(
      name: 'Cloudflare for Families',
      price: 'Free, no account',
      summary: 'Blocks adult content and malware. The same filter Steadfast uses on phones.',
      primary: '1.1.1.3',
      secondary: '1.0.0.3',
      testUrl: 'https://nudity.testcategory.com/',
      testHint: 'Cloudflare\'s test page for family filters. It has no adult content, and it should not load.',
    ),
    NetworkFilter(
      name: 'CleanBrowsing Family',
      price: 'Free, no account',
      summary: 'Stricter: also forces SafeSearch and blocks proxies, VPNs and mixed sites like Reddit.',
      primary: '185.228.168.168',
      secondary: '185.228.169.168',
      testHint: 'Search Google from a laptop on your Wi-Fi. Results should be SafeSearch-filtered.',
    ),
    NetworkFilter(
      name: 'NextDNS',
      price: 'Free up to 300,000 lookups a month, then \$1.99/mo',
      summary: 'You choose: categories, specific apps and games like TikTok or Fortnite, SafeSearch, '
          'YouTube Restricted Mode, and time windows for when they\'re allowed.',
      setupUrl: 'https://nextdns.io',
      testUrl: 'https://test.nextdns.io',
      testHint: 'NextDNS\'s own page says whether this device is using your filter.',
    ),
  ];
}

/// Guide for parents: put a family filter on the home router so every device on the Wi-Fi is covered.
class HomeNetworkScreen extends StatefulWidget {
  const HomeNetworkScreen({super.key});

  @override
  State<HomeNetworkScreen> createState() => _HomeNetworkScreenState();
}

class _HomeNetworkScreenState extends State<HomeNetworkScreen> {
  int _picked = 0;

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  void _copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied $value')));
  }

  @override
  Widget build(BuildContext context) {
    final filter = NetworkFilter.all[_picked];
    return Scaffold(
      appBar: brandAppBar(context, title: 'Home Wi-Fi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Protect your home Wi-Fi', style: Brand.title()),
          const SizedBox(height: 8),
          Text(
            'Steadfast protects the phone it\'s on. A family filter in your router covers every device on your '
            'Wi-Fi: laptops, tablets, TVs, game consoles, and guests\' phones too.',
            style: Brand.body.copyWith(color: Brand.ink2),
          ),
          const SizedBox(height: 24),
          _StepLabel(1, 'Pick a filter'),
          for (final (i, f) in NetworkFilter.all.indexed) ...[
            OptionCard(
              selected: i == _picked,
              onTap: () => setState(() => _picked = i),
              leading: IconTile(i == 2 ? Icons.tune_rounded : Icons.verified_user_outlined, size: 40),
              title: f.name,
              body: '${f.summary}\n${f.price}',
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          _StepLabel(2, 'Put it in your router'),
          if (filter.primary != null)
            Container(
              decoration: Brand.card(),
              child: Column(
                children: [
                  _Address(label: 'Primary DNS', value: filter.primary!, onCopy: _copy),
                  const Divider(indent: 16),
                  _Address(label: 'Secondary DNS', value: filter.secondary!, onCopy: _copy),
                ],
              ),
            )
          else
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Make a free NextDNS account, choose what to block, then open its Setup tab. It gives you '
                    'your own addresses and steps for your exact router.',
                    style: Brand.body,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _open(filter.setupUrl!),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open NextDNS'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const GroupedList(
            leadingSize: 28,
            rows: [
              ListRow(
                leading: _Num(1),
                title: 'Open your router\'s app',
                subtitle: 'Or type 192.168.1.1 or 192.168.0.1 in a browser while on your Wi-Fi',
              ),
              ListRow(leading: _Num(2), title: 'Find the DNS setting', subtitle: 'Usually under Internet, WAN or Advanced'),
              ListRow(leading: _Num(3), title: 'Choose custom DNS', subtitle: 'Enter the two addresses above'),
              ListRow(leading: _Num(4), title: 'Save', subtitle: 'Your Wi-Fi may restart for a minute'),
            ],
          ),
          const SizedBox(height: 16),
          Section(
            label: 'Where to find it',
            child: GroupedList(
              rows: [
                const ListRow(
                  leading: IconTile.neutral(Icons.router_outlined),
                  title: 'eero',
                  subtitle: 'eero app → Settings → Network settings → Advanced settings → DNS → Custom DNS',
                ),
                const ListRow(
                  leading: IconTile.neutral(Icons.router_outlined),
                  title: 'Google Nest Wifi',
                  subtitle: 'Google Home app → Wi-Fi → Settings → Advanced networking → DNS → Custom',
                ),
                const ListRow(
                  leading: IconTile.neutral(Icons.router_outlined),
                  title: 'Netgear, TP-Link, ASUS and others',
                  subtitle: 'Admin page → Internet or WAN → DNS server → Use these DNS servers',
                ),
                ListRow(
                  leading: const IconTile.gold(Icons.warning_amber_rounded),
                  title: 'Xfinity and other internet-provider boxes',
                  subtitle: 'Many lock the DNS setting, and some quietly redirect DNS. Use your own router with the '
                      'provider\'s box in bridge mode, or NextDNS\'s app on each device.',
                  onTap: () => _open('https://nextdns.io'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _StepLabel(3, 'Test it'),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(filter.testHint ?? '', style: Brand.body),
                if (filter.testUrl != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _open(filter.testUrl!),
                    style: FilledButton.styleFrom(backgroundColor: Brand.primarySoft, foregroundColor: Brand.primaryText),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text('Open ${Uri.parse(filter.testUrl!).host}'),
                  ),
                ],
                const SizedBox(height: 8),
                Text('Test from a laptop or tablet on your Wi-Fi, not from a phone running Steadfast.', style: Brand.sub),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _StepLabel(4, 'Close the gaps'),
          const GroupedList(
            rows: [
              ListRow(
                leading: IconTile(Icons.signal_cellular_alt_rounded),
                title: 'Phones leave the Wi-Fi',
                subtitle: 'On cellular data the router can\'t help. Keep Steadfast on phones.',
              ),
              ListRow(
                leading: IconTile(Icons.language_rounded),
                title: 'Browsers can skip your filter',
                subtitle: 'In Chrome and Edge: Settings → Privacy and security → Security → Use secure DNS. '
                    'Turn it off, or choose your filter.',
              ),
              ListRow(
                leading: IconTile(Icons.password_rounded),
                title: 'Lock your router',
                subtitle: 'Change the router\'s admin password so the setting can\'t be undone.',
              ),
              ListRow(
                leading: IconTile(Icons.devices_other_rounded),
                title: 'Use each device\'s controls too',
                subtitle: 'Screen Time on Apple, Family Link on Android and Chromebook, Xbox Family Settings, '
                    'Nintendo Switch Parental Controls.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'These services see which sites your devices look up, as Steadfast\'s own filter does. Steadfast never '
              'sees your home network.',
              style: Brand.sub.copyWith(fontSize: 12.5, color: Brand.ink3),
            ),
          ),
          const SizedBox(height: 28),
          const VerseFooter(
            verse: Encouragement('Unless the Lord watches over the city, the watchman stays awake in vain.', 'Psalm 127:1'),
          ),
        ],
      ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel(this.n, this.text);

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Brand.primary, shape: BoxShape.circle),
            child: Text('$n', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.onPrimary)),
          ),
          const SizedBox(width: 10),
          Flexible(child: Text(text, style: Brand.headline)),
        ],
      ),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.n);

  final int n;

  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Brand.surface2, borderRadius: BorderRadius.circular(8)),
        child: Text('$n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Brand.ink2)),
      );
}

class _Address extends StatelessWidget {
  const _Address({required this.label, required this.value, required this.onCopy});

  final String label;
  final String value;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Brand.sub.copyWith(fontSize: 12)),
                const SizedBox(height: 2),
                Text(value, style: Brand.display(20).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => onCopy(value),
            style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy', style: TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
