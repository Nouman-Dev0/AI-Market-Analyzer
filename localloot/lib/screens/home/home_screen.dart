<<<<<<< Updated upstream

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
=======
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens
>>>>>>> Stashed changes

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../core/widgets/loading_shimmer.dart'; // Imports the loading shimmer
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/listing_provider.dart'; // Imports the listing provider
import 'widgets/filter_sheet.dart'; // Imports the filter sheet
import 'widgets/home_header.dart'; // Imports the home header
import 'widgets/listing_card.dart'; // Imports the listing card

<<<<<<< Updated upstream
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
=======
/// Home tab: header with search, brand row, price row, AI banner, phone grid.
/// The header slides away when scrolling down and returns when scrolling up.
class HomeScreen extends StatefulWidget { // The home screen widget; it can change while open
  const HomeScreen({super.key}); // Constructor
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  State<HomeScreen> createState() => _HomeScreenState(); // Creates the state object for this widget
}

<<<<<<< Updated upstream
class _HomeScreenState extends State<HomeScreen> {
  static const _gridDelegate =
      SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 14,
    crossAxisSpacing: 12,
    childAspectRatio: 0.70,
  );

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final lp = context.read<ListingProvider>();
      lp.loadFeed();
      lp.loadSaved();
    });
  }

  void _change(void Function(ListingFilter f) edit) {
    final lp = context.read<ListingProvider>();
    final f = lp.filter.copy();

    edit(f);
    lp.loadFeed(newFilter: f);
  }

  Future<void> _refresh() async {
    final lp = context.read<ListingProvider>();

    await Future.wait([
      lp.loadFeed(),
      lp.loadSaved(),
    ]);
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.heading(
              size: 19,
              color: AppColors.forest,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chipRow(
    int count,
    Widget Function(int index) chipAt,
  ) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        itemCount: count,
        separatorBuilder: (_, _) =>
            const SizedBox(width: 9),
        itemBuilder: (_, index) => chipAt(index),
      ),
    );
  }

  Widget _brandChip(
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.forest,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected
            ? AppColors.forest
            : AppColors.line,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : AppColors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 12,
=======
class _HomeScreenState extends State<HomeScreen> { // The changing state of the home screen
  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount( // Shape of the grid with two columns
    crossAxisCount: 2, // How many columns: 2
    mainAxisSpacing: 12, // Space between rows: 12
    crossAxisSpacing: 12, // Space between columns: 12
    childAspectRatio: 0.7, // Shape of each grid item: 0.7
  );

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (!mounted) return; // Stops if the screen was closed meanwhile
      final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
      lp.loadFeed(); // Loads the phones
      lp.loadSaved(); // so the hearts show the right state
    });
  }

  void _change(void Function(ListingFilter f) edit) { // Changes the filter and reloads the phones
    final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
    final f = lp.filter.copy(); // Works on a copy of the filter
    edit(f); // Makes the change
    lp.loadFeed(newFilter: f); // Loads the phones with the new filter
  }

  Future<void> _refresh() async { // Loads the data again
    final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
    await Future.wait([lp.loadFeed(), lp.loadSaved()]); // Loads the phones and the saved list together
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) { // Builds one filter chip
    return ChoiceChip( // Returns the widget: a chip that can be selected
      label: Text(label), // Shows a piece of text
      selected: selected, // Whether it is selected
      showCheckmark: false, // Show checkmark: no
      selectedColor: AppColors.primary, // Selected color: bright green
      backgroundColor: AppColors.card, // Background colour: dark green
      side: const BorderSide(color: AppColors.line), // The line around the shape
      labelStyle: TextStyle( // Size, weight and colour of the text
        color: selected ? AppColors.onPrimary : AppColors.text, // Colour
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400, // How bold the text is
>>>>>>> Stashed changes
      ),
      onSelected: (_) => onTap(), // What happens when it is selected
    );
  }

<<<<<<< Updated upstream
  List<Widget> _gridSlivers(ListingProvider lp) {
    final f = lp.filter;

    if (lp.feedLoading && lp.feed.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: _gridDelegate,
            delegate: SliverChildBuilderDelegate(
              (_, _) => const ShimmerBox(
                height: 240,
                radius: 18,
              ),
              childCount: 6,
=======
  Widget _chipRow(int count, Widget Function(int i) chipAt) { // Builds a row of chips that scrolls sideways
    return SizedBox( // Returns the widget: a box with a fixed size
      height: 52, // Height: 52
      child: ListView.separated( // A scrolling list
        scrollDirection: Axis.horizontal, // The direction of scrolling: horizontal
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Space inside, around the content
        itemCount: count, // How many items there are
        separatorBuilder: (_, _) => const SizedBox(width: 8), // Builds the space between items
        itemBuilder: (_, i) => chipAt(i), // Builds one item
      ),
    );
  }

  List<Widget> _gridSlivers(ListingProvider lp) { // Builds the list of phones, or a message instead
    final f = lp.filter; // The filter in use

    if (lp.feedLoading && lp.feed.isEmpty) { // While loading for the first time
      return [ // Returns this list
        SliverPadding( // Space around the grid
          padding: const EdgeInsets.symmetric(horizontal: 16), // Space inside, around the content
          sliver: SliverGrid( // A grid that is part of the scrolling page
            gridDelegate: _gridDelegate, // Uses the grid shape from above
            delegate: SliverChildBuilderDelegate( // Builds the grid items when they are needed
              (_, _) => const ShimmerBox(height: 240, radius: 16), // Grey box shown while loading
              childCount: 6, // Shows 6 of them
>>>>>>> Stashed changes
            ),
          ),
        ),
      ];
    }

<<<<<<< Updated upstream
    if (lp.feedError != null && lp.feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            message: lp.feedError!,
            onRetry: lp.loadFeed,
          ),
=======
    if (lp.feedError != null && lp.feed.isEmpty) { // When loading failed and there is nothing to show
      return [ // Returns this list
        SliverFillRemaining( // Fills the rest of the screen
          hasScrollBody: false, // The content does not scroll by itself
          child: ErrorState(message: lp.feedError!, onRetry: lp.loadFeed), // Shown when loading failed, with a retry button
>>>>>>> Stashed changes
        ),
      ];
    }

<<<<<<< Updated upstream
    if (lp.feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.search_off_rounded,
            message: f.hasActiveFilters
                ? 'No phones match these filters. Try changing your search.'
                : 'No phones listed yet. Be the first to sell one!',
            actionLabel:
                f.hasActiveFilters ? 'Reset filters' : null,
            onAction: f.hasActiveFilters
                ? () => lp.loadFeed(
                      newFilter: ListingFilter(),
                    )
                : null,
=======
    if (lp.feed.isEmpty) { // When no phone was found
      return [ // Returns this list
        SliverFillRemaining( // Fills the rest of the screen
          hasScrollBody: false, // The content does not scroll by itself
          child: EmptyState( // Shown when there is nothing to list
            icon: Icons.search_off, // The icon: search off icon
            message: f.hasActiveFilters // The message depends on the filter
                ? 'No phones match these filters. Try widening the price or brand.' // Text when the filter is too strict
                : 'No phones listed yet. Be the first to sell one!', // Text when there are no phones at all
            actionLabel: f.hasActiveFilters ? 'Reset filters' : null, // Offers a reset button only with a filter
            onAction: f.hasActiveFilters ? () => lp.loadFeed(newFilter: ListingFilter()) : null, // Removes all filters and reloads
>>>>>>> Stashed changes
          ),
        ),
      ];
    }

<<<<<<< Updated upstream
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: _gridDelegate,
          delegate: SliverChildBuilderDelegate(
            (_, index) => ListingCard(
              listing: lp.feed[index],
            ),
            childCount: lp.feed.length,
          ),
        ),
      ),
      const SliverToBoxAdapter(
        child: SizedBox(height: 100),
      ),
=======
    return [ // Returns this list
      SliverPadding( // Space around the grid
        padding: const EdgeInsets.symmetric(horizontal: 16), // Space inside, around the content
        sliver: SliverGrid( // A grid that is part of the scrolling page
          gridDelegate: _gridDelegate, // Uses the grid shape from above
          delegate: SliverChildBuilderDelegate( // Builds the grid items when they are needed
            (_, i) => ListingCard(listing: lp.feed[i]), // Draws the card of one phone
            childCount: lp.feed.length, // The number of phones
          ),
        ),
      ),
      // room so the Sell button never covers the last row
      const SliverToBoxAdapter(child: SizedBox(height: 90)), // Space so the bottom bar hides nothing
>>>>>>> Stashed changes
    ];
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final f = lp.filter; // The filter in use
    final topPadding = MediaQuery.of(context).padding.top; // Height of the phone's status bar

<<<<<<< Updated upstream
    final textScaler = MediaQuery.textScalerOf(context);
    final headerText =
        textScaler.scale(19) * 1.4 +
        2 +
        textScaler.scale(12.5) * 1.6;

    return Scaffold(
      backgroundColor: AppColors.splash,
      body: RefreshIndicator(
        color: AppColors.emerald,
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              automaticallyImplyLeading: false,
              elevation: 0,
              backgroundColor: AppColors.forest,
              toolbarHeight:
                  10 + headerText + 12 + 48 + 10,
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.forest,
                      AppColors.emerald,
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    topPadding + 10,
                    16,
                    10,
                  ),
                  child: const HomeHeader(),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionTitle(
                'Explore brands',
                subtitle: 'Find your favourite phone brand',
              ),
            ),

            SliverToBoxAdapter(
              child: _chipRow(
                kBrands.length + 1,
                (i) {
                  if (i == 0) {
                    return _brandChip(
                      'All brands',
                      f.brand == null,
                      () => _change(
                        (x) => x.brand = null,
                      ),
                    );
                  }

                  final brand = kBrands[i - 1];

                  return _brandChip(
                    brand,
                    f.brand == brand,
                    () => _change(
                      (x) => x.brand = brand,
                    ),
                  );
                },
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionTitle(
                'Shop by budget',
                subtitle: 'Choose a price range',
              ),
            ),

            SliverToBoxAdapter(
              child: _chipRow(
                kPriceRanges.length,
                (i) {
                  final range = kPriceRanges[i];

                  final selected =
                      f.minPrice == range.min &&
                      f.maxPrice == range.max;

                  return _brandChip(
                    range.label,
                    selected,
                    () => _change((x) {
                      x.minPrice = range.min;
                      x.maxPrice = range.max;
                    }),
                  );
                },
              ),
            ),

            const SliverToBoxAdapter(
              child: ActiveFilterChips(),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  8,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: AppColors.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.phone_iphone_rounded,
                              color: AppColors.emerald,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                lp.feedLoading
                                    ? 'Finding phones...'
                                    : '${lp.feed.length} phones found',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (f.hasActiveFilters)
                        TextButton(
                          onPressed: () => lp.loadFeed(
                            newFilter: ListingFilter(),
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(
                              color: AppColors.emerald,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                      OutlinedButton.icon(
                        onPressed: () =>
                            showFilterSheet(context),
                        icon: const Icon(
                          Icons.tune_rounded,
                          size: 17,
                        ),
                        label: const Text('Filter'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.forest,
                          side: const BorderSide(
                            color: AppColors.emerald,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(11),
                          ),
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: _AiBanner(),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Fresh listings',
                        style: AppTheme.heading(
                          size: 21,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.orange,
                      size: 22,
=======
    // Two lines of text above the search bar, so the height follows the font size.
    final textScaler = MediaQuery.textScalerOf(context); // The text size chosen in the phone settings
    final headerText = textScaler.scale(19) * 1.4 + 2 + textScaler.scale(12.5) * 1.6; // Height that the header text needs

    return Scaffold( // Returns the widget: the basic page layout
      body: RefreshIndicator( // Reloads when the user pulls down
        onRefresh: _refresh, // What happens when the user pulls to refresh
        child: CustomScrollView( // The content inside
          physics: const AlwaysScrollableScrollPhysics(), // How scrolling behaves
          slivers: [ // The scrolling parts of the page
            SliverAppBar( // The header that collapses while scrolling
              floating: true, // Comes back as soon as the user scrolls up
              snap: true, // Opens completely, not halfway
              automaticallyImplyLeading: false, // No back button
              backgroundColor: AppColors.card, // Background colour: dark green
              toolbarHeight: 10 + headerText + 12 + 48 + 10, // Height for text, search box and spaces
              flexibleSpace: Padding( // Adds empty space around its child
                padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 10), // Space inside, around the content
                child: const HomeHeader(), // The content inside
              ),
            ),
            // Brand row
            SliverToBoxAdapter( // Puts a normal widget in the scrolling page
              child: _chipRow(kBrands.length + 1, (i) { // The content inside
                if (i == 0) { // The first chip is special
                  return _chip('All brands', f.brand == null, () => _change((x) => x.brand = null)); // The chip that shows all brands
                }
                final b = kBrands[i - 1]; // The brand for this chip
                return _chip(b, f.brand == b, () => _change((x) => x.brand = b)); // The chip for one brand
              }),
            ),
            // Price row
            SliverToBoxAdapter( // Puts a normal widget in the scrolling page
              child: _chipRow(kPriceRanges.length, (i) { // The content inside
                final r = kPriceRanges[i]; // The price band for this chip
                final selected = f.minPrice == r.min && f.maxPrice == r.max; // Whether this price band is in use
                return _chip(r.label, selected, () { // The chip for one price band
                  _change((x) { // Changes the filter
                    x.minPrice = r.min; // Sets the lowest price
                    x.maxPrice = r.max; // Sets the highest price
                  });
                });
              }),
            ),
            const SliverToBoxAdapter(child: ActiveFilterChips()), // The active filters, as removable chips
            SliverToBoxAdapter( // Puts a normal widget in the scrolling page
              child: Padding( // Adds empty space around its child
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), // Space inside, around the content
                child: Row( // Places the items side by side
                  children: [ // The items inside, in order
                    Expanded( // Takes the space that is left
                      child: Text( // Shows a piece of text
                        lp.feedLoading // Depends on whether phones are loading
                            ? 'Looking for phones...' // Text while loading
                            : '${lp.feed.length} ${lp.feed.length == 1 ? 'phone' : 'phones'} found', // The number of phones found
                        style: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
                      ),
                    ),
                    if (f.hasActiveFilters) // Only when a filter is in use
                      TextButton( // A button that looks like plain text
                        onPressed: () => lp.loadFeed(newFilter: ListingFilter()), // What happens when the button is pressed
                        child: const Text('Clear', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)), // Shows the text "Clear"
                      ),
                    OutlinedButton.icon( // A button with only a border
                      onPressed: () => showFilterSheet(context), // What happens when the button is pressed
                      icon: const Icon(Icons.tune, size: 18), // Shows the tune icon
                      label: const Text('Filter'), // Shows the text "Filter"
                      style: OutlinedButton.styleFrom( // The look of the button
                        foregroundColor: AppColors.primary, // Text and icon colour: bright green
                        side: const BorderSide(color: AppColors.primary), // The line around the shape
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), // A shape with rounded corners
                      ),
>>>>>>> Stashed changes
                    ),
                  ],
                ),
              ),
            ),
<<<<<<< Updated upstream

            ..._gridSlivers(lp),
=======
            const SliverToBoxAdapter(child: _AiBanner()), // The banner about the AI report
            SliverToBoxAdapter( // Puts a normal widget in the scrolling page
              child: Padding( // Adds empty space around its child
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), // Space inside, around the content
                child: Text('Fresh listings', style: AppTheme.heading(size: 22)), // Shows the text "Fresh listings"
              ),
            ),
            ..._gridSlivers(lp), // Adds the grid, or a message
>>>>>>> Stashed changes
          ],
        ),
      ),
    );
  }
}

<<<<<<< Updated upstream
class _AiBanner extends StatelessWidget {
  const _AiBanner();

  void _explain(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('AI Deal Report'),
        content: const Text(
          'Open any phone and tap AI Deal Report. '
          'You will see whether the price looks fair, '
          'what to check before paying, and what is still unverified.\n\n'
          'It is a second opinion, not a guarantee. '
          'Always inspect the phone in person.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
=======
/// The one banner that sells the signature feature.
class _AiBanner extends StatelessWidget { // The AI banner widget; it holds no changing state
  const _AiBanner(); // Constructor with the values it needs

  void _explain(BuildContext context) { // Explains the AI report
    showDialog<void>( // Opens a pop-up window
      context: context, // Where it is shown
      builder: (ctx) => AlertDialog( // Builds the widget
        title: const Text('AI Deal Report'), // Shows the text "AI Deal Report"
        content: const Text( // Shows a piece of text
          'Open any phone and tap AI Deal Report. You will see whether the price looks fair, ' // The text to show
          'what to check before paying, and what is still unverified.\n\n' // The text to show
          'It is a second opinion, not a guarantee. Always inspect the phone in person.', // The text to show
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it'))], // The buttons of the dialog or bar
>>>>>>> Stashed changes
      ),
    );
  }

<<<<<<< Updated upstream
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        8,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _explain(context),
          child: Ink(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.forest,
                  AppColors.emerald,
=======
  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), // Space inside, around the content
      child: InkWell( // Reacts to taps with a ripple effect
        borderRadius: BorderRadius.circular(18), // Rounds the corners: radius 18
        onTap: () => _explain(context), // What happens on a tap
        child: Container( // A box that can have colour, size and padding
          padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(18)), // Colour, border and corners of a box
          clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
          child: Stack( // Places the items on top of one another
            children: [ // The items inside, in order
              Positioned( // Puts the child at an exact place in the stack
                right: -20, // Distance from the right: -20
                top: -20, // Distance from the top: -20
                child: Container( // A box that can have colour, size and padding
                  width: 90, // Width: 90
                  height: 90, // Height: 90
                  decoration: const BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle), // Colour, border and corners of a box
                ),
              ),
              Row( // Places the items side by side
                children: [ // The items inside, in order
                  const Icon(Icons.analytics_outlined, color: AppColors.onPrimary, size: 34), // Shows the analytics icon
                  const SizedBox(width: 14), // Empty space, 14 wide
                  Expanded( // Takes the space that is left
                    child: Column( // Places the items below one another
                      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                      children: [ // The items inside, in order
                        Text('Not sure if the price is fair?', style: AppTheme.heading(size: 17, color: AppColors.onPrimary)), // Shows the text "Not sure if the price is fair?"
                        const SizedBox(height: 3), // Empty space, 3 high
                        const Text( // Shows a piece of text
                          'Get an AI Deal Report on any phone.', // The text to show
                          style: TextStyle(color: AppColors.onPrimary, fontSize: 13), // Size, weight and colour of the text
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.onPrimary), // Shows the chevron right icon
>>>>>>> Stashed changes
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.forest.withValues(
                    alpha: 0.16,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: 0.16,
                    ),
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.orange,
                    size: 27,
                  ),
                ),

                const SizedBox(width: 13),

                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buy smarter with AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Check phone prices and discover possible issues.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
