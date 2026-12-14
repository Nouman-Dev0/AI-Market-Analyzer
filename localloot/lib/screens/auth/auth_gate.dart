import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../main_shell.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

/// Decides what to show: login, "verify your email" (only right after signup),
/// or the app itself.
/// The app remembers the user, so login only appears after logout.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.initialized) {
      return Scaffold(
        backgroundColor: AppColors.forest,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LogoMark(size: 90, onDark: true),
              const SizedBox(height: 16),
              Text(kAppName, style: AppTheme.heading(size: 32, color: AppColors.cream)),
            ],
          ),
        ),
      );
    }

    final user = auth.user;
    if (user == null) return const LoginScreen();
    if (auth.awaitingVerification) return const VerifyEmailScreen();
    return const MainShell();
  }
}
