import 'dart:io'; // Imports files and network errors

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:image_picker/image_picker.dart'; // Imports the camera and gallery picker
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/order_provider.dart'; // Imports the order provider

/// Buyer uploads a screenshot or photo of the payment receipt.
class ReceiptUploadScreen extends StatefulWidget { // The receipt upload screen widget; it can change while open
  final String orderId; // Holds the order's id (text)
  const ReceiptUploadScreen({super.key, required this.orderId}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  State<ReceiptUploadScreen> createState() => _ReceiptUploadScreenState(); // Creates the state object for this widget
}

class _ReceiptUploadScreenState extends State<ReceiptUploadScreen> { // The changing state of the receipt upload screen
  File? _receipt; // Holds the receipt (may be empty)

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<OrderProvider>().actionError = null; // Clears the old error, if still open
    });
  }

  Future<void> _pick(ImageSource source) async { // Lets the user choose a photo of the receipt
    final x = await ImagePicker().pickImage(source: source, imageQuality: 85, maxWidth: 1800); // Opens the camera or gallery
    if (x != null && mounted) setState(() => _receipt = File(x.path)); // Keeps the chosen photo and redraws
  }

  Future<void> _upload() async { // Handles "upload" when the user asks for it
    final file = _receipt; // The chosen receipt
    if (file == null) return; // Stops when the file is missing
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final navigator = Navigator.of(context); // Used to open and close screens
    final ok = await context.read<OrderProvider>().uploadReceipt(widget.orderId, file); // Uploads the receipt
    if (ok) { // After success
      navigator.pop(); // Closes the screen
      messenger.showSnackBar(const SnackBar(content: Text('Receipt sent. The seller will check their account.'))); // Shows the result at the bottom
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final op = context.watch<OrderProvider>(); // Gets the order state and redraws when it changes

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Upload receipt')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          padding: const EdgeInsets.all(20), // Space inside, around the content: 20 on every side
          child: Column( // Places the items below one another
            crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
            children: [ // The items inside, in order
              Text('Payment receipt', style: AppTheme.heading(size: 22)), // Shows the text "Payment receipt"
              const SizedBox(height: 8), // Empty space, 8 high
              const Text( // Shows a piece of text
                'Pay the seller directly (Easypaisa, JazzCash or bank transfer) after you have inspected the phone, then upload the receipt. ' // The text to show
                'Only you and the seller can see it. The seller checks their own account before confirming.', // The text to show
                style: TextStyle(color: AppColors.textMuted, height: 1.4), // Size, weight and colour of the text
              ),
              const SizedBox(height: 18), // Empty space, 18 high
              Container( // A box that can have colour, size and padding
                height: 260, // Height: 260
                width: double.infinity, // Width: all the space there is
                decoration: BoxDecoration( // Colour, border and corners of a box
                  color: AppColors.card, // Colour: dark green
                  borderRadius: BorderRadius.circular(14), // Rounds the corners: radius 14
                  border: Border.all(color: AppColors.line), // The line around it
                ),
                clipBehavior: Clip.antiAlias, // Cuts off anything outside the corners
                child: _receipt == null // Shows a hint until a photo is chosen
                    ? const Center(child: Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.textMuted)) // If so: centres its child
                    : Image.file(_receipt!, fit: BoxFit.contain), // If not: shows an image
              ),
              const SizedBox(height: 14), // Empty space, 14 high
              Row( // Places the items side by side
                children: [ // The items inside, in order
                  Expanded( // Takes the space that is left
                    child: AppButton( // The app's standard button
                      label: 'Gallery', // The label: 'Gallery'
                      outlined: true, // Uses the bordered style: yes
                      icon: Icons.photo_library_outlined, // The icon: photo library icon
                      onPressed: () => _pick(ImageSource.gallery), // What happens when the button is pressed
                    ),
                  ),
                  const SizedBox(width: 12), // Empty space, 12 wide
                  Expanded( // Takes the space that is left
                    child: AppButton( // The app's standard button
                      label: 'Camera', // The label: 'Camera'
                      outlined: true, // Uses the bordered style: yes
                      icon: Icons.photo_camera_outlined, // The icon: photo camera icon
                      onPressed: () => _pick(ImageSource.camera), // What happens when the button is pressed
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18), // Empty space, 18 high
              if (op.actionError != null) InlineMessage(text: op.actionError!), // Shows the error, if there is one
              AppButton( // The app's standard button
                label: 'Send receipt', // The label: 'Send receipt'
                accent: true, // Uses the orange style: yes
                loading: op.busy, // Shows a spinner while working
                onPressed: _receipt == null ? null : _upload, // What happens when the button is pressed
              ),
            ],
          ),
        ),
      ),
    );
  }
}
