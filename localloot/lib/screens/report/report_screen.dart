
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/constants.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/deal_report.dart';
import '../../models/listing.dart';
import '../../services/gemini_service.dart';
import '../../services/service_registry.dart';

/// Displays the combined AI and market-price Deal Report.
class ReportScreen extends StatefulWidget {
  final Listing listing;

  const ReportScreen({
    super.key,
    required this.listing,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<DealReport> _report = _load();

  Future<DealReport> _load() {
    return ServiceRegistry.reports.getReport(
      widget.listing.id,
    );
  }

  void _retry() {
    setState(() {
      _report = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Deal Report'),
      ),
      body: FutureBuilder<DealReport>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _Loading();
          }

          final error = snapshot.error;

          if (error != null) {
            return ErrorState(
              message: errorMessage(error),
              onRetry: _canRetry(error) ? _retry : null,
            );
          }

          return _Report(
            listing: widget.listing,
            report: snapshot.requireData,
          );
        },
      ),
    );
  }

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
          'Preparing your Deal Report. This may take up to a minute.',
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
  final DealReport report;

  const _Report({
    required this.listing,
    required this.report,
  });

  String _formatPrice(int price) => 'PKR ${price.toString()}';

  Color _verdictColor(Verdict verdict) {
    switch (verdict) {
      case Verdict.mustBuy:
      case Verdict.canBuy:
        return Colors.green;
      case Verdict.notRecommended:
        return Colors.red;
      case Verdict.insufficientInformation:
        return Colors.orange;
    }
  }

  Widget _evidenceNote() {
    if (report.conditionNotes.isEmpty) {
      return const InlineMessage(
        text: 'No additional condition observations were returned. '
            'This does not guarantee that the phone is defect-free.',
        isError: false,
      );
    }

    return const InlineMessage(
      text: 'Review the condition observations below before making '
          'a buying decision.',
      isError: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Summary(listing: listing),

        const SizedBox(height: 16),

        _VerdictCard(
          verdict: report.verdict,
          color: _verdictColor(report.verdict),
        ),

        const SizedBox(height: 14),

        _PriceCard(
          askingPrice: listing.askingPrice,
          minPrice: report.priceRangeMin,
          maxPrice: report.priceRangeMax,
          comparableCount: report.comparableCount,
          dataFreshness: report.dataFreshness,
          formatPrice: _formatPrice,
        ),

        const SizedBox(height: 12),

        _evidenceNote(),

        _Section(
          icon: Icons.visibility_outlined,
          title: 'AI condition observations',
          items: report.conditionNotes,
          emptyText: 'No additional observations were provided.',
        ),

        _Section(
          icon: Icons.help_outline_rounded,
          title: 'Claims that could not be verified',
          items: report.unverifiedClaims,
          emptyText: 'No unverified claims were returned. '
              'Still confirm the details with the seller.',
        ),

        _Section(
          icon: Icons.checklist_rounded,
          title: 'Check in person',
          items: report.checklist,
          emptyText: 'No specific checks were suggested. '
              'Always inspect and test the phone.',
        ),

        const SizedBox(height: 8),

        const Text(
          'This is an estimated, preliminary buying assessment. '
          'Market prices are based on available asking-price data, '
          'not confirmed sales. AI observations can be wrong. '
          'Always inspect the phone and verify its details in person',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  final Listing listing;

  const _Summary({
    required this.listing,
  });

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
        Text(
          listing.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Seller says: $details',
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

class _VerdictCard extends StatelessWidget {
  final Verdict verdict;
  final Color color;

  const _VerdictCard({
    required this.verdict,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    String description;

    switch (verdict) {
      case Verdict.mustBuy:
        description =
            'The asking price is below the available estimated market range. '
            'Inspect carefully before buying.';
        break;
      case Verdict.canBuy:
        description =
            'The asking price falls within the estimated market range. '
            'Compare the phone condition before deciding.';
        break;
      case Verdict.notRecommended:
        description =
            'The asking price is above the estimated market range. '
            'Consider negotiating or comparing other listings.';
        break;
      case Verdict.insufficientInformation:
        description =
            'There is not enough reliable market data to provide a '
            'price-based buying recommendation.';
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PRELIMINARY BUYING VERDICT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            verdict.label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  final int askingPrice;
  final int? minPrice;
  final int? maxPrice;
  final int? comparableCount;
  final String? dataFreshness;
  final String Function(int) formatPrice;

  const _PriceCard({
    required this.askingPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.comparableCount,
    required this.dataFreshness,
    required this.formatPrice,
  });

  @override
  Widget build(BuildContext context) {
    final hasRange = minPrice != null && maxPrice != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MARKET PRICE COMPARISON',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 14),

          _PriceRow(
            label: 'Seller asking price',
            value: formatPrice(askingPrice),
          ),

          const Divider(height: 24),

          if (hasRange) ...[
            _PriceRow(
              label: 'Estimated minimum',
              value: formatPrice(minPrice!),
            ),
            const SizedBox(height: 10),
            _PriceRow(
              label: 'Estimated maximum',
              value: formatPrice(maxPrice!),
            ),
          ] else
            const Text(
              'No reliable market price range is currently available '
              'for this phone.',
              style: TextStyle(height: 1.4),
            ),

          if (comparableCount != null) ...[
            const SizedBox(height: 12),
            Text(
              'Source advertisements: $comparableCount',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ],

          if (dataFreshness != null) ...[
            const SizedBox(height: 4),
            Text(
              'Dataset: $dataFreshness',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ],

          if (hasRange) ...[
            const SizedBox(height: 12),
            const Text(
              'This is a model-level asking-price estimate. '
              'Storage, PTA status and physical condition may differ.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PriceRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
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

  const _Section({
    required this.icon,
    required this.title,
    required this.items,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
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
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                emptyText,
                style: const TextStyle(height: 1.4),
              ),
            ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
