import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/auth_provider.dart';

/// Shown until the email is verified. The user taps the link in their email and
/// comes back; the app then checks by itself, and the button checks again.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: () => context.read<AuthProvider>().checkVerifiedQuietly(),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final email = auth.user?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 72, color: AppColors.emerald),
                const SizedBox(height: 16),
                Text('Check your email', style: AppTheme.heading(size: 26)),
                const SizedBox(height: 10),
                Text(
                  'Open the verification link we sent to\n$email\n\nThen come back here. No email? Check your spam folder, or tap Resend link.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 24),
                if (auth.info != null) InlineMessage(text: auth.info!, isError: false),
                if (auth.error != null) InlineMessage(text: auth.error!),
                AppButton(
                  label: 'I have verified my email',
                  onPressed: () => context.read<AuthProvider>().checkVerified(),
                  loading: auth.busy,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Resend link',
                  outlined: true,
                  onPressed: auth.busy ? null : () => context.read<AuthProvider>().resendVerification(),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.read<AuthProvider>().signOut(),
                  child: const Text(
                    'Use a different account',
                    style: TextStyle(color: AppColors.forest, fontWeight: FontWeight.w600),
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
