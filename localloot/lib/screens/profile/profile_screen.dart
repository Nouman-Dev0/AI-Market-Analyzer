import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/theme_controller.dart'; // Imports the light/dark theme controller
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../models/listing.dart'; // Imports the listing data model
import '../../models/order.dart'; // Imports the order data model
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../providers/listing_provider.dart'; // Imports the listing provider
import '../../providers/order_provider.dart'; // Imports the order provider
import '../orders/my_orders_screen.dart'; // Imports my orders screen
import 'change_password_screen.dart'; // Imports the change password screen
import 'edit_profile_screen.dart'; // Imports the edit profile screen

/// Profile tab: who I am, a few numbers, shortcuts and Logout.
class ProfileScreen extends StatefulWidget { // The profile screen widget; it can change while open
  const ProfileScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<ProfileScreen> createState() => _ProfileScreenState(); // Creates the state object for this widget
}

class _ProfileScreenState extends State<ProfileScreen> { // The changing state of the profile screen
  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (!mounted) return; // Stops if the screen was closed meanwhile
      context.read<ListingProvider>().loadMyListings(); // Loads the user's own phones
      if (kOrdersEnabled) context.read<OrderProvider>().load(); // Only when the orders feature is switched on
    });
  }

  Future<void> _about() { // Shows information about the app
    return showDialog<void>( // Opens a pop-up window
      context: context, // Where it is shown
      builder: (ctx) => AlertDialog( // Builds the widget
        title: const Text('About $kAppName'), // Shows a piece of text
        content: const Text( // Shows a piece of text
          '$kTagline\n\nVersion 1.0.0\n\n' // The text to show
          'Stay safe: meet in a public place, inspect the phone in person, check the IMEI, ' // The text to show
          'and pay only after you are happy with it.', // The text to show
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))], // The buttons of the dialog or bar
      ),
    );
  }

  Future<void> _logout() async { // Handles "logout" when the user asks for it
    final yes = await showDialog<bool>( // Waits for the answer of the pop-up
      context: context, // Where it is shown
      builder: (ctx) => AlertDialog( // Builds the widget
        title: const Text('Log out?'), // Shows the text "Log out?"
        content: const Text('You will need to log in again.'), // Shows the text "You will need to log in again."
        actions: [ // The buttons of the dialog or bar
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), // A button that looks like plain text
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')), // A button that looks like plain text
        ],
      ),
    );
    if (yes != true || !mounted) return; // Stops when the user said no or left the screen
    final auth = context.read<AuthProvider>(); // Gets the auth state once, without redrawing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final ok = await auth.signOut(); // Logs the user out
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(auth.error ?? 'Could not log out.'))); // Shows the result at the bottom
  }

  Future<void> _verifyEmail() async { // Handles "verify email" when the user asks for it
    final auth = context.read<AuthProvider>(); // Gets the auth state once, without redrawing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    // It may have been verified in a browser already.
    if (!await auth.checkVerified()) { // Checks first whether it is verified now
      messenger.showSnackBar(SnackBar(content: Text(auth.error ?? 'Something went wrong.'))); // Shows the result at the bottom
      return; // Stops here
    }
    if (auth.user?.emailVerified ?? true) return; // Stops when it is verified
    final ok = await auth.resendVerification(); // Sends the link again
    messenger.showSnackBar(SnackBar( // Shows a message at the bottom
      content: Text((ok ? auth.info : auth.error) ?? 'Something went wrong.'), // Shows a piece of text
    ));
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final user = context.watch<AuthProvider>().user; // The signed-in user
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes

    if (user == null) { // When the signed-in user is missing
      return const Scaffold(body: EmptyState(icon: Icons.person_off_outlined, message: 'You are not logged in.')); // Returns the widget: the basic page layout
    }

    final listed = lp.myListings.length; // How many phones the user posted
    final sold = lp.myListings.where((l) => l.status == ListingStatus.sold).length; // How many of them are sold
    final bought = op.buying.where((o) => o.status == OrderStatus.completed).length; // How many phones the user bought

    return Scaffold( // Returns the widget: the basic page layout
      body: ListView( // A scrolling list
        padding: EdgeInsets.zero, // Space inside, around the content: none
        children: [ // The items inside, in order
          // Header: dark green with light text
          Container( // A box that can have colour, size and padding
            width: double.infinity, // Width: all the space there is
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 24), // Space inside, around the content
            color: AppColors.card, // Colour: dark green
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                CircleAvatar( // A round picture or letter
                  radius: 38, // Size of the circle: 38
                  backgroundColor: AppColors.primary, // Background colour: bright green
                  child: Text( // Shows a piece of text
                    user.fullName.trim().isEmpty ? '?' : user.fullName.trim()[0].toUpperCase(), // The first letter of the name, or a question mark
                    style: TextStyle(color: AppColors.onPrimary, fontSize: 32, fontWeight: FontWeight.w700), // Size, weight and colour of the text
                  ),
                ),
                const SizedBox(height: 12), // Empty space, 12 high
                Text(user.fullName, style: AppTheme.heading(size: 22, color: AppColors.text)), // Shows a piece of text
                const SizedBox(height: 2), // Empty space, 2 high
                Text(user.city, style: TextStyle(color: AppColors.text)), // Shows a piece of text
                const SizedBox(height: 10), // Empty space, 10 high
                if (user.emailVerified) // When the email is verified
                  StatusChip(label: 'Email verified', background: AppColors.primary, foreground: AppColors.onPrimary) // A small coloured label
                else // Otherwise
                  TextButton( // A button that looks like plain text
                    onPressed: _verifyEmail, // What happens when the button is pressed
                    child: Text( // Shows a piece of text
                      'Verify email', // The text to show
                      style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700), // Size, weight and colour of the text
                    ),
                  ),
              ],
            ),
          ),
          Padding( // Adds empty space around its child
            padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                // Quick numbers
                Container( // A box that can have colour, size and padding
                  padding: const EdgeInsets.symmetric(vertical: 14), // Space inside, around the content
                  decoration: _card(), // How the box looks
                  child: Row( // Places the items side by side
                    children: [ // The items inside, in order
                      _Stat(label: 'Listed', value: listed), // Counter: listed
                      _Stat(label: 'Sold', value: sold), // Counter: sold
                      if (kOrdersEnabled) _Stat(label: 'Bought', value: bought), // Counter: bought
                    ],
                  ),
                ),
                const SizedBox(height: 14), // Empty space, 14 high
                // My details
                Container( // A box that can have colour, size and padding
                  padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
                  decoration: _card(), // How the box looks
                  child: Column( // Places the items below one another
                    crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
                    children: [ // The items inside, in order
                      Row( // Places the items side by side
                        children: [ // The items inside, in order
                          Text('My details', style: AppTheme.heading(size: 18)), // Shows the text "My details"
                          const Spacer(), // Pushes the next item to the far side
                          TextButton.icon( // A button that looks like plain text
                            onPressed: () => Navigator.push( // What happens when the button is pressed
                              context, // Passes the current screen context
                              MaterialPageRoute(builder: (_) => const EditProfileScreen()), // Opens a new full screen
                            ),
                            icon: Icon(Icons.edit_outlined, size: 18, color: AppColors.primary), // Shows the edit icon
                            label: Text('Edit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)), // Shows the text "Edit"
                          ),
                        ],
                      ),
                      _Line('Name', user.fullName), // Shows the name
                      _Line('Email', user.email), // Shows the email
                      _Line('Phone', user.phone), // Shows the phone
                      _Line('City', user.city), // Shows the city
                    ],
                  ),
                ),
                const SizedBox(height: 14), // Empty space, 14 high
                const _AppearanceCard(), // Light / dark / system choice
                const SizedBox(height: 14), // Empty space, 14 high
                if (kOrdersEnabled) // Only when the orders feature is switched on
                  _MenuTile( // One row of the menu
                    icon: Icons.receipt_long_outlined, // The icon: receipt long icon
                    title: 'My Orders', // The title: 'My Orders'
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen())), // What happens on a tap
                  ),
                _MenuTile( // One row of the menu
                  icon: Icons.lock_outline, // The icon: lock icon
                  title: 'Change password', // The title: 'Change password'
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())), // What happens on a tap
                ),
                _MenuTile(icon: Icons.info_outline, title: 'About $kAppName', onTap: _about), // Menu row that opens the app information
                const SizedBox(height: 14), // Empty space, 14 high
                SizedBox( // A box with a fixed size
                  width: double.infinity, // Width: all the space there is
                  height: 50, // Height: 50
                  child: OutlinedButton.icon( // A button with only a border
                    onPressed: _logout, // What happens when the button is pressed
                    icon: const Icon(Icons.logout), // Shows the logout icon
                    label: const Text('Log out'), // Shows the text "Log out"
                    style: OutlinedButton.styleFrom( // The look of the button
                      foregroundColor: AppColors.danger, // Text and icon colour: the app's "danger" colour
                      side: BorderSide(color: AppColors.danger), // The line around the shape
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), // A shape with rounded corners
                    ),
                  ),
                ),
                const SizedBox(height: 24), // Empty space, 24 high
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _card() => BoxDecoration( // The white box used on this page
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      );
}

class _Stat extends StatelessWidget { // The stat widget; it holds no changing state
  final String label; // Holds the label (text)
  final int value; // Holds the value (whole number)
  const _Stat({required this.label, required this.value}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Expanded( // Returns the widget: takes the space that is left
      child: Column( // Places the items below one another
        children: [ // The items inside, in order
          Text('$value', style: AppTheme.heading(size: 24)), // Shows a piece of text
          Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 13)), // Shows a piece of text
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget { // The line widget; it holds no changing state
  final String label; // Holds the label (text)
  final String value; // Holds the value (text)
  const _Line(this.label, this.value); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.symmetric(vertical: 5), // Space inside, around the content
      child: Row( // Places the items side by side
        crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
        children: [ // The items inside, in order
          SizedBox(width: 70, child: Text(label, style: TextStyle(color: AppColors.textMuted))), // A box with a fixed size
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))), // Takes the space that is left
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget { // The menu tile widget; it holds no changing state
  final IconData icon; // Holds the icon
  final String title; // Holds the title (text)
  final VoidCallback onTap; // Holds the action on a tap (action)
  const _MenuTile({required this.icon, required this.title, required this.onTap}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.only(bottom: 10), // Space inside, around the content
      // A Material, not a coloured box: that would hide the tap effect.
      child: Material( // A surface that shows ripple effects
        color: AppColors.card, // Colour: dark green
        clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
        shape: RoundedRectangleBorder( // A shape with rounded corners
          borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
          side: BorderSide(color: AppColors.line), // The line around the shape
        ),
        child: ListTile( // A row with an icon, title and arrow
          leading: Icon(icon, color: AppColors.primary), // Shows an icon
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
          trailing: Icon(Icons.chevron_right, color: AppColors.textMuted), // Shows the chevron right icon
          onTap: onTap, // What happens on a tap
        ),
      ),
    );
  }
}

/// Lets the user pick System, Light or Dark.
class _AppearanceCard extends StatelessWidget { // The appearance card widget
  const _AppearanceCard(); // Constructor

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final controller = context.watch<ThemeController>(); // The theme choice; redraws when it changes
    final mode = controller.mode; // The current choice

    return Container( // A box that can have colour, size and padding
      padding: const EdgeInsets.all(14), // Space inside, around the content
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour
        borderRadius: BorderRadius.circular(14), // Rounds the corners
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Column( // Places the items below one another
        crossAxisAlignment: CrossAxisAlignment.start, // Items line up on the left
        children: [ // The items inside, in order
          Row( // Places the items side by side
            children: [ // The items inside, in order
              Icon(Icons.palette_outlined, size: 20, color: AppColors.primary), // Shows the palette icon
              const SizedBox(width: 8), // Empty space, 8 wide
              Text('Appearance', style: AppTheme.heading(size: 18)), // Shows the text "Appearance"
            ],
          ),
          const SizedBox(height: 12), // Empty space, 12 high
          Row( // Places the items side by side
            children: [ // The items inside, in order
              Expanded( // Takes an equal share of the width
                child: _ThemeOption( // One choice
                  icon: Icons.brightness_auto_rounded, // The icon
                  label: 'System', // The label
                  selected: mode == ThemeMode.system, // Whether it is chosen
                  onTap: () => controller.setMode(ThemeMode.system), // What happens on a tap
                ),
              ),
              const SizedBox(width: 8), // Empty space, 8 wide
              Expanded( // Takes an equal share of the width
                child: _ThemeOption( // One choice
                  icon: Icons.light_mode_rounded, // The icon
                  label: 'Light', // The label
                  selected: mode == ThemeMode.light, // Whether it is chosen
                  onTap: () => controller.setMode(ThemeMode.light), // What happens on a tap
                ),
              ),
              const SizedBox(width: 8), // Empty space, 8 wide
              Expanded( // Takes an equal share of the width
                child: _ThemeOption( // One choice
                  icon: Icons.dark_mode_rounded, // The icon
                  label: 'Dark', // The label
                  selected: mode == ThemeMode.dark, // Whether it is chosen
                  onTap: () => controller.setMode(ThemeMode.dark), // What happens on a tap
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget { // One choice inside the appearance card
  final IconData icon; // Holds the icon
  final String label; // Holds the label (text)
  final bool selected; // Whether this choice is on
  final VoidCallback onTap; // What happens on a tap

  const _ThemeOption({ // Constructor with the values it needs
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final color = selected ? AppColors.primary : AppColors.textMuted; // Chosen: primary, otherwise muted

    return GestureDetector( // Reacts to taps
      behavior: HitTestBehavior.opaque, // The whole box is tappable
      onTap: onTap, // What happens on a tap
      child: AnimatedContainer( // A box that changes smoothly
        duration: const Duration(milliseconds: 220), // How long the change takes
        curve: Curves.easeOutCubic, // How the change moves
        padding: const EdgeInsets.symmetric(vertical: 12), // Space inside
        decoration: BoxDecoration( // Colour, border and corners of a box
          color: selected ? AppColors.primarySoft : AppColors.background, // Chosen: soft primary
          borderRadius: BorderRadius.circular(12), // Rounds the corners
          border: Border.all( // The line around it
            color: selected ? AppColors.primary : AppColors.line, // Chosen: primary line
            width: selected ? 1.5 : 1, // Chosen: a little thicker
          ),
        ),
        child: Column( // Places the items below one another
          mainAxisSize: MainAxisSize.min, // Only as tall as needed
          children: [ // The items inside, in order
            Icon(icon, size: 22, color: color), // Shows the icon
            const SizedBox(height: 6), // Empty space, 6 high
            Text( // Shows the label
              label, // The text
              style: TextStyle( // Size, weight and colour of the text
                fontSize: 12, // Size
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500, // Chosen: bolder
                color: color, // Colour
              ),
            ),
          ],
        ),
      ),
    );
  }
}