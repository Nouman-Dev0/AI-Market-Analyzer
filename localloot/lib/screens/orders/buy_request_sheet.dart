import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../models/listing.dart'; // Imports the listing data model
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../providers/order_provider.dart'; // Imports the order provider

/// Opens the "Send buy request" sheet. The product page (partner) calls this
/// from its Buy request button: showBuyRequestSheet(context, listing);
Future<void> showBuyRequestSheet(BuildContext context, Listing listing) { // Opens the sheet to ask for a phone
  return showModalBottomSheet<void>( // Opens a sheet from the bottom
    context: context, // Where it is shown
    isScrollControlled: true, // Lets the sheet grow taller than half the screen: yes
    backgroundColor: AppColors.card, // Background colour: dark green
    shape: const RoundedRectangleBorder( // A shape with rounded corners
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)), // Rounds the corners
    ),
    builder: (_) => _BuyRequestSheet(listing: listing), // Builds the widget
  );
}

class _BuyRequestSheet extends StatelessWidget { // The buy request sheet widget; it holds no changing state
  final Listing listing; // Holds the listing
  const _BuyRequestSheet({required this.listing}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes
    final me = context.read<AuthProvider>().user; // The signed-in user
    final isOwn = me != null && me.id == listing.sellerId; // Whether the user is the seller
    final already = op.buyerHasActiveOrderFor(listing.id); // Whether the user already asked for this phone

    String? blocked; // Holds the blocked (text, may be empty)
    if (isOwn) blocked = 'This is your own listing.'; // Nobody can buy their own phone
    if (already) blocked = 'You already have a request for this phone. Find it in My Orders.'; // Nobody can ask twice

    Future<void> send() async { // Handles "send" when the user asks for it
      final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
      final navigator = Navigator.of(context); // Used to open and close screens
      final ok = await context.read<OrderProvider>().createOrder(listing); // Sends the request
      if (ok) { // After success
        navigator.pop(); // Closes the screen
        messenger.showSnackBar(const SnackBar(content: Text('Request sent. Track it in My Orders.'))); // Shows the result at the bottom
      }
    }

    return Padding( // Returns the widget: adds empty space around its child
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom), // Space inside, around the content
      child: SingleChildScrollView( // Makes the content scroll when it is too tall
        child: Column( // Places the items below one another
          mainAxisSize: MainAxisSize.min, // How much space it takes along the main direction: min
          crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
          children: [ // The items inside, in order
            Text('Send buy request', style: AppTheme.heading(size: 22)), // Shows the text "Send buy request"
            const SizedBox(height: 12), // Empty space, 12 high
            Text(listing.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)), // Shows a piece of text
            Text(formatRs(listing.askingPrice), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)), // Shows a piece of text
            const SizedBox(height: 6), // Empty space, 6 high
            Text('Seller: ${listing.sellerName}, ${listing.sellerCity}', style: const TextStyle(color: AppColors.textMuted)), // Shows a piece of text
            if (listing.paymentPreferences.isNotEmpty) // Only when payment methods are given
              Text('Accepts: ${listing.paymentPreferences.join(', ')}', style: const TextStyle(color: AppColors.textMuted)), // Shows a piece of text
            const SizedBox(height: 16), // Empty space, 16 high
            const Text('How it works', style: TextStyle(fontWeight: FontWeight.w700)), // Shows the text "How it works"
            const SizedBox(height: 6), // Empty space, 6 high
            const Text( // Shows a piece of text
              '1. The seller accepts your request.\n' // The text to show
              '2. Meet in a public place and inspect the phone.\n' // The text to show
              '3. Pay the seller directly and upload your receipt.\n' // The text to show
              '4. The seller checks their account and confirms.\n' // The text to show
              '5. You confirm you received the phone.\n\n' // The text to show
              'LocalLoot never handles the money.', // The text to show
              style: TextStyle(height: 1.4), // Size, weight and colour of the text
            ),
            const SizedBox(height: 16), // Empty space, 16 high
            if (blocked != null) InlineMessage(text: blocked, isError: false), // Says why a request is not possible
            if (op.actionError != null) InlineMessage(text: op.actionError!), // Shows the error, if there is one
            AppButton( // The app's standard button
              label: 'Send request', // The label: 'Send request'
              accent: true, // Uses the orange style: yes
              loading: op.busy, // Shows a spinner while working
              onPressed: blocked == null ? send : null, // What happens when the button is pressed
            ),
          ],
        ),
      ),
    );
  }
}
