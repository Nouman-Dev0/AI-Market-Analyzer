import 'dart:async'; // Imports Timer

import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/app_theme.dart'; // Imports the app theme (LogoMark)
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider
import '../main_shell.dart'; // Imports the main app screen
import '../profile/edit_profile_screen.dart'; // Imports the edit profile screen
import '../splash_screen.dart'; // Imports the splash screen
import 'login_screen.dart'; // Imports the login screen
import 'verify_email_screen.dart'; // Imports the verify email screen

/// Decides which screen to show: splash, login, "check your email",
/// "finish your profile", an error with Try again, or the app itself.
class AuthGate extends StatefulWidget { // The auth gate widget; it can change while open
  const AuthGate({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<AuthGate> createState() => _AuthGateState(); // Creates the state object for this widget
}

class _AuthGateState extends State<AuthGate> { // The changing state of the auth gate
  static const _splashTime = Duration(seconds: 2); // How long the splash screen stays once the logo is ready

  Timer? _timer; // The splash timer
  bool _started = false; // Whether the logo loading has started
  bool _splashDone = false; // Whether the splash time is over

  @override // Replaces the version from the parent class
  void didChangeDependencies() { // Runs when the screen gets its context
    super.didChangeDependencies(); // Runs Flutter's own setup first
    if (_started) return; // Only once
    _started = true; // Remembers that loading has started

    // The two seconds count from the moment the logo can be seen,
    // so slow loading does not use up the splash time.
    Future.wait<void>([ // Loads both pictures
      precacheImage(SplashScreen.image, context), // The splash picture
      precacheImage(LogoMark.image, context), // The logo shown on the login screen
    ]).catchError((Object _) => <void>[]).whenComplete(() { // Even if a picture fails, the app must go on
      if (!mounted) return; // Stops if the screen was closed meanwhile
      _timer = Timer(_splashTime, () { // Starts the splash time
        if (mounted) setState(() => _splashDone = true); // Ends the splash screen
      });
    });
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _timer?.cancel(); // Stops the timer
    super.dispose(); // Runs Flutter's own cleanup
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes

    if (!_splashDone || !auth.initialized) { // Still starting
      return const SplashScreen(); // Shows the logo
    }

    if (auth.startError != null) { // The saved login could not be restored
      return Scaffold( // The basic page layout
        body: SafeArea( // Keeps content away from the notch and system bars
          child: ErrorState( // Message with a Try again button
            message: auth.startError!, // The reason
            onRetry: () => context.read<AuthProvider>().init(), // Tries to restore the login again
          ),
        ),
      );
    }

    final user = auth.user; // The signed-in user (may be empty)

    if (user == null) return const LoginScreen(); // Nobody is signed in
    if (!user.emailVerified) return const VerifyEmailScreen(); // The email must be verified first
    if (user.phone.trim().isEmpty) return const EditProfileScreen(finishing: true); // An interrupted signup
    return const MainShell(); // Everything is fine: opens the app
  }
}