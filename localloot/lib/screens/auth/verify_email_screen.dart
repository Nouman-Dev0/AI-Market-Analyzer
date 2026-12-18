import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/error_state.dart'; // Imports the inline message
import '../../providers/auth_provider.dart'; // Imports the auth provider

/// Shown until the person has tapped the link in the verification email.
class VerifyEmailScreen extends StatefulWidget { // The verify email screen widget; it can change while open
  const VerifyEmailScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState(); // Creates the state object for this widget
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> with WidgetsBindingObserver { // The changing state of the screen
  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addObserver(this); // Listens for the person coming back from their email app
    // The messages are not cleared here: after signup they may hold
    // "Your account is ready, but the email could not be sent".
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    WidgetsBinding.instance.removeObserver(this); // Stops listening
    super.dispose(); // Runs Flutter's own cleanup
  }

  @override // Replaces the version from the parent class
  void didChangeAppLifecycleState(AppLifecycleState state) { // Runs when the app goes to the background or comes back
    if (state == AppLifecycleState.resumed) { // The person is back
      context.read<AuthProvider>().checkVerifiedQuietly(); // Checks quietly; AuthGate opens the app if it worked
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes
    final email = auth.user?.email ?? ''; // The address the link was sent to

    return Scaffold( // Returns the widget: the basic page layout
      body: SafeArea( // Keeps content away from the notch and system bars
        child: Center( // Centres its child
          child: SingleChildScrollView( // Makes the content scroll when it is too tall
            padding: const EdgeInsets.all(24), // Space inside, around the content: 24 on every side
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                Icon(Icons.mark_email_unread_outlined, size: 72, color: AppColors.primary), // Shows an email icon
                const SizedBox(height: 18), // Empty space, 18 high

                Text('Check your email', style: AppTheme.heading(size: 28)), // The title

                const SizedBox(height: 10), // Empty space, 10 high

                Text( // Explains what to do
                  email.isEmpty // Uses the address when it is known
                      ? 'We sent you a verification link. Tap it, then come back here.'
                      : 'We sent a verification link to $email. Tap it, then come back here.',
                  textAlign: TextAlign.center, // How the text lines up: center
                  style: TextStyle(color: AppColors.textMuted, height: 1.4), // Size, weight and colour of the text
                ),

                const SizedBox(height: 24), // Empty space, 24 high

                if (auth.error != null) InlineMessage(text: auth.error!), // A red message when something went wrong
                if (auth.info != null) InlineMessage(text: auth.info!, isError: false), // A green information message

                AppButton( // The app's standard button
                  label: "I've verified my email", // The label
                  onPressed: auth.busy ? null : () => context.read<AuthProvider>().checkVerified(), // Checks the account again
                  loading: auth.busy, // Shows a spinner while working
                ),

                const SizedBox(height: 10), // Empty space, 10 high

                AppButton( // The app's standard button
                  label: 'Resend link', // The label
                  outlined: true, // Only a border
                  onPressed: auth.busy ? null : () => context.read<AuthProvider>().resendVerification(), // Sends the link again
                ),

                const SizedBox(height: 6), // Empty space, 6 high

                TextButton( // A button that looks like plain text
                  onPressed: auth.busy ? null : () => context.read<AuthProvider>().signOut(), // Logs out; AuthGate shows the login screen
                  child: Text( // Shows a piece of text
                    'Use a different account', // The text to show
                    style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600), // How it looks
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