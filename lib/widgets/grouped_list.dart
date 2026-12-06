import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// A titled group: sentence-case label, the content, and an optional footnote.
class Section extends StatelessWidget {
  const Section({super.key, required this.label, required this.child, this.footnote});

  final String label;
  final Widget child;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text(label, style: Brand.sectionLabel)),
        child,
        if (footnote != null)
          Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: Text(footnote!, style: Brand.sub)),
      ],
    );
  }
}

/// White rounded surface with the brand card shadow.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(decoration: Brand.card(), padding: padding, child: child);
  }
}

/// Inset grouped list: rows on one card, divided by hairlines that start after the leading widget.
class GroupedList extends StatelessWidget {
  const GroupedList({super.key, required this.rows, this.leadingSize = 32});

  final List<ListRow> rows;

  /// Width of the rows' leading widget, so dividers line up with the text.
  final double leadingSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Brand.card(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(indent: rows[i].leading == null ? 16 : 28 + leadingSize),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: Brand.rowTitle),
                    if (subtitle != null) Text(subtitle!, style: Brand.sub),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              if (onTap != null && trailing == null) const Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}

class Chevron extends StatelessWidget {
  const Chevron({super.key});

  @override
  Widget build(BuildContext context) => Icon(Icons.chevron_right_rounded, color: Brand.ink3, size: 22);
}

/// Small rounded square behind a row icon.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, Color? background, Color? color, this.size = 32})
      // ignore: prefer_initializing_formals
      : _background = background,
        // ignore: prefer_initializing_formals
        _color = color,
        _tone = _Tone.primary;

  const IconTile.neutral(this.icon, {super.key, this.size = 32})
      : _background = null,
        _color = null,
        _tone = _Tone.neutral;

  const IconTile.gold(this.icon, {super.key, this.size = 32})
      : _background = null,
        _color = null,
        _tone = _Tone.accent;

  const IconTile.ok(this.icon, {super.key, this.size = 32})
      : _background = null,
        _color = null,
        _tone = _Tone.ok;

  const IconTile.danger(this.icon, {super.key, this.size = 32})
      : _background = null,
        _color = null,
        _tone = _Tone.danger;

  final IconData icon;
  final Color? _background;
  final Color? _color;
  final _Tone _tone;

  // Resolved at build time so tiles follow the light/dark palette.
  Color get background =>
      _background ??
      switch (_tone) {
        _Tone.primary => Brand.primarySoft,
        _Tone.neutral => Brand.surface2,
        _Tone.accent => Brand.accentSoft,
        _Tone.ok => Brand.okSoft,
        _Tone.danger => Brand.dangerSoft,
      };

  Color get color =>
      _color ??
      switch (_tone) {
        _Tone.primary => Brand.primaryText,
        _Tone.neutral => Brand.ink2,
        _Tone.accent => Brand.accentText,
        _Tone.ok => Brand.ok,
        _Tone.danger => Brand.danger,
      };
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

enum _Tone { primary, neutral, accent, ok, danger }
