import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  /// Bold serif used for titles, like the reference design.
  static TextStyle heading({double size = 22, Color color = AppColors.forest}) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.forest,
        onPrimary: AppColors.cream,
        secondary: AppColors.orange,
        onSecondary: AppColors.forest,
        tertiary: AppColors.emerald,
        onTertiary: Colors.white,
        surface: Colors.white,
        onSurface: AppColors.ink,
        error: AppColors.danger,
        onError: Colors.white,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.cream,
  textTheme: base.textTheme.apply(
  fontFamily: GoogleFonts.poppins().fontFamily,
  bodyColor: AppColors.ink,
  displayColor: AppColors.ink,
),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.cream),
        titleTextStyle: heading(size: 20, color: AppColors.cream),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.cream,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.forest,
        contentTextStyle: TextStyle(color: AppColors.cream),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Small bag-with-tick logo mark. Use onDark: true on dark backgrounds.
class LogoMark extends StatelessWidget {
  final double size;
  final bool onDark;
  const LogoMark({super.key, this.size = 72, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onDark ? AppColors.emerald : AppColors.forest,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shopping_bag_rounded, color: AppColors.orange, size: size * 0.55),
          Padding(
            padding: EdgeInsets.only(top: size * 0.12),
            child: Icon(Icons.check_rounded, color: AppColors.forest, size: size * 0.26),
          ),
        ],
      ),
    );
  }
}
