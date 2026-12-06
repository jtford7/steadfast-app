import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/brand.dart';

enum TagTone { blue, neutral, gold }

/// Small pill label: "Primary", "Blocked", "1 hr/day".
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.tone = TagTone.blue, this.icon});

  final String label;
  final TagTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      TagTone.blue => (Brand.primarySoft, Brand.primary),
      TagTone.neutral => (Brand.surface2, Brand.ink2),
      TagTone.gold => (Brand.accentSoft, Brand.accentText),
    };
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}

/// A large selectable card with a radio mark, for choices like "Me" or "My child".
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.body,
    this.tag,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String body;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: Brand.surface,
          borderRadius: BorderRadius.circular(Brand.radiusCard),
          border: selected ? Border.all(color: Brand.primary, width: 2) : Border.all(color: Brand.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Brand.radiusCard),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  leading,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [Expanded(child: Text(title, style: Brand.headline)), ?tag]),
                        const SizedBox(height: 4),
                        Text(body, style: Brand.sub.copyWith(fontSize: 14, height: 1.45)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  RadioMark(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? Brand.primary : null,
        border: Border.all(color: selected ? Brand.primary : const Color(0xFFC9CCD3), width: 2),
      ),
      child: selected
          ? Center(child: Container(width: 8, height: 8, decoration: BoxDecoration(color: Brand.surface, shape: BoxShape.circle)))
          : null,
    );
  }
}

/// iOS-style segmented control.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: Brand.ink.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? (Brand.isDark ? const Color(0xFF2A3346) : Brand.surface) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: i == index ? [const BoxShadow(color: Color(0x1F1A2433), blurRadius: 3, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(fontSize: 14, fontWeight: i == index ? FontWeight.w600 : FontWeight.w500, color: Brand.ink),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Thin progress bar for time used against a limit.
class Meter extends StatelessWidget {
  const Meter({super.key, required this.fraction, this.color, this.height = 6});

  final double fraction;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: fraction.clamp(0, 1),
        minHeight: height,
        color: color ?? Brand.primary,
        backgroundColor: Brand.line,
      ),
    );
  }
}

/// Pill that fills blue with a check when selected.
class QuickChip extends StatelessWidget {
  const QuickChip({super.key, required this.label, required this.selected, required this.onTap, this.expand = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Centered, rounded-rectangle variant for equal-width grids.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? Brand.primary : Brand.surface,
        shape: expand
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Brand.radiusControl),
                side: BorderSide(color: selected ? Brand.primary : Brand.line),
              )
            : StadiumBorder(side: BorderSide(color: selected ? Brand.primary : Brand.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: expand ? 48 : 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: expand ? Alignment.center : null,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected && !expand) ...[Icon(Icons.check_rounded, size: 16, color: Brand.onPrimary), const SizedBox(width: 6)],
                Text(
                  label,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: selected ? Brand.onPrimary : Brand.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A number with a label, for summaries.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Brand.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Brand.sub.copyWith(fontSize: 12)),
          const SizedBox(height: 2),
          Text(value, style: Brand.display(26)),
          Text(detail, style: Brand.sub.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

/// "Step 2 of 3" segments under the app bar.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, this.of = 3});

  final int step;
  final int of;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= of; i++) ...[
          if (i > 1) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(color: i <= step ? Brand.primary : Brand.line, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ],
      ],
    );
  }
}

/// Scrolling content with the main button pinned at the bottom (onboarding, forms).
class ActionScaffold extends StatelessWidget {
  const ActionScaffold({super.key, required this.children, required this.action, this.appBar});

  final List<Widget> children;
  final Widget action;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: children),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: action),
          ],
        ),
      ),
    );
  }
}

/// Serif pull quote with a yellow rule, for a verse at the top of a screen.
class PullQuote extends StatelessWidget {
  const PullQuote({super.key, required this.text, required this.reference});

  final String text;
  final String reference;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
      decoration: BoxDecoration(border: Border(left: BorderSide(color: Brand.accent, width: 3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('“$text”', style: Brand.scripture(size: 19, italic: true)),
          const SizedBox(height: 8),
          Text(reference, style: Brand.reference),
        ],
      ),
    );
  }
}

/// Close/back button in the soft circle used across the app.
class CircleButton extends StatelessWidget {
  const CircleButton({super.key, required this.icon, required this.tooltip, this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 18),
        onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// App bar with the soft circular back button, matching the mockups.
AppBar brandAppBar(BuildContext context, {String? title, List<Widget>? actions, IconData icon = Icons.arrow_back_ios_new_rounded}) {
  return AppBar(
    title: title == null ? null : Text(title),
    leadingWidth: 60,
    leading: Navigator.of(context).canPop()
        ? CircleButton(icon: icon, tooltip: icon == Icons.close_rounded ? 'Close' : 'Back')
        : null,
    automaticallyImplyLeading: false,
    actions: actions,
  );
}

/// Opens the dialer or messages. Shows a short note if the device can't.
Future<void> openContact(BuildContext context, String scheme, String number) async {
  final digits = number.replaceAll(RegExp(r'[^\d+]'), '');
  final ok = await launchUrl(Uri(scheme: scheme, path: digits));
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("This device can't open $number")));
  }
}

/// Soft blue callout for information, never for warnings about protection.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(Brand.radiusCard)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Brand.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.45, color: Color(0xFF173A66)))),
        ],
      ),
    );
  }
}

/// "50m", "1h 20m", "2 hr".
String formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h hr' : '${h}h ${m}m';
}
