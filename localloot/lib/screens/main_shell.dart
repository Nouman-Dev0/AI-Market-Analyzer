<<<<<<< Updated upstream
=======
import 'dart:math' as math; // Imports the dart:math (used as "math")
>>>>>>> Stashed changes

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../core/app_colors.dart'; // Imports the app colors
import '../core/constants.dart'; // Imports the constants
import '../providers/listing_provider.dart'; // Imports the listing provider
import '../providers/order_provider.dart'; // Imports the order provider
import 'home/home_screen.dart'; // Imports the home screen
import 'listing/my_listings_screen.dart'; // Imports my listings screen
import 'listing/sell_form_screen.dart'; // Imports the sell form screen
import 'profile/profile_screen.dart'; // Imports the profile screen
import 'saved/saved_screen.dart'; // Imports the saved screen

<<<<<<< Updated upstream
class MainShell extends StatefulWidget {
  const MainShell({super.key});
=======
/// The app after login: four tabs and the round Sell button in the middle.
class MainShell extends StatefulWidget { // The main shell widget; it can change while open
  const MainShell({super.key}); // Constructor
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  State<MainShell> createState() => _MainShellState(); // Creates the state object for this widget
}

<<<<<<< Updated upstream
class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (kOrdersEnabled) {
        context.read<OrderProvider>().load();
      }
    });
  }

  Future<void> _openSellScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SellFormScreen(),
      ),
    );

    if (!mounted) return;

    final listings = context.read<ListingProvider>();

    await Future.wait([
      listings.loadFeed(),
      listings.loadMyListings(),
    ]);
  }

  void _refreshSelectedTab(int index) {
    final listings = context.read<ListingProvider>();

    switch (index) {
      case 0:
        listings.loadFeed();
        break;
      case 1:
        listings.loadMyListings();
        break;
      case 2:
        listings.loadSaved();
        break;
      case 3:
        listings.loadMyListings();
        break;
    }
  }

  void _onTabSelected(int index) {
    if (_index == index) {
      _refreshSelectedTab(index);
      return;
    }

    setState(() {
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<OrderProvider>().sellerPendingCount;

    return Scaffold(
      backgroundColor: AppColors.splash,

      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          MyListingsScreen(),
          SavedScreen(),
          ProfileScreen(),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'localLootSellButton',
        onPressed: _openSellScreen,
        backgroundColor: AppColors.orange,
        foregroundColor: AppColors.forest,
        elevation: 5,
        highlightElevation: 7,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        icon: const Icon(
          Icons.add_rounded,
          size: 23,
        ),
        label: const Text(
          'Sell Item',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            letterSpacing: 0.2,
=======
class _MainShellState extends State<MainShell> { // The changing state of the main shell
  static const _barPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12); // Space inside the bar

  int _index = 0; // The open tab, counted from 0

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    // Load orders once so the badge on My Listings is right from the start.
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (kOrdersEnabled && mounted) context.read<OrderProvider>().load(); // Only when the orders feature is switched on
    });
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final pending = context.watch<OrderProvider>().sellerPendingCount; // How many orders wait for the seller
    // Tab labels stop growing at 1.3x, like Flutter's own NavigationBar, and
    // the bar gets taller to fit them.
    final labelScaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3); // Limits very large text so the bar still fits

    return Scaffold( // Returns the widget: the basic page layout
      body: IndexedStack( // Keeps all tabs alive and shows one
        index: _index, // Which item is shown
        children: const [ // The items inside, in order
          HomeScreen(), // Tab 1: home
          SavedScreen(), // Tab 2: saved phones
          MyListingsScreen(), // Tab 3: the user's own phones
          ProfileScreen(), // Tab 4: profile
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked, // Puts the round button in the middle of the bar
      floatingActionButton: FloatingActionButton( // The round button above the page
        tooltip: 'Sell a phone', // Tooltip: 'Sell a phone'
        backgroundColor: AppColors.accent, // Background colour: orange
        foregroundColor: AppColors.onAccent, // Text and icon colour: dark
        shape: const CircleBorder(), // The outline shape
        onPressed: () => Navigator.push( // What happens when the button is pressed
          context, // Passes the current screen context
          MaterialPageRoute(builder: (_) => const SellFormScreen()), // Opens a new full screen
        ),
        child: const Icon(Icons.add_rounded, size: 34), // Shows the add icon
      ),
      bottomNavigationBar: BottomAppBar( // The bar at the bottom of the screen
        color: AppColors.card, // Colour: dark green
        shape: const CircularNotchedRectangle(), // The outline shape
        notchMargin: 8, // Space around the round button
        padding: _barPadding, // Space inside, around the content
        height: math.max(80, _barPadding.vertical + _NavItem.heightFor(labelScaler)), // Height
        child: MediaQuery( // The content inside
          data: MediaQuery.of(context).copyWith(textScaler: labelScaler), // Uses the limited text size here
          child: Row( // Places the items side by side
            children: [ // The items inside, in order
              _NavItem(icon: Icons.home_rounded, label: 'Home', selected: _index == 0, onTap: () => setState(() => _index = 0)), // Button that opens the home tab
              _NavItem( // One button in the bottom bar
                icon: Icons.favorite_rounded, // The icon: favorite icon
                label: 'Saved', // The label: 'Saved'
                selected: _index == 1, // Whether it is selected
                onTap: () { // What happens on a tap
                  setState(() => _index = 1); // Updates "index" and redraws
                  context.read<ListingProvider>().loadSaved(); // Loads the saved phones again
                },
              ),
              const SizedBox(width: 64), // Empty space, 64 wide
              _NavItem( // One button in the bottom bar
                icon: Icons.sell_rounded, // The icon: sell icon
                label: 'My Listings', // The label: 'My Listings'
                selected: _index == 2, // Whether it is selected
                badge: pending, // Small number on the button
                onTap: () => setState(() => _index = 2), // What happens on a tap
              ),
              _NavItem(icon: Icons.person_rounded, label: 'Profile', selected: _index == 3, onTap: () => setState(() => _index = 3)), // Button that opens the profile tab
            ],
>>>>>>> Stashed changes
          ),
        ),
      ),

      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
             color: AppColors.forest.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          height: 76,
          selectedIndex: _index,
          onDestinationSelected: _onTabSelected,
          backgroundColor: Colors.white,
          indicatorColor: AppColors.emeraldSoft,
          elevation: 0,
          labelBehavior:
              NavigationDestinationLabelBehavior.alwaysShow,

          destinations: [
            NavigationDestination(
              icon: const Icon(
                Icons.home_outlined,
                size: 23,
              ),
              selectedIcon: const Icon(
                Icons.home_rounded,
                size: 25,
              ),
              label: 'Home',
            ),

            NavigationDestination(
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: const Icon(
                  Icons.grid_view_outlined,
                  size: 23,
                ),
              ),
              selectedIcon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: const Icon(
                  Icons.grid_view_rounded,
                  size: 25,
                ),
              ),
              label: 'Listings',
            ),

            const NavigationDestination(
              icon: Icon(
                Icons.favorite_border_rounded,
                size: 23,
              ),
              selectedIcon: Icon(
                Icons.favorite_rounded,
                size: 25,
              ),
              label: 'Saved',
            ),

            const NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
                size: 23,
              ),
              selectedIcon: Icon(
                Icons.person_rounded,
                size: 25,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
<<<<<<< Updated upstream
=======

class _NavItem extends StatelessWidget { // The nav item widget; it holds no changing state
  static const _padding = 6.0; // Space above and below the button
  static const _iconSize = 24.0; // Size of the icon
  static const _gap = 2.0; // Space between icon and text
  static const _fontSize = 11.0; // Size of the text
  static const _lineHeight = 1.4; // Height of one text line

  /// Height of one tab, rounded up so text rounding cannot overflow it.
  static double heightFor(TextScaler scaler) => // Height of the bar for this text size
      _padding * 2 + _iconSize + _gap + (scaler.scale(_fontSize) * _lineHeight).ceilToDouble(); // Adds up all parts of the button

  final IconData icon; // Holds the icon
  final String label; // Holds the label (text)
  final bool selected; // Whether it is selected
  final int badge; // Holds the badge (whole number)
  final VoidCallback onTap; // Holds the action on a tap (action)

  const _NavItem({ // Constructor; its values are listed below
    required this.icon, // The icon (required)
    required this.label, // The label (required)
    required this.selected, // The selected (required)
    required this.onTap, // The action on a tap (required)
    this.badge = 0, // The badge; default: 0
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    // Light text on the dark green bar. Orange marks the selected tab.
    final color = selected ? AppColors.accent : AppColors.text; // Orange when open, cream otherwise
    return Expanded( // Returns the widget: takes the space that is left
      child: InkWell( // Reacts to taps with a ripple effect
        onTap: onTap, // What happens on a tap
        child: Padding( // Adds empty space around its child
          padding: const EdgeInsets.symmetric(vertical: _padding), // Space inside, around the content
          child: Column( // Places the items below one another
            mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
            children: [ // The items inside, in order
              Badge( // A small number on top of the icon
                isLabelVisible: badge > 0, // Shown only when it is above zero
                label: Text('$badge'), // Shows a piece of text
                child: Icon(icon, color: color, size: _iconSize), // Shows an icon
              ),
              const SizedBox(height: _gap), // Empty space between the parts
              // Shrinks a long label to the tab width instead of cutting it off.
              FittedBox( // Makes the text smaller if it does not fit
                fit: BoxFit.scaleDown, // How the image fills its space: scale down
                child: Text( // Shows a piece of text
                  label, // Shows the label
                  style: TextStyle(color: color, fontSize: _fontSize, height: _lineHeight), // Size, weight and colour of the text
                  maxLines: 1, // Most lines to show: 1
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
>>>>>>> Stashed changes
