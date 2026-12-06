import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// One set of colors for a theme. Steadfast v2, palette C "Midnight & Dawn".
/// Source: plan/mockups/v2/v2.css.
class Palette {
  const Palette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.primaryText,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.ok,
    required this.okSoft,
    required this.danger,
    required this.dangerSoft,
    required this.hero,
  });

  final Brightness brightness;
  final Color bg, surface, surface2, line;
  final Color ink, ink2, ink3;
  final Color primary, onPrimary, primarySoft, primaryText;
  final Color accent, accentText, accentSoft;
  final Color ok, okSoft, danger, dangerSoft;
  final List<Color> hero;

  static const light = Palette(
    brightness: Brightness.light,
    bg: Color(0xFFF6F7F9),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEFF1F5),
    line: Color(0xFFE3E6EB),
    ink: Color(0xFF0E1726),
    ink2: Color(0xFF4E5869),
    ink3: Color(0xFF8A93A3),
    primary: Color(0xFF2A3170),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFEAEBF7),
    primaryText: Color(0xFF2A3170),
    accent: Color(0xFFEE8450),
    accentText: Color(0xFFA9481A),
    accentSoft: Color(0xFFFDEEE6),
    ok: Color(0xFF1F8A5B),
    okSoft: Color(0xFFE3F3EA),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFCE9E7),
    hero: [Color(0xFF2A3170), Color(0xFF40306E), Color(0xFF7C4868)],
  );

  static const dark = Palette(
    brightness: Brightness.dark,
    bg: Color(0xFF0A0F18),
    surface: Color(0xFF111827),
    surface2: Color(0xFF1A2232),
    line: Color(0x14FFFFFF),
    ink: Color(0xFFEDF1F7),
    ink2: Color(0xFFA3ADBD),
    ink3: Color(0xFF6F7A8C),
    primary: Color(0xFFA3ABFF),
    onPrimary: Color(0xFF12153A),
    primarySoft: Color(0x24A3ABFF),
    primaryText: Color(0xFFB8BEFF),
    accent: Color(0xFFFF9E6E),
    accentText: Color(0xFFFF9E6E),
    accentSoft: Color(0x21FF9E6E),
    ok: Color(0xFF4CC38A),
    okSoft: Color(0x214CC38A),
    danger: Color(0xFFF97066),
    dangerSoft: Color(0x21F97066),
    hero: [Color(0xFF232A5E), Color(0xFF36295C), Color(0xFF5E3752)],
  );
}

/// Steadfast brand tokens. Colors follow the active [Palette], so light and dark switch live.
/// Inter for the interface; Newsreader for Scripture only.
class Brand {
  Brand._();

  static Palette _p = Palette.light;
  static Palette get palette => _p;
  static bool get isDark => _p.brightness == Brightness.dark;

  /// Switches the palette. The caller rebuilds the tree (see SteadfastApp).
  static void use(Brightness b) => _p = b == Brightness.dark ? Palette.dark : Palette.light;

  // Surfaces and text.
  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get surface2 => _p.surface2;
  static Color get line => _p.line;
  static Color get ink => _p.ink;
  static Color get ink2 => _p.ink2;
  static Color get ink3 => _p.ink3;

  // Primary (midnight indigo) and accent (dawn).
  static Color get primary => _p.primary;
  static Color get onPrimary => _p.onPrimary;
  static Color get primarySoft => _p.primarySoft;
  static Color get primaryText => _p.primaryText;
  static Color get accent => _p.accent;
  static Color get accentText => _p.accentText;
  static Color get accentSoft => _p.accentSoft;

  // Status. Red is reserved for protection being off or removed.
  static Color get ok => _p.ok;
  static Color get okSoft => _p.okSoft;
  static Color get danger => _p.danger;
  static Color get dangerSoft => _p.dangerSoft;

  /// On the hero gradient and on photos: always light text.
  static const heroInk = Color(0xFFFFFFFF);
  static const heroInk2 = Color(0xB8FFFFFF);
  static const heroLine = Color(0x24FFFFFF);

  static LinearGradient get hero => LinearGradient(
        begin: const Alignment(-0.6, -1),
        end: const Alignment(0.6, 1),
        colors: _p.hero,
        stops: const [0, 0.58, 1],
      );

  /// The covenant rainbow, now a supporting detail (splash rule, app icon).
  static const rainbow = [
    Color(0xFFE5484D),
    Color(0xFFF28C28),
    Color(0xFFF5C542),
    Color(0xFF3FA15A),
    Color(0xFF2E6FD8),
    Color(0xFF7B4FC9),
  ];

  static const radiusCard = 16.0;
  static const radiusControl = 13.0;

  /// Crisp cards: a hairline border, no drop shadow.
  static BoxDecoration card({Color? color}) => BoxDecoration(
        color: color ?? _p.surface,
        borderRadius: BorderRadius.circular(radiusCard),
        border: Border.all(color: _p.line),
      );

  /// Tests turn this off so fonts aren't fetched over the network.
  /// TODO(release): bundle Inter + Newsreader as assets instead of runtime fetching.
  static bool useWebFonts = true;

  static TextStyle _inter(TextStyle s) => useWebFonts ? GoogleFonts.inter(textStyle: s) : s;
  static TextStyle _newsreader(TextStyle s) => useWebFonts ? GoogleFonts.newsreader(textStyle: s) : s;

  /// Interface headings (Inter, tight tracking).
  static TextStyle display(double size, {Color? color, FontWeight weight = FontWeight.w700}) => _inter(
        TextStyle(fontSize: size, fontWeight: weight, color: color ?? _p.ink, height: 1.14, letterSpacing: -size * 0.028),
      );

  /// Large screen title, e.g. "Good morning".
  static TextStyle title({Color? color}) => display(30, color: color);

  /// Scripture only (Newsreader).
  static TextStyle scripture({double size = 20, Color? color, bool italic = false}) => _newsreader(
        TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w400,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          color: color ?? _p.ink,
          height: 1.38,
          letterSpacing: -size * 0.005,
        ),
      );

  /// Kept for existing call sites: a verse in a card.
  static TextStyle verse({double size = 19, Color? color}) => scripture(size: size, color: color);

  static TextStyle get headline =>
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35, letterSpacing: -0.16, color: _p.ink);
  static TextStyle get rowTitle =>
      TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.35, letterSpacing: -0.15, color: _p.ink);
  static TextStyle get body => TextStyle(fontSize: 15, height: 1.5, color: _p.ink);
  static TextStyle get sub => TextStyle(fontSize: 13, height: 1.4, color: _p.ink2);
  static TextStyle get reference =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.24, color: _p.ink3);

  /// Sentence-case group header above a list or card.
  static TextStyle get sectionLabel => TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _p.ink2);

  static ThemeData themeFor(Palette p) {
    final dark = p.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      scaffoldBackgroundColor: p.bg,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: ColorScheme(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: p.onPrimary,
        secondary: p.accent,
        onSecondary: dark ? p.bg : Colors.white,
        surface: p.surface,
        onSurface: p.ink,
        error: p.danger,
        onError: Colors.white,
      ),
    );
    final text = useWebFonts ? GoogleFonts.interTextTheme(base.textTheme) : base.textTheme;
    return base.copyWith(
      textTheme: text.apply(bodyColor: p.ink, displayColor: p.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: p.bg,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: _inter(TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.16, color: p.ink)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primaryText,
          minimumSize: const Size.fromHeight(44),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.16),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          backgroundColor: p.surface2,
          foregroundColor: p.ink,
          fixedSize: const Size(34, 34),
          minimumSize: const Size(34, 34),
          padding: EdgeInsets.zero,
          iconSize: 19,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard), side: BorderSide(color: p.line)),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: p.surface,
        indicatorColor: Colors.transparent,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.primaryText : p.ink3,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? p.primaryText : p.ink3),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) && dark ? p.onPrimary : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.surface2),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : p.line),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface, surfaceTintColor: p.surface),
      dialogTheme: DialogThemeData(backgroundColor: p.surface, surfaceTintColor: p.surface),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? p.surface2 : p.ink,
        contentTextStyle: TextStyle(color: dark ? p.ink : Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }

  static ThemeData theme() => themeFor(_p);
}
