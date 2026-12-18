
import '../models/deal_report.dart'; // Imports the deal report data model
import '../models/listing.dart'; // Imports the listing data model
import '../models/price_estimate.dart'; // Imports the price estimate data model
import 'analyzer_service.dart'; // Imports the analyzer service
import 'gemini_service.dart'; // Imports the gemini service
import 'price_service.dart'; // Imports the price service
import 'report_service.dart'; // Imports the report service

/// Combines AI observations with market price comparison
/// and deterministic buying-decision rules.
class CombinedReportService implements ReportService { // One version of the report service
  CombinedReportService({ // Takes the AI and price services it needs
    required this._analysis, // The analysis (required)
    required this._prices, // The prices (required)
  });

  final AiAnalysisService _analysis; // Holds the AI observations
  final PriceService _prices; // Holds the prices

  @override // Replaces the version from the parent class
  Future<DealReport> getReport(Listing listing) async { // Makes the full report for a phone
    // Run AI analysis and price estimation together.
    final priceFuture = _estimate(listing); // Starts the price estimate
    final ai = await _analysis.analyzeListing(listing.id); // Waits for the AI observations
    final price = await priceFuture; // Waits for the price estimate

    // Generate the buying decision using the existing rule engine.
    final decision = decideVerdict( // Decides the verdict from both
      listing: listing, // Passes on the listing
      analysis: ai, // Sets the AI observations
      price: price, // Passes on the price
    );

    // Build the buyer checklist.
    final buyerChecklist = buildChecklist( // Builds the advice for the buyer
      listing: listing, // Passes on the listing
      analysis: ai, // Sets the AI observations
      price: price, // Passes on the price
    );

    return DealReport( // Returns the report object
      listingId: listing.id, // Sets the listing's id
      verdict: decision.verdict, // Sets the verdict
      priceRangeMin: price.hasEnoughData ? price.minPrice : null, // The lowest price, when there is a range
      priceRangeMax: price.hasEnoughData ? price.maxPrice : null, // The highest price, when there is a range
      comparableCount: price.comparableCount, // Sets how many prices were compared
      dataFreshness: price.dataFreshness, // Sets how recent the prices are
      priceMessage: price.message, // The note about the prices
      imagesAnalyzed: ai.imagesAnalyzed, // Sets the number of photos checked
      imageStatus: ai.imageStatus.name, // Sets whether the photos could be checked
      positives: decision.positives, // Sets the good points
      concerns: decision.concerns, // Sets the points to worry about
      conditionNotes: ai.visibleObservations, // What the photos show
      possibleMismatches: ai.possibleMismatches, // Sets possible contradictions
      unverifiedClaims: ai.unverifiedClaims, // Sets claims that cannot be confirmed
      checklist: buyerChecklist.tests, // Things to check in person
      questions: buyerChecklist.questions, // Questions for the seller
      negotiationTips: buyerChecklist.negotiation, // Tips for a lower price
      safetyTips: BuyerChecklist.safety, // Safety advice
    );
  }

  /// A report without prices is still useful, so a failure is not an error.
  Future<PriceEstimate> _estimate(Listing listing) async { // Estimates the price without ever failing
    try { // Try this; errors are handled below
      return await _prices.estimate(listing); // Asks the price service
    } catch (_) { // If anything goes wrong
      return PriceEstimate.insufficientData(message: 'The price data could not be read.'); // Returns "unknown" when it fails
    }
  }
}
