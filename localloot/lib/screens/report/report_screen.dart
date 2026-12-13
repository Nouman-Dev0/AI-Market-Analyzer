import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/ai_analysis.dart';
import '../../models/listing.dart';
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

  // async, so that an error thrown straight away also ends up in the future.
  Future<AiAnalysis> _load() async => ServiceRegistry.analysis.analyzeListing(widget.listing.id);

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

  String get _photoNote {
    final count = analysis.imagesAnalyzed;
    final photos = count == 1 ? '1 photo' : '$count photos';
    return switch (analysis.imageStatus) {
      ImageStatus.analyzed => 'Based on the listing text and $photos.',
      ImageStatus.partial =>
        'Based on the listing text and $photos. Some photos could not be checked.',
      ImageStatus.unavailable => 'Based on the listing text only. No photos were checked.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(listing.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        InlineMessage(text: _photoNote, isError: false),
        _Section(
          icon: Icons.warning_amber_rounded,
          title: 'Possible mismatches',
          items: analysis.possibleMismatches,
          background: AppColors.orangeSoft,
        ),
        _Section(
          icon: Icons.photo_camera_outlined,
          title: 'Seen in the photos',
          items: analysis.visibleObservations,
        ),
        _Section(
          icon: Icons.help_outline_rounded,
          title: 'Claims to confirm with the seller',
          items: analysis.unverifiedClaims,
        ),
        _Section(
          icon: Icons.checklist_rounded,
          title: 'Check before you buy',
          items: analysis.suggestedChecks,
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

/// One titled list. Takes no space when there is nothing to show.
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> items;
  final Color background;

  const _Section({
    required this.icon,
    required this.title,
    required this.items,
    this.background = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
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
