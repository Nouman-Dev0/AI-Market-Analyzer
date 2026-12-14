import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/constants.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../core/app_theme.dart';
import '../../models/ai_analysis.dart';
import '../../models/deal_report.dart';
import '../../models/listing.dart';
import '../../models/price_estimate.dart';
import '../../providers/analysis_provider.dart';
import '../../services/analyzer_service.dart';
import '../../services/gemini_service.dart';
import '../../services/service_registry.dart';

/// Opened by the "AI Deal Report" button on the product page. Shows what the AI
/// noticed about the listing, a price range calculated from comparable phones, and
/// the verdict that decideVerdict() draws from both.
class ReportScreen extends StatefulWidget {
  final Listing listing;
  const ReportScreen({super.key, required this.listing});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<AiAnalysis> _analysis = _load();
  late final Future<PriceEstimate> _price =
      context.read<AnalysisProvider>().estimatePrice(widget.listing);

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
          return _Report(listing: widget.listing, analysis: snapshot.requireData, price: _price);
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
  final Future<PriceEstimate> price;
  const _Report({required this.listing, required this.analysis, required this.price});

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
        FutureBuilder<PriceEstimate>(
          future: price,
          builder: (_, snapshot) => snapshot.hasData
              ? Column(
                  children: [
                    _VerdictCard(
                      result: decideVerdict(
                        listing: listing,
                        analysis: analysis,
                        price: snapshot.requireData,
                      ),
                    ),
                    _PriceSection(askingPrice: listing.askingPrice, estimate: snapshot.requireData),
                  ],
                )
              : const SizedBox.shrink(),
        ),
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
        FutureBuilder<PriceEstimate>(
          future: price,
          builder: (_, snapshot) => snapshot.connectionState == ConnectionState.done
              ? _Checklist(
                  checklist: buildChecklist(
                    listing: listing,
                    analysis: analysis,
                    // The advice still helps when there is no price to compare with.
                    price: snapshot.data ?? PriceEstimate.insufficientData(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const Text(
          'The observations are from AI and can be wrong. The price range is calculated from '
          'comparable phones and the verdict follows fixed rules, so neither comes from the AI. '
          'Always inspect the phone in person.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

/// Everything to do before buying.
class _Checklist extends StatelessWidget {
  final BuyerChecklist checklist;
  const _Checklist({required this.checklist});

  @override
  Widget build(BuildContext context) {
    Widget section(IconData icon, String title, List<String> items) =>
        _Section(icon: icon, title: title, items: items, emptyText: '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        Text('Before you buy', style: AppTheme.heading(size: 22)),
        const SizedBox(height: 10),
        section(Icons.checklist_rounded, 'Check in person', checklist.tests),
        section(Icons.question_answer_outlined, 'Ask the seller', checklist.questions),
        section(Icons.handshake_outlined, 'Negotiation tips', checklist.negotiation),
        section(Icons.shield_outlined, 'Stay safe', BuyerChecklist.safety),
      ],
    );
  }
}

/// The phone as the seller describes it. The asking price is in [_PriceSection],
/// next to the range it is compared with.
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

/// The verdict with its reasons. Never colour alone: always an icon and the label.
class _VerdictCard extends StatelessWidget {
  final DealVerdict result;
  const _VerdictCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final (color, icon, meaning) = switch (result.verdict) {
      Verdict.mustBuy => (
          AppColors.verdictGreen,
          Icons.verified_outlined,
          'Price and evidence look strong. Still inspect it before paying.',
        ),
      Verdict.canBuy => (
          AppColors.verdictAmber,
          Icons.thumbs_up_down_outlined,
          'It may be a reasonable deal. Compare, inspect and negotiate first.',
        ),
      Verdict.notRecommended => (
          AppColors.verdictRed,
          Icons.block_outlined,
          'The price or the known problems make this a poor choice.',
        ),
      Verdict.insufficientInformation => (
          AppColors.verdictGrey,
          Icons.help_outline_rounded,
          'There is not enough evidence for a fair verdict.',
        ),
    };

    Widget reason(IconData icon, Color color, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
            ],
          ),
        );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(result.verdict.label, style: AppTheme.heading(size: 22, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(meaning, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
          for (final text in result.positives)
            reason(Icons.check_circle_outline, AppColors.verdictGreen, text),
          for (final text in result.concerns)
            reason(Icons.warning_amber_rounded, AppColors.verdictAmber, text),
        ],
      ),
    );
  }
}

/// The asking price next to what comparable phones cost.
class _PriceSection extends StatelessWidget {
  final int askingPrice;
  final PriceEstimate estimate;
  const _PriceSection({required this.askingPrice, required this.estimate});

  @override
  Widget build(BuildContext context) {
    final min = estimate.minPrice;
    final max = estimate.maxPrice;
    final message = estimate.message;
    final hasRange = estimate.hasEnoughData && min != null && max != null;

    return _Section(
      icon: Icons.payments_outlined,
      title: 'Price check',
      emptyText: '',
      items: [
        'Asking price: ${formatRs(askingPrice)}',
        if (hasRange) ...[
          'Estimated fair range: ${formatRs(min)} to ${formatRs(max)}',
          if (askingPrice > max)
            'The asking price is above this range. Compare other phones or negotiate.'
          else if (askingPrice < min)
            'The asking price is below this range. Ask the seller why and inspect carefully.'
          else
            'The asking price is within this range.',
          'Based on ${estimate.comparableCount} comparable phones. ${estimate.dataFreshness}.',
        ],
        ?message,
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
