
import '../models/deal_report.dart';
import '../models/price_estimate.dart';

import 'gemini_service.dart';
import 'listing_service.dart';
import 'price_service.dart';
import 'report_service.dart';

/// Combines Gemini observations with market price estimation.
class CombinedReportService implements ReportService {
  CombinedReportService({
    required this._listings,
    required this._analysis,
    required this._prices,
  });

  final ListingService _listings;
  final AiAnalysisService _analysis;
  final PriceService _prices;

  @override
  Future<DealReport> getReport(String listingId) async {
    // Step 1: Retrieve the actual listing.
    final listing = await _listings.getListing(listingId);

    // Step 2: Start AI analysis and price estimation.
    final aiFuture = _analysis.analyzeListing(listingId);
    final priceFuture = _prices.estimateForListing(listing);

    // Step 3: Wait for both results.
    final ai = await aiFuture;
    final price = await priceFuture;

    // Step 4: Calculate the preliminary buying verdict.
    final verdict = _calculateVerdict(
      listing.askingPrice,
      price,
    );

    // Step 5: Combine AI observations.
    final conditionNotes = <String>[
      ...ai.visibleObservations,
      ...ai.possibleMismatches,
    ];

    if (listing.knownDefects.trim().isNotEmpty &&
        listing.knownDefects.toLowerCase().trim() != 'none') {
      conditionNotes.add(
        'Seller-disclosed defects: ${listing.knownDefects}',
      );
    }

    // Step 6: Return the complete report.
    return DealReport(
      listingId: listingId,
      verdict: verdict,
      priceRangeMin: price.minPrice,
      priceRangeMax: price.maxPrice,
      comparableCount: price.comparableCount,
      dataFreshness: price.dataFreshness,
      positives: const [],
      conditionNotes: conditionNotes,
      unverifiedClaims: ai.unverifiedClaims,
      checklist: ai.suggestedChecks,
    );
  }

  /// Applies the agreed price-based preliminary verdict rules.
  Verdict _calculateVerdict(
    int askingPrice,
    PriceEstimate estimate,
  ) {
    if (!estimate.hasEnoughData || !estimate.isAvailable) {
      return Verdict.insufficientInformation;
    }

    if (askingPrice < estimate.minPrice!) {
      return Verdict.mustBuy;
    }

    if (askingPrice <= estimate.maxPrice!) {
      return Verdict.canBuy;
    }

    return Verdict.notRecommended;
  }
}
