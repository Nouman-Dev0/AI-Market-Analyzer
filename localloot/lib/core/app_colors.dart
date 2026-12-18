import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

/// Every colour in the app lives here. The app uses a dark theme.
/// Text rule: cream text on the dark surfaces (background, card, raised),
/// dark text on the bright ones (primary green, orange accent).
class AppColors { // Defines the type "app colors"
  static const Color background = Color(0xFF0F1A15); // near-black green: page background
  static const Color card = Color(0xFF1A2A22); // dark green: cards, top bar, bottom bar
  static const Color raised = Color(0xFF243830); // lighter dark green: raised surfaces, dialogs, messages
  static const Color primary = Color(0xFF4CAF82); // bright green: buttons, links, prices, highlights
  static const Color onPrimary = Color(0xFF0F1A15); // dark text and icons on bright green
  static const Color accent = Color(0xFFF28C3A); // orange: Sell button, badges
  static const Color onAccent = Color(0xFF0F1A15); // dark text and icons on orange
  static const Color text = Color(0xFFF6EFDF); // cream: main text
  static const Color textMuted = Color(0xFFB8B2A0); // muted cream: small details
  static const Color line = Color(0xFF33473D); // soft green-grey: borders
  static const Color danger = Color(0xFFFF6B5E); // soft red: errors and delete buttons
  static const Color splash = Color(0xFFFAF8F4); // background of the logo images

  // Deal verdict colours (used by the report screen)
  static const Color verdictGreen = primary; // Green for a "Must Buy" verdict
  static const Color verdictAmber = accent; // Orange for warnings
  static const Color verdictRed = danger; // Red for "Not Recommended"
  static const Color verdictGrey = textMuted; // Grey for "Insufficient Information"

  static const Color primarySoft = Color(0x264CAF82); // Light see-through green
  static const Color accentSoft = Color(0x33F28C3A); // Light see-through orange
  static const Color dangerSoft = Color(0x26FF6B5E); // Light see-through red, behind error messages
  static const Color mutedSoft = Color(0x22B8B2A0); // Light see-through grey, behind "Sold" labels
}
