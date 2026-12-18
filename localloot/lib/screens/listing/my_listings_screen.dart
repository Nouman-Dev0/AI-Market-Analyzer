import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../core/widgets/loading_shimmer.dart'; // Imports the loading shimmer
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/listing_provider.dart'; // Imports the listing provider
import '../../providers/order_provider.dart'; // Imports the order provider
import '../orders/my_orders_screen.dart'; // Imports my orders screen
import 'sell_form_screen.dart'; // Imports the sell form screen

/// The seller's space: Active and Sold tabs, and Orders when enabled.
class MyListingsScreen extends StatefulWidget { // The my listings screen widget; it can change while open
  const MyListingsScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<MyListingsScreen> createState() => _MyListingsScreenState(); // Creates the state object for this widget
}

class _MyListingsScreenState extends State<MyListingsScreen> { // The changing state of my listings screen
  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<ListingProvider>().loadMyListings(); // If still open: load my listings
    });
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final pending = context.watch<OrderProvider>().sellerPendingCount; // How many orders wait for the seller
    final active = lp.myListings.where((l) => l.status == ListingStatus.active).toList(); // Phones that are still for sale
    final sold = lp.myListings.where((l) => l.status == ListingStatus.sold).toList(); // Phones that were sold

    return DefaultTabController( // Connects the tabs to their pages
      length: kOrdersEnabled ? 3 : 2, // Three tabs with orders, otherwise two
      child: Scaffold( // The basic page layout
        appBar: AppBar( // The bar at the top of the screen
          title: const Text('My Listings'), // Shows the text "My Listings"
          bottom: TabBar( // The tabs below the title
            labelColor: AppColors.text, // Label color: cream
            unselectedLabelColor: AppColors.textMuted, // Paler text for tabs that are not open
            indicatorColor: AppColors.accent, // Indicator color: orange
            tabs: [ // The tab names
              const Tab(text: 'Active'), // Tab for phones that are for sale
              const Tab(text: 'Sold'), // Tab for sold phones
              if (kOrdersEnabled) // Only when the orders feature is switched on
                Tab( // Tab for orders
                  child: Row( // Places the items side by side
                    mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
                    children: [ // The items inside, in order
                      const Text('Orders'), // Shows the text "Orders"
                      if (pending > 0) ...[ // Only when something is waiting
                        const SizedBox(width: 6), // Empty space, 6 wide
                        Badge(label: Text('$pending')), // Small number on the tab
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        body: TabBarView( // The main content of the page
          children: [ // The items inside, in order
            _buildList( // Builds the page of one tab
              context, // Passes the current screen context
              lp, // The listing state
              active, // The phones for sale
              isActiveTab: true, // Is active tab: yes
              emptyMessage: 'Your first listing takes 2 minutes.', // Empty message: 'Your first listing takes 2 minutes.'
              showSellButton: true, // Show sell button: yes
            ),
            _buildList( // Builds the page of one tab
              context, // Passes the current screen context
              lp, // The listing state
              sold, // The sold phones
              isActiveTab: false, // Is active tab: no
              emptyMessage: 'Sold phones will show up here.', // Empty message: 'Sold phones will show up here.'
            ),
            if (kOrdersEnabled) const _SellerOrdersTab(), // Only when the orders feature is switched on
          ],
        ),
      ),
    );
  }

  Widget _buildList( // Builds a list of the user's own phones
    BuildContext context, // Takes the context
    ListingProvider lp, // The state of the listings
    List<Listing> items, { // The phones to show
    required bool isActiveTab, // Says: is active tab (required)
    required String emptyMessage, // Takes the empty message (required)
    bool showSellButton = false, // Says: show sell button; default: false
  }) { // Starts the function body
    if (lp.myLoading && lp.myListings.isEmpty) return const ListShimmer(); // Grey boxes while loading for the first time
    if (lp.myError != null && lp.myListings.isEmpty) { // When loading failed and there is nothing to show
      return ErrorState(message: lp.myError!, onRetry: lp.loadMyListings); // Returns the widget: shown when loading failed, with a retry button
    }
    return RefreshIndicator( // Returns the widget: reloads when the user pulls down
      onRefresh: lp.loadMyListings, // What happens when the user pulls to refresh
      child: items.isEmpty // Shows a message when the list is empty
          ? ListView( // If so: a scrolling list
              children: [ // The items inside, in order
                const SizedBox(height: 60), // Empty space, 60 high
                EmptyState( // Shown when there is nothing to list
                  icon: Icons.sell_outlined, // The icon: sell icon
                  message: emptyMessage, // The message to show
                  actionLabel: showSellButton ? 'Sell a phone' : null, // Offers to sell a phone, when that makes sense
                  onAction: showSellButton // Only with the sell button
                      ? () => Navigator.push( // Opens the sell form
                            context, // Passes the current screen context
                            MaterialPageRoute(builder: (_) => const SellFormScreen()), // Opens a new full screen
                          )
                      : null, // If not: nothing
                ),
              ],
            )
          : ListView.separated( // If not: a scrolling list
              padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
              itemCount: items.length, // How many items there are
              separatorBuilder: (_, _) => const SizedBox(height: 12), // Builds the space between items
              itemBuilder: (_, i) => _ListingCard(listing: items[i], canManage: isActiveTab), // Builds one item
            ),
    );
  }
}

class _SellerOrdersTab extends StatelessWidget { // The seller orders tab widget; it holds no changing state
  const _SellerOrdersTab(); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes
    return OrderListView(orders: op.selling, role: OrderRole.seller); // Shows the orders where the user is the seller
  }
}

class _ListingCard extends StatelessWidget { // The listing card widget; it holds no changing state
  final Listing listing; // Holds the listing
  final bool canManage; // Whether the owner can edit and delete it
  const _ListingCard({required this.listing, required this.canManage}); // Constructor with the values it needs

  Future<bool> _confirm(BuildContext context, String title, String body, String yes) async { // Asks the user to confirm something
    final result = await showDialog<bool>( // Waits for the answer of the pop-up
      context: context, // Where it is shown
      builder: (ctx) => AlertDialog( // Builds the widget
        title: Text(title), // Shows a piece of text
        content: Text(body), // Shows a piece of text
        actions: [ // The buttons of the dialog or bar
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), // A button that looks like plain text
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)), // A button that looks like plain text
        ],
      ),
    );
    return result == true; // Yes only when the user pressed yes
  }

  Future<void> _onMenu(BuildContext context, String action) async { // Runs when a menu item is chosen
    final lp = context.read<ListingProvider>(); // Gets the listing state once, without redrawing
    final op = context.read<OrderProvider>(); // Gets the order state once, without redrawing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom

    if (action == 'edit') { // The user chose "Edit"
      Navigator.push( // Opens a new screen
        context, // Passes the current screen context
        MaterialPageRoute(builder: (_) => SellFormScreen(existing: listing)), // Opens a new full screen
      );
      return; // Stops here
    }

    if (action == 'sold') { // The user chose "Mark as sold"
      final yes = await _confirm(context, 'Mark as sold?', 'It will leave the feed and move to your Sold tab.', 'Mark as sold'); // Asks first: "Mark as sold?"
      if (!yes) return; // Stops when the user said no
      final ok = await lp.markAsSold(listing.id); // Marks the phone as sold
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'Marked as sold.' : (lp.actionError ?? 'Something went wrong.')))); // Shows the result at the bottom
      return; // Stops here
    }

    if (action == 'delete') { // The user chose "Delete"
      if (op.hasActiveOrderFor(listing.id)) { // A phone with an open order cannot be deleted
        messenger.showSnackBar(const SnackBar(content: Text('Finish or reject the open order for this phone first.'))); // Shows the result at the bottom
        return; // Stops here
      }
      if (!context.mounted) return; // Stops if the screen was closed meanwhile
      final yes = await _confirm(context, 'Delete listing?', 'This cannot be undone.', 'Delete'); // Asks first: "Delete listing?"
      if (!yes) return; // Stops when the user said no
      final ok = await lp.deleteListing(listing.id); // Deletes the listing
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'Listing deleted.' : (lp.actionError ?? 'Something went wrong.')))); // Shows the result at the bottom
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final hasOrder = context.watch<OrderProvider>().hasActiveOrderFor(listing.id); // Whether this phone has an open order
    final sold = listing.status == ListingStatus.sold; // Whether the phone is sold

    Widget statusChip; // Holds the status chip
    if (sold) { // When it is sold
      statusChip = const StatusChip(label: 'Sold', background: AppColors.mutedSoft, foreground: AppColors.textMuted); // Grey "Sold" label
    } else if (hasOrder) { // When there is an open order
      statusChip = const StatusChip(label: 'Pending order', background: AppColors.accentSoft, foreground: AppColors.text); // Orange "Pending order" label
    } else { // Otherwise
      statusChip = const StatusChip(label: 'Active'); // Green "Active" label
    }

    return Container( // Returns the widget: a box that can have colour, size and padding
      padding: const EdgeInsets.all(10), // Space inside, around the content: 10 on every side
      decoration: BoxDecoration( // Colour, border and corners of a box
        color: AppColors.card, // Colour: dark green
        borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
        border: Border.all(color: AppColors.line), // The line around it
      ),
      child: Row( // Places the items side by side
        children: [ // The items inside, in order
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
                      errorBuilder: (_, _, _) => Container( // Shown when the image cannot load
                        color: AppColors.raised, // Colour: lighter dark green
                        child: const Icon(Icons.broken_image_outlined, color: AppColors.primary), // Shows the broken image icon
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12), // Empty space, 12 wide
          Expanded( // Takes the space that is left
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                Text(listing.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
                const SizedBox(height: 4), // Empty space, 4 high
                Text(formatRs(listing.askingPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)), // Shows a piece of text
                const SizedBox(height: 6), // Empty space, 6 high
                statusChip, // Shows the status label
              ],
            ),
          ),
          if (canManage) // Only for phones that can still be changed
            PopupMenuButton<String>( // The menu with three dots
              onSelected: (a) => _onMenu(context, a), // What happens when it is selected
              itemBuilder: (_) => const [ // Builds one item
                PopupMenuItem(value: 'edit', child: Text('Edit')), // Menu item: edit
                PopupMenuItem(value: 'sold', child: Text('Mark as sold')), // Menu item: sold
                PopupMenuItem(value: 'delete', child: Text('Delete')), // Menu item: delete
              ],
            ),
        ],
      ),
    );
  }
}
