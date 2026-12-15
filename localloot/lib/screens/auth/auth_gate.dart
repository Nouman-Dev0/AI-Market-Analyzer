import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../main_shell.dart';
import '../splash_screen.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

/// Decides what to show: the splash screen while starting, then login,
/// "verify your email" (only right after signup), or the app itself.
/// The app remembers the user, so login only appears after logout.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  /// The saved session loads almost at once, so the splash screen would only flash.
  bool _splashSeen = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Android keeps its launch screen until our image is ready, so there is no blank gap.
    WidgetsBinding.instance.deferFirstFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSplash());
  }

  Future<void> _showSplash() async {
    try {
      await Future.wait([
        precacheImage(SplashScreen.image, context),
        precacheImage(LogoMark.image, context), // for the login screen
      ]);
    } finally {
      WidgetsBinding.instance.allowFirstFrame();
    }
    if (!mounted) return;
    // Count from when the image is on screen, not from when the app started.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(const Duration(seconds: 2), () => setState(() => _splashSeen = true));
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.initialized || !_splashSeen) return const SplashScreen();

    final user = auth.user;
    if (user == null) return const LoginScreen();
    if (auth.awaitingVerification) return const VerifyEmailScreen();
    return const MainShell();
  }
}
