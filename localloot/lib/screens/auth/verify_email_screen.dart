import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider

/// Shown until the email is verified. The user taps the link in their email and
/// comes back; the app then checks by itself, and the button checks again.
class VerifyEmailScreen extends StatefulWidget { // The verify email screen widget; it can change while open
  const VerifyEmailScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState(); // Creates the state object for this widget
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> { // The changing state of the verify email screen
  late final AppLifecycleListener _listener; // Holds the listener

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    _listener = AppLifecycleListener( // Watches when the app is opened again
      onResume: () => context.read<AuthProvider>().checkVerifiedQuietly(), // Checks the email when the user comes back
    );
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _listener.dispose(); // Frees the listener object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes
    final email = auth.user?.email ?? ''; // The email address, or empty

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Verify your email')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: Center( // Centres its child
          child: SingleChildScrollView( // Makes the content scroll when it is too tall
            padding: const EdgeInsets.all(24), // Space inside, around the content: 24 on every side
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                const Icon(Icons.mark_email_unread_outlined, size: 72, color: AppColors.primary), // Shows the mark email unread icon
                const SizedBox(height: 16), // Empty space, 16 high
                Text('Check your email', style: AppTheme.heading(size: 26)), // Shows the text "Check your email"
                const SizedBox(height: 10), // Empty space, 10 high
                Text( // Shows a piece of text
                  'Open the verification link we sent to\n$email\n\nThen come back here. No email? Check your spam folder, or tap Resend link.', // The text to show
                  textAlign: TextAlign.center, // How the text lines up: center
                  style: const TextStyle(color: AppColors.textMuted, height: 1.4), // Size, weight and colour of the text
                ),
                const SizedBox(height: 24), // Empty space, 24 high
                if (auth.info != null) InlineMessage(text: auth.info!, isError: false), // Shows the information message, if there is one
                if (auth.error != null) InlineMessage(text: auth.error!), // Shows the error, if there is one
                AppButton( // The app's standard button
                  label: 'I have verified my email', // The label: 'I have verified my email'
                  onPressed: () => context.read<AuthProvider>().checkVerified(), // What happens when the button is pressed
                  loading: auth.busy, // Shows a spinner while working
                ),
                const SizedBox(height: 12), // Empty space, 12 high
                AppButton( // The app's standard button
                  label: 'Resend link', // The label: 'Resend link'
                  outlined: true, // Uses the bordered style: yes
                  onPressed: auth.busy ? null : () => context.read<AuthProvider>().resendVerification(), // What happens when the button is pressed
                ),
                const SizedBox(height: 8), // Empty space, 8 high
                TextButton( // A button that looks like plain text
                  onPressed: () => context.read<AuthProvider>().signOut(), // What happens when the button is pressed
                  child: const Text( // Shows a piece of text
                    'Use a different account', // The text to show
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600), // Size, weight and colour of the text
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
