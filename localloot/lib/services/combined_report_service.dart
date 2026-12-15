
import '../models/deal_report.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';
import 'analyzer_service.dart';
import 'gemini_service.dart';
import 'listing_service.dart';
import 'price_service.dart';
import 'report_service.dart';

/// Combines AI observations with market price comparison
/// and deterministic buying-decision rules.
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
    // Retrieve listing details.
    final Listing listing =
        await _listings.getListing(listingId);

    // Run AI analysis and price estimation together.
    final aiFuture = _analysis.analyzeListing(listingId);
    final priceFuture = _prices.estimate(listing);

    final ai = await aiFuture;
    final PriceEstimate price = await priceFuture;

    // Generate the buying decision using the existing rule engine.
    final decision = decideVerdict(
      listing: listing,
      analysis: ai,
      price: price,
    );

    // Build the buyer checklist.
    final buyerChecklist = buildChecklist(
      listing: listing,
      analysis: ai,
      price: price,
    );

    // Collect condition observations and concerns.
    final conditionNotes = <String>[
      ...ai.visibleObservations,
      ...ai.possibleMismatches,
      ...decision.concerns,
    ];

    if (listing.knownDefects.trim().isNotEmpty &&
        listing.knownDefects.toLowerCase().trim() != 'none') {
      conditionNotes.add(
        'Seller-disclosed defects: ${listing.knownDefects}',
      );
    }

    // Combine all buyer checks into one checklist.
    final checklist = <String>[
      ...buyerChecklist.tests,
      ...buyerChecklist.questions,
      ...buyerChecklist.negotiation,
      ...BuyerChecklist.safety,
    ];

    // Return the complete deal report.
    return DealReport(
      listingId: listingId,
      verdict: decision.verdict,
      priceRangeMin: price.minPrice,
      priceRangeMax: price.maxPrice,
      comparableCount: price.comparableCount,
      dataFreshness: price.dataFreshness,
      positives: decision.positives,
      conditionNotes: conditionNotes,
      unverifiedClaims: ai.unverifiedClaims,
      checklist: checklist,
    );
  }
}
