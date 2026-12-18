import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../providers/listing_provider.dart'; // Imports the listing provider
import 'listing_strength_bar.dart'; // Imports the listing strength bar
import 'sell_step_condition.dart'; // Imports the sell step condition
import 'sell_step_phone.dart'; // Imports the sell step phone
import 'sell_step_photos.dart'; // Imports the sell step photos

/// Three-step Sell form. Pass [existing] to edit a listing instead.
class SellFormScreen extends StatefulWidget { // The sell form screen widget; it can change while open
  final Listing? existing; // Holds the existing (may be empty)
  const SellFormScreen({super.key, this.existing}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  State<SellFormScreen> createState() => _SellFormScreenState(); // Creates the state object for this widget
}

class _SellFormScreenState extends State<SellFormScreen> { // The changing state of the sell form screen
  static const _stepTitles = ['Phone details', 'Condition and price', 'Photos and post']; // The titles of the three steps

  late final ListingDraft _draft; // Holds the unsaved form values
  final _keys = [GlobalKey<FormState>(), GlobalKey<FormState>(), GlobalKey<FormState>()]; // One form key for each step
  int _step = 0; // The step that is open, counted from 0
  String? _photoError; // Holds the photo error (text, may be empty)

  bool get _editing => widget.existing != null; // Whether an existing listing is being edited

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    _draft = _editing ? ListingDraft.fromListing(widget.existing!) : ListingDraft(); // Starts with the old values, or with an empty form
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<ListingProvider>().actionError = null; // Clears the old error, if still open
    });
  }

  void _refresh() => setState(() => _photoError = null); // Redraws and removes the photo error

  Future<void> _next() async { // Handles "next" when the user asks for it
    if (!_keys[_step].currentState!.validate()) return; // Stops if this step is not filled in correctly
    if (_step < 2) { // When this is not the last step
      setState(() => _step++); // Goes to the next step
      return; // Stops here
    }
    await _submit(); // Posts the listing
  }

  Future<void> _submit() async { // Handles "submit" when the user asks for it
    if (_draft.photoCount < kMinPhotos) { // When there are too few photos
      setState(() => _photoError = 'Add at least $kMinPhotos photos.'); // Updates "photo error" and redraws
      return; // Stops here
    }
    if (!_draft.aiConsent) { // When the AI notice was not accepted
      setState(() => _photoError = 'Please tick the box to confirm your details.'); // Updates "photo error" and redraws
      return; // Stops here
    }
    setState(() => _photoError = null); // Updates "photo error" and redraws

    final seller = context.read<AuthProvider>().user; // The signed-in user is the seller
    if (seller == null) return; // Stops when the seller is missing
    final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
    final ok = _editing // Saves a change or posts a new listing
        ? await lp.updateListing(widget.existing!, _draft, seller) // Saves the changed listing
        : await lp.createListing(_draft, seller); // Posts the new listing

    if (!mounted) return; // Stops if the screen was closed meanwhile
    if (ok) { // After success
      ScaffoldMessenger.of(context).showSnackBar( // Shows a message at the bottom
        SnackBar(content: Text(_editing ? 'Listing updated.' : 'Your phone is listed.')), // A short message at the bottom of the screen
      );
      Navigator.pop(context); // Closes the screen or sheet
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final lastStep = _step == 2; // Whether this is the last step

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: Text(_editing ? 'Edit listing' : 'Sell your phone')), // The bar at the top of the screen
      body: Column( // Places the items below one another
        children: [ // The items inside, in order
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), // Space inside, around the content
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                ListingStrengthBar( // The bar that shows how complete the listing is
                  strength: _draft.strength, // The score from 0 to 100
                  tip: _draft.nextTip ?? 'Great detail. Buyers and the AI have plenty to work with.', // The next tip, or praise when nothing is missing
                ),
                const SizedBox(height: 12), // Empty space, 12 high
                Row( // Places the items side by side
                  children: [ // The items inside, in order
                    Text( // Shows a piece of text
                      'Step ${_step + 1} of 3: ${_stepTitles[_step]}', // The text to show
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), // Size, weight and colour of the text
                    ),
                  ],
                ),
                const SizedBox(height: 6), // Empty space, 6 high
                ClipRRect( // Cuts the child to rounded corners
                  borderRadius: BorderRadius.circular(8), // Rounds the corners: radius 8
                  child: LinearProgressIndicator( // A horizontal progress bar
                    value: (_step + 1) / 3, // The current value
                    minHeight: 6, // Smallest height: 6
                    backgroundColor: AppColors.line, // Background colour: the app's "line" colour
                    color: AppColors.primary, // Colour: bright green
                  ),
                ),
              ],
            ),
          ),
          Expanded( // Takes the space that is left
            child: SingleChildScrollView( // Makes the content scroll when it is too tall
              padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
              child: Form( // Groups the fields so they can be checked together
                key: _keys[_step], // Identifies this item
                child: Column( // Places the items below one another
                  crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                  children: [ // The items inside, in order
                    if (_step == 0) SellStepPhone(draft: _draft, onChanged: _refresh), // Step 1: phone details
                    if (_step == 1) SellStepCondition(draft: _draft, onChanged: _refresh), // Step 2: condition and price
                    if (_step == 2) SellStepPhotos(draft: _draft, onChanged: _refresh), // Step 3: photos
                    if (_photoError != null) ...[ // Only when there is a photo error
                      const SizedBox(height: 8), // Empty space, 8 high
                      InlineMessage(text: _photoError!), // A small message box inside the page
                    ],
                    if (lp.actionError != null) ...[ // Only when posting failed
                      const SizedBox(height: 8), // Empty space, 8 high
                      InlineMessage(text: lp.actionError!), // A small message box inside the page
                    ],
                  ],
                ),
              ),
            ),
          ),
          SafeArea( // Keeps content away from the notch and system bars
            top: false, // No extra space at the top
            child: Padding( // Adds empty space around its child
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), // Space inside, around the content
              child: Row( // Places the items side by side
                children: [ // The items inside, in order
                  if (_step > 0) ...[ // The back button appears from step 2
                    Expanded( // Takes the space that is left
                      child: AppButton( // The app's standard button
                        label: 'Back', // The label: 'Back'
                        outlined: true, // Uses the bordered style: yes
                        onPressed: lp.busy ? null : () => setState(() { // What happens when the button is pressed
                                  _step--; // Goes one step back
                                  _photoError = null; // Clears the photo error
                                }),
                      ),
                    ),
                    const SizedBox(width: 12), // Empty space, 12 wide
                  ],
                  Expanded( // Takes the space that is left
                    flex: 2, // Takes twice as much space as the others
                    child: AppButton( // The app's standard button
                      label: lastStep ? (_editing ? 'Save changes' : 'Post listing') : 'Next', // The label
                      accent: lastStep, // Uses the orange style
                      loading: lp.busy, // Shows a spinner while working
                      onPressed: _next, // What happens when the button is pressed
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
