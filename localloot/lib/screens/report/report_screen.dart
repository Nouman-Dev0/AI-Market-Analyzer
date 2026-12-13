import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/ai_analysis.dart';
import '../../models/listing.dart';
import '../../providers/analysis_provider.dart';
import '../../services/gemini_service.dart';
import '../../services/service_registry.dart';

/// Opened by the "AI Deal Report" button on the product page. Shows what the AI
/// noticed about the listing.
///
/// The verdict and price range are not shown yet: they need the price estimator
/// and rule engine (ReportService.getReport). Add them above the observations.
class ReportScreen extends StatefulWidget {
  final Listing listing;
  const ReportScreen({super.key, required this.listing});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<AiAnalysis> _analysis = _load();

  Future<AiAnalysis> _load() => context.read<AnalysisProvider>().analyze(widget.listing.id);

  void _retry() {
    setState(() {
      _analysis = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Deal Report')),
      body: FutureBuilder<AiAnalysis>(
        future: _analysis,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return const _Loading();
          final error = snapshot.error;
          if (error != null) {
            return ErrorState(
              message: errorMessage(error),
              onRetry: _canRetry(error) ? _retry : null,
            );
          }
          return _Report(listing: widget.listing, analysis: snapshot.requireData);
        },
      ),
    );
  }

  /// Trying again cannot help when the phone is gone or today's limit is used up.
  bool _canRetry(Object error) =>
      error is! AiAnalysisException ||
      (error.error != AiAnalysisError.listingUnavailable &&
          error.error != AiAnalysisError.limitReached);
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Text(
          'Checking this listing. It can take up to a minute.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
        SizedBox(height: 16),
        ShimmerBox(height: 130, radius: 14),
        SizedBox(height: 14),
        ShimmerBox(height: 130, radius: 14),
        SizedBox(height: 14),
        ShimmerBox(height: 130, radius: 14),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  final Listing listing;
  final AiAnalysis analysis;
  const _Report({required this.listing, required this.analysis});

  Widget _evidenceNote() {
    final count = analysis.imagesAnalyzed;
    final photos = count == 1 ? '1 photo' : '$count photos';
    return switch (analysis.imageStatus) {
      ImageStatus.analyzed =>
        InlineMessage(text: 'Based on the listing text and $photos.', isError: false),
      ImageStatus.partial => InlineMessage(
          text: 'Based on the listing text and $photos. Some photos could not be checked.',
          isError: false,
        ),
      ImageStatus.unavailable => const _Section(
          icon: Icons.image_not_supported_outlined,
          title: 'Not enough evidence',
          items: [],
          emptyText: "No photos were checked, so the phone's appearance could not be assessed. "
              'Everything below is based only on what the seller wrote.',
          background: AppColors.orangeSoft,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Summary(listing: listing),
        const SizedBox(height: 12),
        _evidenceNote(),
        _Section(
          icon: Icons.warning_amber_rounded,
          title: 'Possible mismatches',
          items: analysis.possibleMismatches,
          emptyText: 'The AI did not notice any. There may still be some.',
          background: analysis.possibleMismatches.isEmpty ? Colors.white : AppColors.orangeSoft,
        ),
        if (analysis.imageStatus != ImageStatus.unavailable)
          _Section(
            icon: Icons.photo_camera_outlined,
            title: 'What the photos appear to show',
            items: analysis.visibleObservations,
            emptyText: 'Nothing could be made out clearly.',
          ),
        _Section(
          icon: Icons.help_outline_rounded,
          title: 'Claims that could not be verified',
          items: analysis.unverifiedClaims,
          emptyText: 'The AI did not list any. Still confirm the details with the seller.',
        ),
        _Section(
          icon: Icons.checklist_rounded,
          title: 'Check in person',
          items: analysis.suggestedChecks,
          emptyText: 'The AI had no specific suggestions. Still inspect and test the phone.',
        ),
        const Text(
          'These are AI observations and can be wrong. They do not include a price or a verdict. '
          'Always inspect the phone in person.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

/// The phone as the seller describes it. No price, so that the asking price is
/// never mistaken for an AI estimate.
class _Summary extends StatelessWidget {
  final Listing listing;
  const _Summary({required this.listing});

  @override
  Widget build(BuildContext context) {
    final battery = listing.batteryHealth;
    final details = [
      listing.condition,
      listing.ptaStatus,
      listing.ageRange,
      if (battery != null) 'Battery $battery%',
    ].where((text) => text.isNotEmpty).join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(listing.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Seller says: $details', style: const TextStyle(color: AppColors.muted)),
        ],
      ],
    );
  }
}

/// One titled list, or [emptyText] when there is nothing to list.
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> items;
  final String emptyText;
  final Color background;

  const _Section({
    required this.icon,
    required this.title,
    required this.items,
    required this.emptyText,
    this.background = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.forest),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(emptyText, style: const TextStyle(height: 1.4)),
            ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(item, style: const TextStyle(height: 1.4))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
