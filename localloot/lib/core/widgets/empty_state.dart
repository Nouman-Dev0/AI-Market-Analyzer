import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../app_colors.dart'; // Imports the app colors
import 'app_button.dart'; // Imports the app button

/// Icon + one friendly line + optional button, for any empty list.
class EmptyState extends StatelessWidget { // The empty state widget; it holds no changing state
  final IconData icon; // Holds the icon
  final String message; // Holds the message (text)
  final String? actionLabel; // Holds the action label (text, may be empty)
  final VoidCallback? onAction; // What the button does (may be empty)

  const EmptyState({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.icon, // The icon (required)
    required this.message, // The message (required)
    this.actionLabel, // The action label (optional)
    this.onAction, // What the button does (optional)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Center( // Returns the widget: centres its child
      child: Padding( // Adds empty space around its child
        padding: const EdgeInsets.all(32), // Space inside, around the content: 32 on every side
        child: Column( // Places the items below one another
          mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
          children: [ // The items inside, in order
            Icon(icon, size: 56, color: AppColors.textMuted), // Shows an icon
            const SizedBox(height: 14), // Empty space, 14 high
            Text( // Shows a piece of text
              message, // Shows the message
              textAlign: TextAlign.center, // How the text lines up: center
              style: TextStyle(fontSize: 15, color: AppColors.textMuted), // Size, weight and colour of the text
            ),
            if (actionLabel != null && onAction != null) ...[ // Shows a button only when there is an action
              const SizedBox(height: 18), // Empty space, 18 high
              SizedBox( // A box with a fixed size
                width: 200, // Width: 200
                child: AppButton(label: actionLabel!, onPressed: onAction, accent: true), // The app's standard button
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small coloured label such as "Active", "Sold", "Action needed".
class StatusChip extends StatelessWidget { // The status chip widget; it holds no changing state
  final String label; // Holds the label (text)
  final Color? background; // Holds the background (empty = the default)
  final Color? foreground; // Holds the foreground (empty = the default)

  const StatusChip({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.label, // The label (required)
    this.background, // The background; default: AppColors.primarySoft
    this.foreground, // The foreground; default: AppColors.primary
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), // Space inside, around the content
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: background ?? AppColors.primarySoft, // Colour
        borderRadius: BorderRadius.circular(20), // Rounds the corners: radius 20
      ),
      child: Text( // Shows a piece of text
        label, // Shows the label
        style: TextStyle(color: foreground ?? AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600), // Size, weight and colour of the text
      ),
    );
  }
}