import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

/// One full set of colours. The app has two: [AppPalette.dark] and [AppPalette.light].
class AppPalette { // Holds every colour of one theme
  final Color background; // page background
  final Color card; // cards, top bar, bottom bar
  final Color raised; // raised surfaces, dialogs, messages
  final Color primary; // buttons, links, prices, highlights
  final Color onPrimary; // text and icons on the primary colour
  final Color accent; // Sell button, badges
  final Color onAccent; // text and icons on the accent colour
  final Color text; // main text
  final Color textMuted; // small details
  final Color line; // borders
  final Color danger; // errors and delete buttons
  final Color primarySoft; // see-through primary
  final Color accentSoft; // see-through accent
  final Color dangerSoft; // see-through red, behind error messages
  final Color mutedSoft; // see-through grey, behind "Sold" labels
  final Color verdictGreen; // "Must Buy" verdict
  final Color verdictAmber; // warnings
  final Color shadow; // base colour of shadows

  const AppPalette({ // Constructor
    required this.background,
    required this.card,
    required this.raised,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.textMuted,
    required this.line,
    required this.danger,
    required this.primarySoft,
    required this.accentSoft,
    required this.dangerSoft,
    required this.mutedSoft,
    required this.verdictGreen,
    required this.verdictAmber,
    required this.shadow,
  });

  /// Graphite + Emerald (dark)
  static const dark = AppPalette(
    background: Color(0xFF0F1115), // deep graphite
    card: Color(0xFF171A21), // graphite
    raised: Color(0xFF21252E), // lighter graphite
    primary: Color(0xFF34D399), // emerald
    onPrimary: Color(0xFF0F1115),
    accent: Color(0xFFFBBF24), // amber
    onAccent: Color(0xFF0F1115),
    text: Color(0xFFF3F4F6), // soft white
    textMuted: Color(0xFF9CA3AF), // cool grey
    line: Color(0xFF2A2F3A), // graphite grey
    danger: Color(0xFFF87171), // soft red
    primarySoft: Color(0x2634D399),
    accentSoft: Color(0x33FBBF24),
    dangerSoft: Color(0x26F87171),
    mutedSoft: Color(0x229CA3AF),
    verdictGreen: Color(0xFF34D399),
    verdictAmber: Color(0xFFFBBF24),
    shadow: Color(0xFF000000),
  );

  /// Graphite + Emerald (light)
  static const light = AppPalette(
    background: Color(0xFFF3F5F4), // soft cool grey-green page
    card: Color(0xFFFFFFFF), // white cards
    raised: Color(0xFFE8EDEA), // light grey-green: dialogs, chips
    primary: Color(0xFF047857), // deep emerald (readable on white)
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFD97706), // deep amber
    onAccent: Color(0xFF111827),
    text: Color(0xFF111827), // near-black
    textMuted: Color(0xFF6B7280), // grey
    line: Color(0xFFDDE3E0), // soft border
    danger: Color(0xFFDC2626), // red
    primarySoft: Color(0x1F047857),
    accentSoft: Color(0x33D97706),
    dangerSoft: Color(0x1FDC2626),
    mutedSoft: Color(0x226B7280),
    verdictGreen: Color(0xFF047857),
    verdictAmber: Color(0xFFD97706),
    shadow: Color(0xFF1F2937),
  );
}

/// Every colour in the app lives here. Screens keep using AppColors.text,
/// AppColors.card and so on; the values follow the theme that is on now.
/// [isDark] is set by ThemeController (core/theme_controller.dart).
class AppColors { // Defines the type "app colors"
  static bool isDark = true; // True while the dark theme is on

  static AppPalette get _p => isDark ? AppPalette.dark : AppPalette.light; // The palette that is on now

  static Color get background => _p.background; // page background
  static Color get card => _p.card; // cards, top bar, bottom bar
  static Color get raised => _p.raised; // raised surfaces, dialogs, messages
  static Color get primary => _p.primary; // buttons, links, prices, highlights
  static Color get onPrimary => _p.onPrimary; // text and icons on primary
  static Color get accent => _p.accent; // Sell button, badges
  static Color get onAccent => _p.onAccent; // text and icons on accent
  static Color get text => _p.text; // main text
  static Color get textMuted => _p.textMuted; // small details
  static Color get line => _p.line; // borders
  static Color get danger => _p.danger; // errors and delete buttons
  static Color get shadow => _p.shadow; // base colour of shadows

  static const Color splash = Color(0xFFFAF8F4); // background of the logo images (same in both themes)

  // Deal verdict colours (used by the report screen).
  static Color get verdictGreen => _p.verdictGreen; // Green for a "Must Buy" verdict
  static Color get verdictAmber => _p.verdictAmber; // Amber for warnings
  static Color get verdictRed => _p.danger; // Red for "Not Recommended"
  static Color get verdictGrey => _p.textMuted; // Grey for "Insufficient Information"

  static Color get primarySoft => _p.primarySoft; // Light see-through primary
  static Color get accentSoft => _p.accentSoft; // Light see-through accent
  static Color get dangerSoft => _p.dangerSoft; // Light see-through red
  static Color get mutedSoft => _p.mutedSoft; // Light see-through grey
}