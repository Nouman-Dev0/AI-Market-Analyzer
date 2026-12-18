import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../core/widgets/loading_shimmer.dart'; // Imports the loading shimmer
import '../../models/order.dart'; // Imports the order data model
import '../../providers/order_provider.dart'; // Imports the order provider
import 'order_details_screen.dart'; // Imports the order details screen

enum OrderRole { buyer, seller } // The possible values of order role

/// Orders where I am the buyer. The Profile screen (partner) links here.
class MyOrdersScreen extends StatefulWidget { // The my orders screen widget; it can change while open
  const MyOrdersScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<MyOrdersScreen> createState() => _MyOrdersScreenState(); // Creates the state object for this widget
}

class _MyOrdersScreenState extends State<MyOrdersScreen> { // The changing state of my orders screen
  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<OrderProvider>().load(); // If still open: load
    });
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes
    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('My Orders')), // The bar at the top of the screen
      body: OrderListView(orders: op.buying, role: OrderRole.buyer), // The main content of the page
    );
  }
}

/// Reusable list used by My Orders (buyer) and the Orders tab (seller).
class OrderListView extends StatelessWidget { // The order list view widget; it holds no changing state
  final List<Order> orders; // Holds the orders
  final OrderRole role; // Holds the role
  const OrderListView({super.key, required this.orders, required this.role}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes
    if (op.loading && orders.isEmpty) return const ListShimmer(); // Grey boxes while loading for the first time
    if (op.error != null && orders.isEmpty) { // When loading failed and there is nothing to show
      return ErrorState(message: op.error!, onRetry: op.load); // Returns the widget: shown when loading failed, with a retry button
    }
    return RefreshIndicator( // Returns the widget: reloads when the user pulls down
      onRefresh: op.load, // What happens when the user pulls to refresh
      child: orders.isEmpty // Shows a message when there are no orders
          ? ListView( // If so: a scrolling list
              children: const [ // The items inside, in order
                SizedBox(height: 60), // Empty space, 60 high
                EmptyState(icon: Icons.receipt_long_outlined, message: 'No orders yet.'), // Shown when there is nothing to list
              ],
            )
          : ListView.separated( // If not: a scrolling list
              padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
              itemCount: orders.length, // How many items there are
              separatorBuilder: (_, _) => const SizedBox(height: 12), // Builds the space between items
              itemBuilder: (_, i) => OrderTile(order: orders[i], role: role), // Builds one item
            ),
    );
  }
}

class OrderTile extends StatelessWidget { // The order tile widget; it holds no changing state
  final Order order; // Holds the order
  final OrderRole role; // Holds the role
  const OrderTile({super.key, required this.order, required this.role}); // Constructor with the values this widget needs

  /// True when the next move belongs to me.
  bool get _myTurn { // Whether this user has to act now
    if (role == OrderRole.seller) { // For the seller
      return order.status == OrderStatus.requested || order.status == OrderStatus.receiptUploaded; // New requests and receipts need an answer
    }
    return order.status == OrderStatus.accepted || // The buyer acts after acceptance
        order.status == OrderStatus.paymentRejected || // The order is "payment rejected", or
        order.status == OrderStatus.paymentApproved; // The order is "payment approved"
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final other = role == OrderRole.seller ? 'Buyer: ${order.buyerName}' : 'Seller: ${order.sellerName}'; // The name of the other person

    return InkWell( // Returns the widget: reacts to taps with a ripple effect
      borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
      onTap: () => Navigator.push( // What happens on a tap
        context, // Passes the current screen context
        MaterialPageRoute(builder: (_) => OrderDetailsScreen(orderId: order.id)), // Opens a new full screen
      ),
      child: Container( // A box that can have colour, size and padding
        padding: const EdgeInsets.all(12), // Space inside, around the content: 12 on every side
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
                width: 64, // Width: 64
                height: 64, // Height: 64
                child: order.listingPhotoUrl == null // Shows an icon when there is no photo
                    ? Container(color: AppColors.raised, child: const Icon(Icons.phone_android, color: AppColors.primary)) // If so: a box that can have colour, size and padding
                    : Image.network( // If not: shows an image
                        order.listingPhotoUrl!, // The photo of the phone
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
                  Text(order.listingTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
                  Text(formatRs(order.listingPrice), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)), // Shows a piece of text
                  Text(other, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)), // Shows a piece of text
                  const SizedBox(height: 6), // Empty space, 6 high
                  Wrap( // Places items in a row and wraps to the next line
                    spacing: 6, // Space between items in a row: 6
                    children: [ // The items inside, in order
                      StatusChip(label: order.status.label), // A small coloured label
                      if (_myTurn) // Only when this user has to act
                        const StatusChip(label: 'Your turn', background: AppColors.accent, foreground: AppColors.onAccent), // A small coloured label
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted), // Shows the chevron right icon
          ],
        ),
      ),
    );
  }
}
