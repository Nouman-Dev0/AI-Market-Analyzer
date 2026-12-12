import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/listing.dart';

/// SLOT FOR THE AI DUO. The product page opens this screen from the
/// "AI Deal Report" button, passing the listing.
///
/// Replace the body with the real report: call ReportService.getReport
/// (listing.id), then show the verdict, price range, condition notes,
/// unverified claims and the before-you-buy checklist, plus loading, error and
/// "Insufficient Information" states. Keep the class name and constructor so
/// the product page does not have to change.
class ReportScreen extends StatelessWidget {
  final Listing listing;
  const ReportScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Deal Report')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'The AI Deal Report for ${listing.title} is built by the AI duo.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
      ),
    );
  }
}
