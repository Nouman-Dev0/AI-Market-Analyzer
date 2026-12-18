
import '../models/deal_report.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';
import 'analyzer_service.dart';
import 'gemini_service.dart';
import 'price_service.dart';
import 'report_service.dart';

/// Combines AI observations with market price comparison
/// and deterministic buying-decision rules.
class CombinedReportService implements ReportService {
  CombinedReportService({
    required this._analysis,
    required this._prices,
  });

  final AiAnalysisService _analysis;
  final PriceService _prices;

  @override
  Future<DealReport> getReport(Listing listing) async {
    // Run AI analysis and price estimation together.
    final priceFuture = _estimate(listing);
    final ai = await _analysis.analyzeListing(listing.id);
    final price = await priceFuture;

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

    return DealReport(
      listingId: listing.id,
      verdict: decision.verdict,
      priceRangeMin: price.hasEnoughData ? price.minPrice : null,
      priceRangeMax: price.hasEnoughData ? price.maxPrice : null,
      comparableCount: price.comparableCount,
      dataFreshness: price.dataFreshness,
      priceMessage: price.message,
      imagesAnalyzed: ai.imagesAnalyzed,
      imageStatus: ai.imageStatus.name,
      positives: decision.positives,
      concerns: decision.concerns,
      conditionNotes: ai.visibleObservations,
      possibleMismatches: ai.possibleMismatches,
      unverifiedClaims: ai.unverifiedClaims,
      checklist: buyerChecklist.tests,
      questions: buyerChecklist.questions,
      negotiationTips: buyerChecklist.negotiation,
      safetyTips: BuyerChecklist.safety,
    );
  }

  /// A report without prices is still useful, so a failure is not an error.
  Future<PriceEstimate> _estimate(Listing listing) async {
    try {
      return await _prices.estimate(listing);
    } catch (_) {
      return PriceEstimate.insufficientData(message: 'The price data could not be read.');
    }
  }
}
