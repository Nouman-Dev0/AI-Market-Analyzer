import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../app_colors.dart'; // Imports the app colors
import 'app_button.dart'; // Imports the app button

/// Full-screen error with a Try again button. Never show raw error codes.
class ErrorState extends StatelessWidget { // The error state widget; it holds no changing state
  final String message; // Holds the message (text)
  final VoidCallback? onRetry; // Holds the retry action (action, may be empty)

  const ErrorState({super.key, required this.message, this.onRetry}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Center( // Returns the widget: centres its child
      child: Padding( // Adds empty space around its child
        padding: const EdgeInsets.all(32), // Space inside, around the content: 32 on every side
        child: Column( // Places the items below one another
          mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
          children: [ // The items inside, in order
            const Icon(Icons.cloud_off_rounded, size: 56, color: AppColors.textMuted), // Shows the cloud off icon
            const SizedBox(height: 14), // Empty space, 14 high
            Text( // Shows a piece of text
              message, // Shows the message
              textAlign: TextAlign.center, // How the text lines up: center
              style: const TextStyle(fontSize: 15, color: AppColors.text), // Size, weight and colour of the text
            ),
            if (onRetry != null) ...[ // Shows the retry button only when retrying is possible
              const SizedBox(height: 18), // Empty space, 18 high
              SizedBox( // A box with a fixed size
                width: 200, // Width: 200
                child: AppButton(label: 'Try again', onPressed: onRetry, outlined: true), // The app's standard button
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Short message box inside a screen (form errors, info notes).
class InlineMessage extends StatelessWidget { // The inline message widget; it holds no changing state
  final String text; // Holds the text (text)
  final bool isError; // Whether it is an error

  const InlineMessage({super.key, required this.text, this.isError = true}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final Color color = isError ? AppColors.danger : AppColors.primary; // Red for errors, bright green for information
    return Container( // Returns the widget: a box that can have colour, size and padding
      width: double.infinity, // Width: all the space there is
      margin: const EdgeInsets.only(bottom: 14), // Space outside the box
      padding: const EdgeInsets.all(12), // Space inside, around the content: 12 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: isError ? AppColors.dangerSoft : AppColors.primarySoft, // Colour
        borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
        border: Border.all(color: color.withValues(alpha: 0.4)), // The line around it
      ),
      child: Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Icon(isError ? Icons.error_outline : Icons.info_outline, color: color, size: 20), // Shows an icon
          const SizedBox(width: 10), // Empty space, 10 wide
          Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 13.5))), // Takes the space that is left
        ],
      ),
    );
  }
}
