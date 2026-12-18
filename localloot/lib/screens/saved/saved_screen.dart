import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

<<<<<<< Updated upstream
import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/heart_button.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/listing.dart';
import '../../providers/listing_provider.dart';
import '../listing/product_screen.dart' hide StatusChip;
import '../orders/buy_request_sheet.dart';
import 'compare_screen.dart';
=======
import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../core/widgets/heart_button.dart'; // Imports the heart button
import '../../core/widgets/loading_shimmer.dart'; // Imports the loading shimmer
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/listing_provider.dart'; // Imports the listing provider
import '../listing/product_screen.dart'; // Imports the product screen
import '../orders/buy_request_sheet.dart'; // Imports the buy request sheet
import 'compare_screen.dart'; // Imports the compare screen
>>>>>>> Stashed changes

/// Saved tab: phones the user hearted. "Compare" lets them tick 2 or 3
/// phones and see them side by side.
class SavedScreen extends StatefulWidget { // The saved screen widget; it can change while open
  const SavedScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<SavedScreen> createState() => _SavedScreenState(); // Creates the state object for this widget
}

class _SavedScreenState extends State<SavedScreen> { // The changing state of the saved screen
  bool _selecting = false; // Remembers "selecting"; starts as no
  final Set<String> _selected = {}; // Ids of the ticked phones

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<ListingProvider>().loadSaved(); // If still open: load saved
    });
  }

  void _toggleSelecting() { // Switches the compare mode on or off
    setState(() { // Changes the values and redraws the screen
      _selecting = !_selecting; // Changes the mode
      _selected.clear(); // Removes all ticks
    });
  }

  void _tap(Listing l) { // Runs when a phone is tapped
    if (!_selecting) { // In normal mode
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(listing: l))); // Opens the page of this phone
      return; // Stops here
    }
    setState(() { // Changes the values and redraws the screen
      if (_selected.contains(l.id)) { // If it was ticked already
        _selected.remove(l.id); // Removes the tick
      } else if (_selected.length >= 3) { // No more than three can be compared
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You can compare up to 3 phones.'))); // Tells the user about the limit
      } else { // Otherwise
        _selected.add(l.id); // Ticks the phone
      }
    });
  }

  void _compare(List<Listing> saved) { // Opens the comparison
    final picked = saved.where((l) => _selected.contains(l.id)).toList(); // The ticked phones
    Navigator.push(context, MaterialPageRoute(builder: (_) => CompareScreen(listings: picked))); // Opens the compare screen
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final saved = lp.saved; // The saved phones

    Widget body; // Holds the body
    if (lp.savedLoading && saved.isEmpty) { // While loading for the first time
      body = const ListShimmer(); // Shows grey boxes
    } else if (lp.savedError != null && saved.isEmpty) { // When loading failed and there is nothing to show
      body = ErrorState(message: lp.savedError!, onRetry: lp.loadSaved); // Shows the error with a retry button
    } else { // Otherwise
      body = RefreshIndicator( // Lets the user pull down to reload
        onRefresh: lp.loadSaved, // What happens when the user pulls to refresh
        child: saved.isEmpty // Shows a message when nothing is saved
            ? ListView( // If so: a scrolling list
                children: const [ // The items inside, in order
                  SizedBox(height: 60), // Empty space, 60 high
                  EmptyState(icon: Icons.favorite_border, message: 'Tap the heart on any phone to save it here.'), // Shown when there is nothing to list
                ],
              )
            : ListView.separated( // If not: a scrolling list
                padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
                itemCount: saved.length, // How many items there are
                separatorBuilder: (_, _) => const SizedBox(height: 12), // Builds the space between items
                itemBuilder: (_, i) => _SavedCard( // Builds one item
                  listing: saved[i], // Sets the listing
                  selecting: _selecting, // Whether the compare mode is on
                  selected: _selected.contains(saved[i].id), // Whether it is selected
                  onTap: () => _tap(saved[i]), // What happens on a tap
                ),
              ),
      );
    }

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar( // The bar at the top of the screen
        title: Text(_selecting ? 'Pick 2 or 3 phones' : 'Saved'), // Shows a piece of text
        actions: [ // The buttons of the dialog or bar
          if (saved.length >= 2) // Comparing needs at least two phones
            TextButton( // A button that looks like plain text
              onPressed: _toggleSelecting, // What happens when the button is pressed
              child: Text( // Shows a piece of text
                _selecting ? 'Cancel' : 'Compare', // The text of the button
                style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700), // Size, weight and colour of the text
              ),
            ),
        ],
      ),
      body: body, // The main content of the page
      bottomNavigationBar: _selecting // Shows the compare button in compare mode
          ? SafeArea( // If so: keeps content away from the notch and system bars
              child: Padding( // Adds empty space around its child
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), // Space inside, around the content
                child: AppButton( // The app's standard button
                  label: 'Compare ${_selected.length} phones', // The label
                  accent: true, // Uses the orange style: yes
                  onPressed: _selected.length >= 2 ? () => _compare(saved) : null, // What happens when the button is pressed
                ),
              ),
            )
          : null, // If not: nothing
    );
  }
}

class _SavedCard extends StatelessWidget { // The saved card widget; it holds no changing state
  final Listing listing; // Holds the listing
  final bool selecting; // Whether phones are being chosen to compare
  final bool selected; // Whether it is selected
  final VoidCallback onTap; // Holds the action on a tap (action)

  const _SavedCard({ // Constructor; its values are listed below
    required this.listing, // The listing (required)
    required this.selecting, // The selecting (required)
    required this.selected, // The selected (required)
    required this.onTap, // The action on a tap (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final gone = listing.status == ListingStatus.sold; // Whether the phone is sold

    return InkWell( // Returns the widget: reacts to taps with a ripple effect
      borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
      onTap: onTap, // What happens on a tap
      child: Opacity( // Makes the child partly transparent
        opacity: gone ? 0.6 : 1, // Paler when it is sold
        child: Container( // A box that can have colour, size and padding
          padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
          decoration: BoxDecoration( // Colour, border and corners of a box
            color: AppColors.card, // Colour: dark green
            borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
            border: Border.all(color: selected ? AppColors.primary : AppColors.line, width: selected ? 2 : 1), // The line around it
          ),
          child: Row( // Places the items side by side
            children: [ // The items inside, in order
              if (selecting) // In compare mode
                Padding( // Adds empty space around its child
                  padding: const EdgeInsets.only(right: 8), // Space inside, around the content
                  child: Icon( // Shows an icon
                    selected ? Icons.check_circle : Icons.radio_button_unchecked, // A tick or an empty circle
                    color: selected ? AppColors.primary : AppColors.textMuted, // Colour
                  ),
                ),
              ClipRRect( // Cuts the child to rounded corners
                borderRadius: BorderRadius.circular(10), // Rounds the corners: radius 10
                child: SizedBox( // A box with a fixed size
                  width: 80, // Width: 80
                  height: 80, // Height: 80
                  child: listing.photoUrls.isEmpty // Shows an icon when there is no photo
                      ? Container(color: AppColors.raised, child: const Icon(Icons.phone_android, color: AppColors.primary)) // If so: a box that can have colour, size and padding
                      : Image.network( // If not: shows an image
                          listing.photoUrls.first, // The first photo of the phone
                          fit: BoxFit.cover, // How the image fills its space: cover
                          errorBuilder: (_, _, _) => Container(color: AppColors.raised), // Shown when the image cannot load
                        ),
                ),
              ),
              const SizedBox(width: 12), // Empty space, 12 wide
              Expanded( // Takes the space that is left
                child: Column( // Places the items below one another
                  crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                  children: [ // The items inside, in order
                    Text(listing.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
                    const SizedBox(height: 2), // Empty space, 2 high
                    Text(formatRs(listing.askingPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)), // Shows a piece of text
                    const SizedBox(height: 4), // Empty space, 4 high
                    if (gone) // When it is sold
                      const StatusChip(label: 'No longer available', background: AppColors.mutedSoft, foreground: AppColors.textMuted) // A small coloured label
                    else if (kOrdersEnabled && !selecting) // If not, the order button may be shown
                      TextButton( // A button that looks like plain text
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap), // A button that looks like plain text
                        onPressed: () => showBuyRequestSheet(context, listing), // What happens when the button is pressed
                        child: const Text('Buy request', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)), // Shows the text "Buy request"
                      ),
                  ],
                ),
              ),
              if (!selecting) HeartButton(listingId: listing.id, onPhoto: true), // The heart, outside the compare mode
            ],
          ),
        ),
      ),
    );
  }
}
