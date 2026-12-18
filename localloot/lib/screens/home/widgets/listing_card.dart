<<<<<<< Updated upstream

import 'package:material_ui/material_ui.dart';
=======
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
>>>>>>> Stashed changes

import '../../../core/constants.dart'; // Imports the constants
import '../../../core/app_colors.dart'; // Imports the app colors
import '../../../core/widgets/heart_button.dart'; // Imports the heart button
import '../../../models/listing.dart'; // Imports the listing data model
import '../../listing/product_screen.dart'; // Imports the product screen

<<<<<<< Updated upstream
class ListingCard extends StatelessWidget {
  final Listing listing;

  const ListingCard({super.key, required this.listing});

  bool get _isNew =>
      DateTime.now().difference(listing.createdAt).inDays < 3;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductScreen(listing: listing),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.line.withValues(alpha: 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.forest.withValues(alpha: 0.055),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    listing.photoUrls.isEmpty
                        ? Container(
                            color: AppColors.forestSoft,
                            child: const Icon(
                              Icons.phone_android_rounded,
                              size: 58,
                              color: AppColors.forest,
                            ),
                          )
                        : Image.network(
                            listing.photoUrls.first,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: AppColors.forestSoft,
                                child: const Icon(
                                  Icons.broken_image_outlined,
                                  size: 42,
                                  color: AppColors.forest,
                                ),
                              );
                            },
                          ),

                    if (_isNew)
                      Positioned(
                        top: 12,
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.orange,
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'NEW',
                            style: TextStyle(
                              color: AppColors.forest,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),

                    Positioned(
                      top: 10,
                      right: 10,
                      child: HeartButton(
                        listingId: listing.id,
                        onPhoto: true,
                      ),
                    ),

                    Positioned(
                      bottom: 11,
                      left: 11,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: Text(
                          listing.condition,
                          style: const TextStyle(
                            color: AppColors.forest,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 11, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatRs(listing.askingPrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.forest,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 9),

                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            listing.sellerCity,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 17,
                          color: AppColors.emerald,
                        ),
                      ],
                    ),
                  ],
                ),
=======
/// One phone in the Home grid: photo, heart, "Newest" ribbon, price, name
/// and the round arrow that opens the product page.
class ListingCard extends StatelessWidget { // The listing card widget; it holds no changing state
  final Listing listing; // Holds the listing
  const ListingCard({super.key, required this.listing}); // Constructor with the values this widget needs

  bool get _isNew => DateTime.now().difference(listing.createdAt).inDays < 3; // A phone posted in the last 3 days counts as new

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return InkWell( // Returns the widget: reacts to taps with a ripple effect
      borderRadius: BorderRadius.circular(16), // Rounds the corners: radius 16
      onTap: () => Navigator.push( // What happens on a tap
        context, // Passes the current screen context
        MaterialPageRoute(builder: (_) => ProductScreen(listing: listing)), // Opens a new full screen
      ),
      child: Container( // A box that can have colour, size and padding
        decoration: BoxDecoration( // Colour, border and corners of a box
          color: AppColors.card, // Colour: dark green
          borderRadius: BorderRadius.circular(16), // Rounds the corners: radius 16
          border: Border.all(color: AppColors.line), // The line around it
        ),
        clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
        child: Column( // Places the items below one another
          children: [ // The items inside, in order
            Expanded( // Takes the space that is left
              child: Stack( // Places the items on top of one another
                fit: StackFit.expand, // How the image fills its space
                children: [ // The items inside, in order
                  listing.photoUrls.isEmpty // When there is no photo
                      ? Container(color: AppColors.raised, child: const Icon(Icons.phone_android, size: 48, color: AppColors.primary)) // If so: a box that can have colour, size and padding
                      : Image.network( // If not: shows an image
                          listing.photoUrls.first, // The first photo of the phone
                          fit: BoxFit.cover, // How the image fills its space: cover
                          errorBuilder: (_, _, _) => Container( // Shown when the image cannot load
                            color: AppColors.raised, // Colour: lighter dark green
                            child: const Icon(Icons.broken_image_outlined, color: AppColors.primary), // Shows the broken image icon
                          ),
                        ),
                  if (_isNew) // Only for new phones
                    Positioned( // Puts the child at an exact place in the stack
                      left: 0, // Distance from the left: 0
                      top: 10, // Distance from the top: 10
                      child: Container( // A box that can have colour, size and padding
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), // Space inside, around the content
                        decoration: const BoxDecoration( // Colour, border and corners of a box
                          color: AppColors.accent, // Colour: orange
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(8)), // Rounds the corners
                        ),
                        child: const Text('Newest', style: TextStyle(color: AppColors.onAccent, fontSize: 11, fontWeight: FontWeight.w700)), // Shows the text "Newest"
                      ),
                    ),
                  Positioned(top: 8, right: 8, child: HeartButton(listingId: listing.id, onPhoto: true)), // Puts the child at an exact place in the stack
                ],
              ),
            ),
            Padding( // Adds empty space around its child
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 10), // Space inside, around the content
              child: Row( // Places the items side by side
                children: [ // The items inside, in order
                  Expanded( // Takes the space that is left
                    child: Column( // Places the items below one another
                      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                      children: [ // The items inside, in order
                        Text(formatRs(listing.askingPrice), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), // Shows a piece of text
                        Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)), // Shows a piece of text
                        Text('${listing.condition} - ${listing.sellerCity}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)), // Shows a piece of text
                      ],
                    ),
                  ),
                  const SizedBox(width: 6), // Empty space, 6 wide
                  Container( // A box that can have colour, size and padding
                    width: 30, // Width: 30
                    height: 30, // Height: 30
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle), // Colour, border and corners of a box
                    child: const Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.onAccent), // Shows the arrow forward icon
                  ),
                ],
>>>>>>> Stashed changes
              ),
            ],
          ),
        ),
      ),
    );
  }
}
