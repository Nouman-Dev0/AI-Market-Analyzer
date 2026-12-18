import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../providers/listing_provider.dart'; // Imports the listing provider
import '../app_colors.dart'; // Imports the app colors

/// The save (favourite) heart. Used on phone cards, the product page and Saved.
/// onPhoto: white round button that sits on top of a photo or a light card.
/// Otherwise a plain icon for the dark green app bar.
class HeartButton extends StatelessWidget { // The heart button widget; it holds no changing state
  final String listingId; // Holds the listing's id (text)
  final bool onPhoto; // Whether it is placed on a photo

  const HeartButton({super.key, required this.listingId, this.onPhoto = false}); // Constructor with the values this widget needs

  Future<void> _toggle(BuildContext context) async { // Saves the phone, or removes it from saved
    final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final ok = await lp.toggleSaved(listingId); // Asks the provider to change it
    if (!ok) { // When it did not work
      messenger.showSnackBar(SnackBar(content: Text(lp.actionError ?? 'Could not update Saved.'))); // Shows the reason to the user
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final saved = context.select<ListingProvider, bool>((p) => p.isSaved(listingId)); // Redraws only when this phone's saved state changes
    final icon = Icon( // Builds the heart icon
      saved ? Icons.favorite : Icons.favorite_border, // A full heart when saved, an empty one otherwise
      size: 22, // Size: 22
      color: onPhoto // The colour depends on where the heart is shown
          ? (saved ? AppColors.danger : AppColors.text) // On a photo: red when saved, cream otherwise
          : (saved ? AppColors.accent : AppColors.text), // On a bar: orange when saved, cream otherwise
    );

    if (onPhoto) { // When the heart is on top of a photo
      return Material( // Returns the widget: a surface that shows ripple effects
        color: AppColors.card, // Colour: dark green
        shape: const CircleBorder(), // The outline shape
        child: InkWell( // Reacts to taps with a ripple effect
          customBorder: const CircleBorder(), // Keeps the tap effect round
          onTap: () => _toggle(context), // What happens on a tap
          child: Padding(padding: const EdgeInsets.all(7), child: icon), // Adds empty space around its child
        ),
      );
    }
    return IconButton(onPressed: () => _toggle(context), icon: icon, tooltip: saved ? 'Remove from Saved' : 'Save'); // Returns the widget: a button with only an icon
  }
}
