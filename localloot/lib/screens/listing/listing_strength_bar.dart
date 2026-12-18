import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../../core/app_colors.dart'; // Imports the app colors

/// "Listing strength" bar at the top of the Sell form. It goes up as the
/// seller fills in optional details.
class ListingStrengthBar extends StatelessWidget { // The listing strength bar widget; it holds no changing state
  final double strength; // 0 to 100
  final String tip; // Holds the tip (text)

  const ListingStrengthBar({super.key, required this.strength, required this.tip}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          Row( // Places the items side by side
            children: [ // The items inside, in order
              const Text('Listing strength', style: TextStyle(fontWeight: FontWeight.w600)), // Shows the text "Listing strength"
              const Spacer(), // Pushes the next item to the far side
              Text('${strength.round()}%', style: const TextStyle(fontWeight: FontWeight.w700)), // Shows a piece of text
            ],
          ),
          const SizedBox(height: 8), // Empty space, 8 high
          ClipRRect( // Cuts the child to rounded corners
            borderRadius: BorderRadius.circular(8), // Rounds the corners: radius 8
            child: LinearProgressIndicator( // A horizontal progress bar
              value: strength / 100, // The current value
              minHeight: 8, // Smallest height: 8
              backgroundColor: AppColors.raised, // Background colour: lighter dark green
              color: strength >= 80 ? AppColors.primary : AppColors.accent, // Colour
            ),
          ),
          const SizedBox(height: 8), // Empty space, 8 high
          Text(tip, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)), // Shows a piece of text
        ],
      ),
    );
  }
}
