import 'package:flutter/services.dart' show SystemUiOverlayStyle; // Imports the status bar style
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:google_fonts/google_fonts.dart'; // Imports Google Fonts

import 'app_colors.dart'; // Imports the app colors

class AppTheme { // Defines the type "app theme"
  /// Bold serif used for titles, like the reference design.
  static TextStyle heading({double size = 22, Color? color}) => // Text style for headings; size and colour can be changed
      GoogleFonts.playfairDisplay( // Uses the Playfair Display font
        fontSize: size, // Text size
        fontWeight: FontWeight.w700, // How bold the text is: weight 700
        color: color ?? AppColors.text, // Colour (the text colour of the current theme)
      );

  /// The theme for the mode that is on now (light or dark).
  /// Every colour comes from AppColors, which follows ThemeController.
  static ThemeData get current { // Builds the theme of the app for the current mode
    final brightness = AppColors.isDark ? Brightness.dark : Brightness.light; // Light or dark
    final base = ThemeData( // Starts from a basic Flutter theme
      useMaterial3: true, // Uses the newest Material design
      brightness: brightness, // Tells Flutter if this is a light or a dark theme
      colorScheme: ColorScheme( // The main colours of the theme
        brightness: brightness, // Light or dark
        primary: AppColors.primary, // The main colour: bright green
        onPrimary: AppColors.onPrimary, // Colour of text on the main colour
        secondary: AppColors.accent, // The second colour: orange
        onSecondary: AppColors.onAccent, // Colour of text on the second colour
        tertiary: AppColors.primary, // The third colour: bright green
        onTertiary: AppColors.onPrimary, // Colour of text on the third colour
        surface: AppColors.card, // Colour of cards and sheets
        onSurface: AppColors.text, // Colour of normal text
        onSurfaceVariant: AppColors.textMuted, // Colour of hints and small details
        surfaceContainerLowest: AppColors.background, // Lowest surface: same as the page
        surfaceContainerLow: AppColors.card, // Low surfaces, such as cards
        surfaceContainer: AppColors.card, // Normal surfaces, such as menus
        surfaceContainerHigh: AppColors.raised, // High surfaces, such as dialogs
        surfaceContainerHighest: AppColors.raised, // Highest surfaces
        outline: AppColors.line, // Colour of borders
        outlineVariant: AppColors.line, // Colour of dividers
        error: AppColors.danger, // Colour for errors
        onError: AppColors.background, // Colour of text on an error
      ),
    );

    return base.copyWith( // Copies the basic theme with these changes
      scaffoldBackgroundColor: AppColors.background, // Page background: near-black green
      textTheme: base.textTheme.apply( // Changes all text styles at once
        fontFamily: GoogleFonts.poppins().fontFamily, // Uses the Poppins font for normal text
        bodyColor: AppColors.text, // Normal text: cream
        displayColor: AppColors.text, // Large text: cream
      ),
      appBarTheme: AppBarTheme( // Look of every top bar
        backgroundColor: AppColors.card, // Background colour: dark green
        foregroundColor: AppColors.text, // Text and icon colour: cream
        surfaceTintColor: Colors.transparent, // Keeps the bar the same colour while scrolling
        systemOverlayStyle: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark, // Status bar icons: light on dark, dark on light
        elevation: 0, // Size of the shadow: 0
        centerTitle: false, // The title is on the left
        iconTheme: IconThemeData(color: AppColors.text), // Cream icons in the top bar
        titleTextStyle: heading(size: 20, color: AppColors.text), // Cream heading style in the top bar
      ),
      elevatedButtonTheme: ElevatedButtonThemeData( // Look of every filled button
        style: ElevatedButton.styleFrom( // The look of the button
          backgroundColor: AppColors.primary, // Background colour: bright green
          foregroundColor: AppColors.onPrimary, // Text and icon colour: dark
          disabledBackgroundColor: AppColors.raised, // Background of a button that cannot be pressed
          disabledForegroundColor: AppColors.textMuted, // Text of a button that cannot be pressed
          minimumSize: const Size.fromHeight(50), // Full width, 50 high
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), // A shape with rounded corners
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15), // Semi-bold button text, size 15
        ),
      ),
      cardTheme: CardThemeData( // Look of every card
        color: AppColors.card, // Card colour: dark green
        surfaceTintColor: Colors.transparent, // No extra tint on cards
      ),
      dialogTheme: DialogThemeData( // Look of every pop-up dialog
        backgroundColor: AppColors.raised, // Dialog colour: lighter dark green
        surfaceTintColor: Colors.transparent, // No extra tint on dialogs
      ),
      bottomSheetTheme: BottomSheetThemeData( // Look of every sheet that slides up from the bottom
        backgroundColor: AppColors.card, // Sheet colour: dark green
        surfaceTintColor: Colors.transparent, // No extra tint on sheets
      ),
      dividerTheme: DividerThemeData(color: AppColors.line), // Colour of divider lines
      snackBarTheme: SnackBarThemeData( // Look of the messages at the bottom
        backgroundColor: AppColors.raised, // Background colour: lighter dark green
        contentTextStyle: TextStyle(color: AppColors.text), // Cream message text
        actionTextColor: AppColors.primary, // Colour of the button inside a message
        behavior: SnackBarBehavior.floating, // The message floats above the bottom bar
      ),
    );
  }
}

/// The app logo in a circle.
class LogoMark extends StatelessWidget { // The logo mark widget; it holds no changing state
  final double size; // Holds the size (number)
  const LogoMark({super.key, this.size = 72}); // Constructor with the values this widget needs

  static const image = AssetImage('assets/images/logo.png'); // The logo file inside the app

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return ClipOval( // Returns the widget: cuts the child to a circle
      child: Image( // Shows an image
        image: image, // Uses the image defined above
        width: size, // Width
        height: size, // Height
        filterQuality: FilterQuality.medium, // Quality when the image is resized: medium
        excludeFromSemantics: true, // the app name is always next to it
      ),
    );
  }
}