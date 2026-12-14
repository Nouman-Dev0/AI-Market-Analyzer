import 'package:material_ui/material_ui.dart';

/// Every colour in the app lives here. Text rule: light text on dark
/// surfaces (forest, emerald), dark text on light ones (cream, white, orange).
class AppColors {
  static const Color forest = Color(0xFF0F3D2E); // top bar, buttons, headings
  static const Color emerald = Color(0xFF1F9D6B); // selected chips, highlights
  static const Color cream = Color(0xFFF4EBD6); // page background
  static const Color splash = Color(0xFFFAF8F4); // background of the logo images
  static const Color orange = Color(0xFFF9A03F); // Sell button, badges
  static const Color ink = Color(0xFF1A2A24); // main text on light surfaces
  static const Color muted = Color(0xFF5B6B63); // small details
  static const Color line = Color(0xFFDCD3BD); // borders
  static const Color danger = Color(0xFFC62828);

  // Deal verdict colours (used by the report screen)
  static const Color verdictGreen = Color(0xFF1B8A3A);
  static const Color verdictAmber = Color(0xFFB26A00);
  static const Color verdictRed = Color(0xFFC62828);
  static const Color verdictGrey = Color(0xFF5B6B63);

  static const Color forestSoft = Color(0x1A0F3D2E);
  static const Color emeraldSoft = Color(0x261F9D6B);
  static const Color orangeSoft = Color(0x40F9A03F);
}
