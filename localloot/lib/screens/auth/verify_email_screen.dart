import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/auth_provider.dart';

/// Shown after signup, and after login if the email is still unverified.
/// The user taps the link in their email, comes back, and presses the button.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearMessages();
    });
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
                  'We sent a verification link to\n$email\n\nTap the link, then come back here and press the button below.',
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
                  onPressed: () => context.read<AuthProvider>().resendVerification(),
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
