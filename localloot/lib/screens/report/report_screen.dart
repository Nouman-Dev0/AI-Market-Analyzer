
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/constants.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/ai_analysis.dart';
import '../../models/deal_report.dart';
import '../../models/listing.dart';
import '../../providers/analysis_provider.dart';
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
    return context.read<AnalysisProvider>().report(widget.listing);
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

  String _photoNote() {
    final count = report.imagesAnalyzed;
    if (count == 0) {
      return 'No photos were checked. The AI only read the seller\'s description.';
    }
    final checked = 'The AI checked $count ${count == 1 ? 'photo' : 'photos'}.';
    return report.imageStatus == ImageStatus.partial.name
        ? '$checked Some photos could not be checked.'
        : checked;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Summary(listing: listing),

        const SizedBox(height: 16),

        _VerdictCard(
          report: report,
          color: _verdictColor(report.verdict),
        ),

        const SizedBox(height: 14),

        _PriceCard(
          askingPrice: listing.askingPrice,
          minPrice: report.priceRangeMin,
          maxPrice: report.priceRangeMax,
          comparableCount: report.comparableCount,
          dataFreshness: report.dataFreshness,
          message: report.priceMessage,
        ),

        const SizedBox(height: 12),

        InlineMessage(text: _photoNote(), isError: false),

        if (report.imagesAnalyzed > 0)
          _Section(
            icon: Icons.visibility_outlined,
            title: 'What the photos appear to show',
            items: report.conditionNotes,
            emptyText: 'The AI had nothing to point out. '
                'That does not mean the phone has no defects.',
          ),

        _Section(
          icon: Icons.compare_arrows_rounded,
          title: 'Possible mismatches',
          items: report.possibleMismatches,
          emptyText: 'The AI did not notice any. It can miss things.',
        ),

        _Section(
          icon: Icons.help_outline_rounded,
          title: 'Claims that could not be verified',
          items: report.unverifiedClaims,
          emptyText: 'No unverified claims were returned. '
              'Still confirm the details with the seller.',
        ),

        for (final (icon, title, items) in [
          (Icons.checklist_rounded, 'Check in person', report.checklist),
          (Icons.chat_bubble_outline_rounded, 'Ask the seller', report.questions),
          (Icons.handshake_outlined, 'Negotiation tips', report.negotiationTips),
          (Icons.shield_outlined, 'Stay safe', report.safetyTips),
        ])
          if (items.isNotEmpty) _Section(icon: icon, title: title, items: items),

        const SizedBox(height: 8),

        const Text(
          'This is an estimated, preliminary buying assessment. '
          'Market prices are based on available asking-price data, '
          'not confirmed sales. AI observations can be wrong. '
          'Always inspect the phone and verify its details in person.',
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
  final DealReport report;
  final Color color;

  const _VerdictCard({
    required this.report,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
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
            report.verdict.label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Decided by fixed rules, for these reasons:',
            style: TextStyle(height: 1.4),
          ),
          for (final text in report.positives)
            _Reason(icon: Icons.check_circle_outline, color: Colors.green, text: text),
          for (final text in report.concerns)
            _Reason(icon: Icons.error_outline, color: Colors.orange, text: text),
        ],
      ),
    );
  }
}

class _Reason extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _Reason({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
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
  final String? message;

  const _PriceCard({
    required this.askingPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.comparableCount,
    required this.dataFreshness,
    required this.message,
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
            value: formatRs(askingPrice),
          ),

          const Divider(height: 24),

          if (hasRange) ...[
            _PriceRow(
              label: 'Estimated minimum',
              value: formatRs(minPrice!),
            ),
            const SizedBox(height: 10),
            _PriceRow(
              label: 'Estimated maximum',
              value: formatRs(maxPrice!),
            ),
          ] else
            const Text(
              'No reliable market price range is currently available '
              'for this phone.',
              style: TextStyle(height: 1.4),
            ),

          if (message != null) ...[
            const SizedBox(height: 12),
            Text(message!, style: const TextStyle(height: 1.4)),
          ],

          if (hasRange && comparableCount != null) ...[
            const SizedBox(height: 12),
            Text(
              'Source advertisements: $comparableCount',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ],

          if (hasRange && dataFreshness != null) ...[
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
              'Asking prices for the same model, storage and PTA status. '
              'The condition of each phone may differ.',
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
  final String? emptyText;

  const _Section({
    required this.icon,
    required this.title,
    required this.items,
    this.emptyText,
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
          if (items.isEmpty && emptyText != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                emptyText!,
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
