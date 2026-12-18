import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../app_colors.dart'; // Imports the app colors

/// One button for the whole app.
/// accent = orange (Sell, approve), outlined = secondary action.
class AppButton extends StatelessWidget { // The app button widget; it holds no changing state
  final String label; // Holds the label (text)
  final VoidCallback? onPressed; // Holds the action when pressed (action, may be empty)
  final bool loading; // Whether it is working
  final bool accent; // Whether it uses the orange style
  final bool outlined; // Whether it only has a border
  final IconData? icon; // Holds the icon (may be empty)

  const AppButton({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.label, // The label (required)
    required this.onPressed, // The action when pressed (required)
    this.loading = false, // The loading; default: false
    this.accent = false, // The accent; default: false
    this.outlined = false, // The outlined; default: false
    this.icon, // The icon (optional)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final Color fg = outlined // Chooses the text colour
        ? AppColors.primary // Bright green for the bordered style
        : (accent ? AppColors.onAccent : AppColors.onPrimary); // Dark text on orange and on bright green

    final child = loading // Chooses what to show inside the button
        ? SizedBox( // If so: a box with a fixed size
            height: 22, // Height: 22
            width: 22, // Width: 22
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg), // A spinning loading circle
          )
        : Row( // If not: places the items side by side
            mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
            children: [ // The items inside, in order
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)], // Adds the icon and a small space, if there is an icon
              Flexible(child: Text(label, textAlign: TextAlign.center)), // Lets the child shrink to fit
            ],
          );

    if (outlined) { // For the bordered style
      return OutlinedButton( // Returns the widget: a button with only a border
        style: OutlinedButton.styleFrom( // The look of the button
          minimumSize: const Size.fromHeight(50), // Full width, 50 high
          foregroundColor: AppColors.primary, // Text and icon colour: bright green
          side: const BorderSide(color: AppColors.primary), // The line around the shape
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), // A shape with rounded corners
        ),
        onPressed: loading ? null : onPressed, // What happens when the button is pressed
        child: child, // The content inside
      );
    }

    return ElevatedButton( // Returns the widget: a filled button
      style: accent // Chooses the orange or the dark green style
          ? ElevatedButton.styleFrom( // If so: a filled button
              backgroundColor: AppColors.accent, // Background colour: orange
              foregroundColor: AppColors.onAccent, // Text and icon colour: dark
            )
          : null, // If not: nothing
      onPressed: loading ? null : onPressed, // What happens when the button is pressed
      child: child, // The content inside
    );
  }
}
