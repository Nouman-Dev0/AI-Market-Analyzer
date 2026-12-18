import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/empty_state.dart'; // Imports the empty state
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../models/order.dart'; // Imports the order data model
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../providers/order_provider.dart'; // Imports the order provider
import 'receipt_upload_screen.dart'; // Imports the receipt upload screen

/// One order: the status steps, the receipt, and the buttons that fit
/// whose turn it is (buyer or seller).
class OrderDetailsScreen extends StatelessWidget { // The order details screen widget; it holds no changing state
  final String orderId; // Holds the order's id (text)
  const OrderDetailsScreen({super.key, required this.orderId}); // Constructor with the values this widget needs

  static const _steps = [ // The steps of an order
    'Request sent', // The text to show
    'Seller accepted', // The text to show
    'Receipt uploaded', // The text to show
    'Payment confirmed by seller', // The text to show
    'Phone received', // The text to show
  ];

  /// How many steps are finished (0 to 5).
  int _doneSteps(OrderStatus s) { // How many steps are done
    switch (s) { // Checks which sort order it is
      case OrderStatus.requested: // When it is "requested"
        return 1; // One step is done
      case OrderStatus.accepted: // When it is "accepted"
      case OrderStatus.paymentRejected: // When it is "payment rejected"
        return 2; // Two steps are done
      case OrderStatus.receiptUploaded: // When it is "receipt uploaded"
        return 3; // Three steps are done
      case OrderStatus.paymentApproved: // When it is "payment approved"
        return 4; // Four steps are done
      case OrderStatus.completed: // When it is "completed"
        return 5; // All steps are done
      case OrderStatus.rejected: // When it is "rejected"
      case OrderStatus.cancelled: // When it is "cancelled"
        return 0; // No step is done
    }
  }

  Future<void> _run(BuildContext context, Future<bool> Function() action, String okMessage) async { // Runs an action and shows the result
    final op = context.read<OrderProvider>(); // Gets the order state once, without redrawing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final ok = await action(); // Does the action
    messenger.showSnackBar(SnackBar(content: Text(ok ? okMessage : (op.actionError ?? 'Something went wrong.')))); // Shows the result at the bottom
  }

  Future<bool> _confirm(BuildContext context, String title, String body, String yes) async { // Asks the user to confirm something
    final r = await showDialog<bool>( // Waits for the answer of the pop-up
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
    return r == true; // Yes only when the user pressed yes
  }

  Future<String?> _askReason(BuildContext context, String title, String hint) async { // Asks the user to type a reason
    final controller = TextEditingController(); // Holds the typed reason
    final r = await showDialog<String>( // Waits for the text from the pop-up
      context: context, // Where it is shown
      builder: (ctx) => AlertDialog( // Builds the widget
        title: Text(title), // Shows a piece of text
        content: TextField(controller: controller, maxLines: 2, decoration: InputDecoration(hintText: hint)), // The main text or content
        actions: [ // The buttons of the dialog or bar
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), // A button that looks like plain text
          TextButton( // A button that looks like plain text
            onPressed: () => Navigator.pop(ctx, controller.text.trim()), // What happens when the button is pressed
            child: const Text('Send'), // Shows the text "Send"
          ),
        ],
      ),
    );
    controller.dispose(); // Frees the text field from memory
    return (r == null || r.isEmpty) ? null : r; // Nothing when no reason was typed
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes
    final me = context.watch<AuthProvider>().user; // The signed-in user
    final order = op.byId(orderId); // Finds the newest version of the order

    if (order == null) { // When the order is missing
      return Scaffold( // Returns the widget: the basic page layout
        appBar: AppBar(title: const Text('Order')), // The bar at the top of the screen
        body: const EmptyState(icon: Icons.search_off, message: 'This order could not be found.'), // Shown when there is nothing to list
      );
    }

    final isBuyer = me != null && me.id == order.buyerId; // Whether the user is the buyer
    final done = _doneSteps(order.status); // How many steps are done
    final closed = order.status == OrderStatus.rejected || order.status == OrderStatus.cancelled; // Whether the order was stopped

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Order details')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: ListView( // A scrolling list
          padding: const EdgeInsets.all(16), // Space inside, around the content: 16 on every side
          children: [ // The items inside, in order
            Text(order.listingTitle, style: AppTheme.heading(size: 22)), // Shows a piece of text
            const SizedBox(height: 4), // Empty space, 4 high
            Text(formatRs(order.listingPrice), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 17)), // Shows a piece of text
            const SizedBox(height: 4), // Empty space, 4 high
            Text( // Shows a piece of text
              isBuyer ? 'Seller: ${order.sellerName}' : 'Buyer: ${order.buyerName}', // The name of the other person
              style: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
            ),
            const SizedBox(height: 18), // Empty space, 18 high
            if (closed) // When the order was stopped
              InlineMessage( // A small message box inside the page
                text: order.status == OrderStatus.rejected // Says why it was stopped
                    ? 'The seller rejected this request.' // Text for a rejected request
                    : 'This request was cancelled.', // Text for a cancelled request
                isError: false, // Whether it is shown as an error: no
              )
            else // Otherwise
              Container( // A box that can have colour, size and padding
                padding: const EdgeInsets.all(14), // Space inside, around the content: 14 on every side
                decoration: BoxDecoration( // Colour, border and corners of a box
                  color: AppColors.card, // Colour: dark green
                  borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
                  border: Border.all(color: AppColors.line), // The line around it
                ),
                child: Column( // Places the items below one another
                  children: [ // The items inside, in order
                    for (var i = 0; i < _steps.length; i++) // Goes through all steps
                      Padding( // Adds empty space around its child
                        padding: const EdgeInsets.symmetric(vertical: 6), // Space inside, around the content
                        child: Row( // Places the items side by side
                          children: [ // The items inside, in order
                            Icon( // Shows an icon
                              i < done // Whether this step is done
                                  ? Icons.check_circle // A tick for a finished step
                                  : (i == done ? Icons.radio_button_checked : Icons.radio_button_unchecked), // A dot for the current step, an empty circle later
                              color: i < done // The colour depends on the progress
                                  ? AppColors.primary // Green for a finished step
                                  : (i == done ? AppColors.accent : AppColors.textMuted), // Orange for the current step, grey later
                            ),
                            const SizedBox(width: 12), // Empty space, 12 wide
                            Expanded( // Takes the space that is left
                              child: Text( // Shows a piece of text
                                _steps[i], // The name of this step
                                style: TextStyle( // Size, weight and colour of the text
                                  fontWeight: i == done ? FontWeight.w700 : FontWeight.w400, // How bold the text is
                                  color: i <= done ? AppColors.text : AppColors.textMuted, // Colour
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (order.receiptUrl != null) ...[ // Only when there is a receipt
              const SizedBox(height: 18), // Empty space, 18 high
              const Text('Receipt', style: TextStyle(fontWeight: FontWeight.w700)), // Shows the text "Receipt"
              const SizedBox(height: 8), // Empty space, 8 high
              ClipRRect( // Cuts the child to rounded corners
                borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
                child: Image.network( // Shows an image
                  order.receiptUrl!, // The link to the receipt photo
                  height: 260, // Height: 260
                  width: double.infinity, // Width: all the space there is
                  fit: BoxFit.contain, // How the image fills its space: contain
                  errorBuilder: (_, _, _) => const SizedBox( // Shown when the image cannot load
                    height: 80, // Height: 80
                    child: Center(child: Text('Receipt could not be loaded.')), // Centres its child
                  ),
                ),
              ),
            ],
            if (order.status == OrderStatus.paymentRejected && order.rejectReason != null) ...[ // Shows why the receipt was rejected
              const SizedBox(height: 14), // Empty space, 14 high
              InlineMessage(text: 'The seller rejected the receipt: ${order.rejectReason}'), // A small message box inside the page
            ],
            const SizedBox(height: 20), // Empty space, 20 high
            if (op.actionError != null) InlineMessage(text: op.actionError!), // Shows the error, if there is one
            ..._actions(context, op, order, isBuyer), // Adds the buttons this user can press
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, OrderProvider op, Order order, bool isBuyer) { // Chooses the buttons for this status
    const gap = SizedBox(height: 12); // Space between the items
    Widget note(String text) => // Builds a grey line of explanation
        Text(text, style: const TextStyle(color: AppColors.textMuted, height: 1.4)); // Shows a piece of text

    if (isBuyer) { // For the buyer
      switch (order.status) { // Depends on the status of the order
        case OrderStatus.requested: // When it is "requested"
          return [ // Returns this list
            note('Waiting for the seller to accept your request.'), // Explains to the user what happens next
            gap, // Empty space between items
            AppButton( // The app's standard button
              label: 'Cancel request', // The label: 'Cancel request'
              outlined: true, // Uses the bordered style: yes
              onPressed: op.busy // Cannot be pressed while something is running
                  ? null // If so: nothing
                  : () async { // Otherwise runs this
                      final yes = await _confirm(context, 'Cancel request?', 'The seller will no longer see it.', 'Cancel request'); // Asks first: "Cancel request?"
                      if (!yes || !context.mounted) return; // Stops when the user said no or left the screen
                      await _run(context, () => op.cancel(order.id), 'Request cancelled.'); // Does it: cancel, then shows a message
                    },
            ),
          ];
        case OrderStatus.accepted: // When it is "accepted"
        case OrderStatus.paymentRejected: // When it is "payment rejected"
          return [ // Returns this list
            note('Meet the seller, inspect the phone, then pay them directly and upload your receipt.'), // Explains to the user what happens next
            gap, // Empty space between items
            AppButton( // The app's standard button
              label: order.status == OrderStatus.paymentRejected ? 'Upload a new receipt' : 'Upload receipt', // The label
              accent: true, // Uses the orange style: yes
              onPressed: () => Navigator.push( // What happens when the button is pressed
                context, // Passes the current screen context
                MaterialPageRoute(builder: (_) => ReceiptUploadScreen(orderId: order.id)), // Opens a new full screen
              ),
            ),
          ];
        case OrderStatus.receiptUploaded: // When it is "receipt uploaded"
          return [note('Waiting for the seller to check their account and confirm your payment.')]; // Explains to the user what happens next
        case OrderStatus.paymentApproved: // When it is "payment approved"
          return [ // Returns this list
            note('The seller confirmed your payment. Tap below once you have the phone in your hands.'), // Explains to the user what happens next
            gap, // Empty space between items
            AppButton( // The app's standard button
              label: 'I received the phone', // The label: 'I received the phone'
              accent: true, // Uses the orange style: yes
              loading: op.busy, // Shows a spinner while working
              onPressed: () async { // What happens when the button is pressed
                final yes = await _confirm(context, 'Received the phone?', 'This completes the order.', 'Yes, received'); // Asks first: "Received the phone?"
                if (!yes || !context.mounted) return; // Stops when the user said no or left the screen
                await _run(context, () => op.confirmReceived(order.id), 'Order completed.'); // Does it: confirm received, then shows a message
              },
            ),
          ];
        case OrderStatus.completed: // When it is "completed"
          return [note('This order is complete. Enjoy your phone!')]; // Explains to the user what happens next
        case OrderStatus.rejected: // When it is "rejected"
        case OrderStatus.cancelled: // When it is "cancelled"
          return []; // No buttons
      }
    }

    // Seller
    switch (order.status) { // Depends on the status of the order
      case OrderStatus.requested: // When it is "requested"
        return [ // Returns this list
          note('A buyer wants this phone. Accept to arrange a meeting.'), // Explains to the user what happens next
          gap, // Empty space between items
          AppButton( // The app's standard button
            label: 'Accept request', // The label: 'Accept request'
            accent: true, // Uses the orange style: yes
            loading: op.busy, // Shows a spinner while working
            onPressed: () => _run(context, () => op.respond(order.id, accept: true), 'Request accepted.'), // What happens when the button is pressed
          ),
          gap, // Empty space between items
          AppButton( // The app's standard button
            label: 'Reject request', // The label: 'Reject request'
            outlined: true, // Uses the bordered style: yes
            onPressed: op.busy // Cannot be pressed while something is running
                ? null // If so: nothing
                : () async { // Otherwise runs this
                    final yes = await _confirm(context, 'Reject request?', 'The buyer will be told.', 'Reject'); // Asks first: "Reject request?"
                    if (!yes || !context.mounted) return; // Stops when the user said no or left the screen
                    await _run(context, () => op.respond(order.id, accept: false), 'Request rejected.'); // Does it: respond, then shows a message
                  },
          ),
        ];
      case OrderStatus.accepted: // When it is "accepted"
        return [note('Waiting for the buyer to inspect the phone, pay and upload the receipt.')]; // Explains to the user what happens next
      case OrderStatus.receiptUploaded: // When it is "receipt uploaded"
        return [ // Returns this list
          note('Check your Easypaisa, JazzCash or bank account. Only approve if the money has really arrived.'), // Explains to the user what happens next
          gap, // Empty space between items
          AppButton( // The app's standard button
            label: 'Approve payment', // The label: 'Approve payment'
            accent: true, // Uses the orange style: yes
            loading: op.busy, // Shows a spinner while working
            onPressed: () => _run(context, () => op.reviewReceipt(order.id, approve: true), 'Payment confirmed.'), // What happens when the button is pressed
          ),
          gap, // Empty space between items
          AppButton( // The app's standard button
            label: 'Reject receipt', // The label: 'Reject receipt'
            outlined: true, // Uses the bordered style: yes
            onPressed: op.busy // Cannot be pressed while something is running
                ? null // If so: nothing
                : () async { // Otherwise runs this
                    final reason = await _askReason(context, 'Why reject the receipt?', 'e.g. money has not arrived'); // Asks for the reason
                    if (reason == null || !context.mounted) return; // Stops without a reason or when the screen was closed
                    await _run(context, () => op.reviewReceipt(order.id, approve: false, reason: reason), 'Receipt rejected.'); // Does it: review receipt, then shows a message
                  },
          ),
        ];
      case OrderStatus.paymentRejected: // When it is "payment rejected"
        return [note('You rejected the receipt. Waiting for the buyer to upload a new one.')]; // Explains to the user what happens next
      case OrderStatus.paymentApproved: // When it is "payment approved"
        return [note('Hand the phone over. The order completes when the buyer confirms they received it.')]; // Explains to the user what happens next
      case OrderStatus.completed: // When it is "completed"
        return [note('This order is complete. The listing is marked as sold.')]; // Explains to the user what happens next
      case OrderStatus.rejected: // When it is "rejected"
      case OrderStatus.cancelled: // When it is "cancelled"
        return []; // No buttons
    }
  }
}
