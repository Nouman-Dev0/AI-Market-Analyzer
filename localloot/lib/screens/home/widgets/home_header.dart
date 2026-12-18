<<<<<<< Updated upstream

import 'dart:async';
=======
import 'dart:async'; // Imports timers, futures and timeouts
>>>>>>> Stashed changes

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

<<<<<<< Updated upstream
import '../../../core/constants.dart';
import '../../../core/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listing_provider.dart';

class HomeHeader extends StatefulWidget {
  const HomeHeader({super.key});
=======
import '../../../core/constants.dart'; // Imports the constants
import '../../../core/app_colors.dart'; // Imports the app colors
import '../../../core/app_theme.dart'; // Imports the app theme
import '../../../providers/auth_provider.dart'; // Imports the auth provider
import '../../../providers/listing_provider.dart'; // Imports the listing provider

/// Dark green top area of Home: welcome line, city and the search bar.
/// Search updates the feed about half a second after the user stops typing.
class HomeHeader extends StatefulWidget { // The home header widget; it can change while open
  const HomeHeader({super.key}); // Constructor
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  State<HomeHeader> createState() => _HomeHeaderState(); // Creates the state object for this widget
}

<<<<<<< Updated upstream
class _HomeHeaderState extends State<HomeHeader> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  Timer? _debounce;
=======
class _HomeHeaderState extends State<HomeHeader> { // The changing state of the home header
  final _controller = TextEditingController(); // Holds the typed controller
  final _focus = FocusNode(); // Knows whether the search box is in use
  Timer? _debounce; // Waits until the user stops typing
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _debounce?.cancel(); // Stops the previous waiting time
    _controller.dispose(); // Frees the controller object from memory
    _focus.dispose(); // Frees the focus object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

<<<<<<< Updated upstream
  void _search(String value) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;

      final provider = context.read<ListingProvider>();

      provider.loadFeed(
        newFilter: provider.filter.copy()
          ..query = value.trim(),
      );
    });

    setState(() {});
  }

  void _clearSearch() {
    _controller.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    final query = context.select<ListingProvider, String>(
      (provider) => provider.filter.query,
    );

    if (query.isEmpty &&
        _controller.text.isNotEmpty &&
        !_focus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.clear();
      });
    }

    final city = user?.city ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.phone_android_rounded,
                color: AppColors.forest,
                size: 25,
              ),
            ),

            const SizedBox(width: 11),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome to $kAppName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    'Hello, ${user?.firstName ?? 'there'}!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 12,
                    ),
=======
  void _search(String text) { // Searches while the user types
    _debounce?.cancel(); // Stops the previous waiting time
    _debounce = Timer(const Duration(milliseconds: 450), () { // Waits a moment until the user stops typing
      if (!mounted) return; // Stops if the screen was closed meanwhile
      final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
      lp.loadFeed(newFilter: lp.filter.copy()..query = text.trim()); // Loads the phones that match the text
    });
    setState(() {}); // Redraws the screen
  }

  void _clear() { // Empties the search box
    _controller.clear(); // Removes the typed text
    _search(''); // Searches without text, so all phones show
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final user = context.watch<AuthProvider>().user; // The signed-in user
    final query = context.select<ListingProvider, String>((p) => p.filter.query); // The search text in use

    // Filters were reset somewhere else (sheet, empty state): clear the box too.
    if (query.isEmpty && _controller.text.isNotEmpty && !_focus.hasFocus) { // When the search was reset somewhere else
      WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
        if (mounted) _controller.clear(); // Empties the box too
      });
    }

    final city = user?.city ?? ''; // The user's city, or empty
    return Column( // Returns the widget: places the items below one another
      mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
      children: [ // The items inside, in order
        Row( // Places the items side by side
          children: [ // The items inside, in order
            Expanded( // Takes the space that is left
              child: Column( // Places the items below one another
                crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                children: [ // The items inside, in order
                  Text( // Shows a piece of text
                    'Welcome to $kAppName, ${user?.firstName ?? ''}', // Greets the user by first name
                    maxLines: 1, // Most lines to show: 1
                    overflow: TextOverflow.ellipsis, // What to do when the text is too long: ellipsis
                    style: AppTheme.heading(size: 19, color: AppColors.text), // How it looks
                  ),
                  const SizedBox(height: 2), // Empty space, 2 high
                  // Must stay on one line: HomeScreen sets the header height
                  // for exactly two lines of text. Shrinks instead of wrapping.
                  const FittedBox( // Makes the text smaller if it does not fit
                    fit: BoxFit.scaleDown, // How the image fills its space: scale down
                    child: Text(kTagline, maxLines: 1, style: TextStyle(color: AppColors.text, fontSize: 12.5)), // Shows a piece of text
>>>>>>> Stashed changes
                  ),
                ],
              ),
            ),
<<<<<<< Updated upstream

            if (city.isNotEmpty)
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.32,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.orange,
                      size: 14,
                    ),

                    const SizedBox(width: 4),

                    Flexible(
                      child: Text(
                        city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
=======
            if (city.isNotEmpty) // Only when the city is known
              Container( // A box that can have colour, size and padding
                // Leaves room for the welcome text when the font is large.
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4), // Size limits
                margin: const EdgeInsets.only(left: 8), // Space outside the box
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), // Space inside, around the content
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)), // Colour, border and corners of a box
                child: Row( // Places the items side by side
                  mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
                  children: [ // The items inside, in order
                    const Icon(Icons.location_on, size: 14, color: AppColors.onPrimary), // Shows the location on icon
                    const SizedBox(width: 3), // Empty space, 3 wide
                    Flexible( // Lets the child shrink to fit
                      child: FittedBox( // The content inside
                        fit: BoxFit.scaleDown, // How the image fills its space: scale down
                        child: Text( // Shows a piece of text
                          city, // Passes on the city
                          maxLines: 1, // Most lines to show: 1
                          style: const TextStyle(color: AppColors.onPrimary, fontSize: 12, fontWeight: FontWeight.w600), // Size, weight and colour of the text
>>>>>>> Stashed changes
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
<<<<<<< Updated upstream

        const SizedBox(height: 12),

        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search phones, brands and models...',
              hintStyle: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.emerald,
                size: 23,
              ),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.muted,
                      ),
                    ),
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
=======
        const SizedBox(height: 12), // Empty space, 12 high
        SizedBox( // A box with a fixed size
          height: 48, // Height: 48
          child: TextField( // The content inside
            controller: _controller, // Holds and reads the typed text
            focusNode: _focus, // Connects the field to the focus object
            onChanged: _search, // What happens when the value changes
            textInputAction: TextInputAction.search, // Shows a search button on the keyboard
            decoration: InputDecoration( // Label, icon and border of the text field
              hintText: 'Search phones, e.g. iPhone 11', // Hint text: 'Search phones, e.g. iPhone 11'
              hintStyle: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
              filled: true, // Gives the field a background: yes
              fillColor: AppColors.raised, // Background of the field: lighter dark green
              contentPadding: const EdgeInsets.symmetric(horizontal: 16), // Space inside the field
              prefixIcon: const Icon(Icons.search, color: AppColors.primary), // Shows the search icon
              suffixIcon: _controller.text.isEmpty // Shows the clear button only when there is text
                  ? null // If so: nothing
                  : IconButton(icon: const Icon(Icons.close, color: AppColors.textMuted), onPressed: _clear), // If not: a button with only an icon
              border: OutlineInputBorder( // A border around the field
                borderRadius: BorderRadius.circular(30), // Rounds the corners: radius 30
                borderSide: BorderSide.none, // No border line
>>>>>>> Stashed changes
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(
                  color: AppColors.orange,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
