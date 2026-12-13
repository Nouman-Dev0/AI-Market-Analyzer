import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import 'app_button.dart';

/// Full-screen error with a Try again button. Never show raw error codes.
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 56, color: AppColors.muted),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.ink),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: 200,
                child: AppButton(label: 'Try again', onPressed: onRetry, outlined: true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Short message box inside a screen (form errors, info notes).
class InlineMessage extends StatelessWidget {
  final String text;
  final bool isError;

  const InlineMessage({super.key, required this.text, this.isError = true});

  @override
  Widget build(BuildContext context) {
    final Color color = isError ? AppColors.danger : AppColors.forest;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFDECEA) : AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isError ? Icons.error_outline : Icons.info_outline, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 13.5))),
        ],
      ),
    );
  }
}
