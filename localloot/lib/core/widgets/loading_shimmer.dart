import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:shimmer/shimmer.dart'; // Imports the loading shimmer effect

import '../app_colors.dart'; // Imports the app colors

/// Grey animated placeholder used instead of a spinner on full screens.
class ShimmerBox extends StatelessWidget { // The shimmer box widget; it holds no changing state
  final double? width; // Holds the width (number, may be empty)
  final double height; // Holds the height (number)
  final double radius; // Holds the radius (number)

  const ShimmerBox({super.key, this.width, required this.height, this.radius = 8}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Shimmer.fromColors( // Adds a moving shine while loading
      baseColor: AppColors.card, // The main dark green colour
      highlightColor: AppColors.raised, // The lighter colour that moves across
      child: Container( // A box that can have colour, size and padding
        width: width, // Width
        height: height, // Height
        decoration: BoxDecoration( // Colour, border and corners of a box
          color: AppColors.card, // Colour: dark green
          borderRadius: BorderRadius.circular(radius), // Rounds the corners
        ),
      ),
    );
  }
}

/// A list of placeholder rows shaped like listing / order cards.
class ListShimmer extends StatelessWidget { // The list shimmer widget; it holds no changing state
  final int count; // Holds the count (whole number)
  const ListShimmer({super.key, this.count = 5}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return ListView.separated( // Returns the widget: a scrolling list
      padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
      physics: const NeverScrollableScrollPhysics(), // How scrolling behaves
      itemCount: count, // How many items there are
      separatorBuilder: (_, _) => const SizedBox(height: 14), // Builds the space between items
      itemBuilder: (_, _) => Row( // Builds one item
        children: [ // The items inside, in order
          const ShimmerBox(width: 80, height: 80, radius: 12), // Grey box in place of the photo
          const SizedBox(width: 12), // Empty space, 12 wide
          Expanded( // Takes the space that is left
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: const [ // The items inside, in order
                ShimmerBox(height: 14), // Grey line in place of the title
                SizedBox(height: 10), // Empty space, 10 high
                ShimmerBox(width: 110, height: 12), // Shorter line in place of the price
                SizedBox(height: 10), // Empty space, 10 high
                ShimmerBox(width: 70, height: 12), // Small line in place of the city
              ],
            ),
          ),
        ],
      ),
    );
  }
}
