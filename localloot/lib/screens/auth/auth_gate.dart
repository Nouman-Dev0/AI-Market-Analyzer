import 'dart:async'; // Imports timers, futures and timeouts

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../main_shell.dart'; // Imports the main shell
import '../profile/edit_profile_screen.dart'; // Imports the edit profile screen
import '../splash_screen.dart'; // Imports the splash screen
import 'login_screen.dart'; // Imports the login screen
import 'verify_email_screen.dart'; // Imports the verify email screen

/// Decides what to show: the splash screen while starting, then login,
/// "verify your email", "finish your profile" (when signup was interrupted), or
/// the app itself. The app remembers the user, so login only appears after logout.
class AuthGate extends StatefulWidget { // The auth gate widget; it can change while open
  const AuthGate({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<AuthGate> createState() => _AuthGateState(); // Creates the state object for this widget
}

class _AuthGateState extends State<AuthGate> { // The changing state of the auth gate
  /// The saved session loads almost at once, so the splash screen would only flash.
  bool _splashSeen = false; // Remembers "splash seen"; starts as no
  Timer? _timer; // Holds the timer (may be empty)

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    // Android keeps its launch screen until our image is ready, so there is no blank gap.
    WidgetsBinding.instance.deferFirstFrame(); // Waits before drawing, so there is no blank screen
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSplash()); // Shows the splash screen once the first frame is ready
  }

  Future<void> _showSplash() async { // Keeps the splash screen for a moment
    try { // Try this; errors are handled below
      await Future.wait([ // Waits until both images are loaded
        precacheImage(SplashScreen.image, context), // Loads the splash image in advance
        precacheImage(LogoMark.image, context), // for the login screen
      ]);
    } finally { // Always runs, after success or failure
      WidgetsBinding.instance.allowFirstFrame(); // Lets Flutter start drawing
    }
    if (!mounted) return; // Stops if the screen was closed meanwhile
    // Count from when the image is on screen, not from when the app started.
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (!mounted) return; // Stops if the screen was closed meanwhile
      _timer = Timer(const Duration(seconds: 2), () => setState(() => _splashSeen = true)); // Ends the splash screen after two seconds
    });
    WidgetsBinding.instance.scheduleFrame(); // Makes sure a new frame is drawn
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _timer?.cancel(); // Stops the timer
    super.dispose(); // Runs Flutter's own cleanup
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes

    if (!auth.initialized || !_splashSeen) return const SplashScreen(); // Shows the splash screen while starting

    final startError = auth.startError; // Reads the start error, if any
    if (startError != null) return _StartError(message: startError); // Shows the error with a retry button

    final user = auth.user; // The signed-in user, or nobody
    if (user == null) return const LoginScreen(); // Nobody is signed in: show login
    if (auth.awaitingVerification) return const VerifyEmailScreen(); // Email not verified: ask for that first
    if (!user.hasProfile) return const EditProfileScreen(finishing: true); // Details missing: ask for them first
    return const MainShell(); // Everything is fine: open the app
  }
}

/// Logged in, but the account could not be loaded (usually no internet).
class _StartError extends StatelessWidget { // The start error widget; it holds no changing state
  final String message; // Holds the message (text)
  const _StartError({required this.message}); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Scaffold( // Returns the widget: the basic page layout
      body: SafeArea( // Keeps content away from the notch and system bars
        child: Column( // Places the items below one another
          children: [ // The items inside, in order
            Expanded( // Takes the space that is left
              child: ErrorState( // Shown when loading failed, with a retry button
                message: message, // The message to show
                onRetry: () => context.read<AuthProvider>().init(), // What happens when the user tries again
              ),
            ),
            TextButton( // A button that looks like plain text
              onPressed: () => context.read<AuthProvider>().signOut(), // What happens when the button is pressed
              child: const Text('Log out', style: TextStyle(color: AppColors.primary)), // Shows the text "Log out"
            ),
            const SizedBox(height: 16), // Empty space, 16 high
          ],
        ),
      ),
    );
  }
}
