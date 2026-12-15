
enum Verdict {
  mustBuy,
  canBuy,
  notRecommended,
  insufficientInformation
}

extension VerdictX on Verdict {
  String get label {
    switch (this) {
      case Verdict.mustBuy:
        return 'Must Buy';
      case Verdict.canBuy:
        return 'Can Buy';
      case Verdict.notRecommended:
        return 'Not Recommended';
      case Verdict.insufficientInformation:
        return 'Insufficient Information';
    }
  }
}

/// Complete report assembled from AI observations and local rule-based checks.
class DealReport {
  final String listingId;
  final Verdict verdict;

  // Price analysis
  final int? priceRangeMin;
  final int? priceRangeMax;
  final int? comparableCount;
  final String? dataFreshness;
  final String? priceMessage;

  // Image analysis
  final int imagesAnalyzed;
  final String imageStatus;

  // AI and rule-based findings
  final List<String> positives;
  final List<String> concerns;
  final List<String> conditionNotes;
  final List<String> possibleMismatches;
  final List<String> unverifiedClaims;

  // Buyer guidance
  final List<String> checklist;
  final List<String> questions;
  final List<String> negotiationTips;
  final List<String> safetyTips;

  const DealReport({
    required this.listingId,
    required this.verdict,
    this.priceRangeMin,
    this.priceRangeMax,
    this.comparableCount,
    this.dataFreshness,
    this.priceMessage,
    this.imagesAnalyzed = 0,
    this.imageStatus = 'unavailable',
    this.positives = const [],
    this.concerns = const [],
    this.conditionNotes = const [],
    this.possibleMismatches = const [],
    this.unverifiedClaims = const [],
    this.checklist = const [],
    this.questions = const [],
    this.negotiationTips = const [],
    this.safetyTips = const [],
  });

  /// Converts the report into a Firestore-compatible map.
  Map<String, dynamic> toMap() => {
        'verdict': verdict.name,
        'priceRangeMin': priceRangeMin,
        'priceRangeMax': priceRangeMax,
        'comparableCount': comparableCount,
        'dataFreshness': dataFreshness,
        'priceMessage': priceMessage,
        'imagesAnalyzed': imagesAnalyzed,
        'imageStatus': imageStatus,
        'positives': positives,
        'concerns': concerns,
        'conditionNotes': conditionNotes,
        'possibleMismatches': possibleMismatches,
        'unverifiedClaims': unverifiedClaims,
        'checklist': checklist,
        'questions': questions,
        'negotiationTips': negotiationTips,
        'safetyTips': safetyTips,
      };

  /// Creates a report from stored Firestore data.
  factory DealReport.fromMap(
    Map<String, dynamic> m,
    String listingId,
  ) {
    return DealReport(
      listingId: listingId,
      verdict: Verdict.values.byName(
        (m['verdict'] ?? 'insufficientInformation') as String,
      ),
      priceRangeMin: m['priceRangeMin'] as int?,
      priceRangeMax: m['priceRangeMax'] as int?,
      comparableCount: m['comparableCount'] as int?,
      dataFreshness: m['dataFreshness'] as String?,
      priceMessage: m['priceMessage'] as String?,
      imagesAnalyzed: (m['imagesAnalyzed'] ?? 0) as int,
      imageStatus: (m['imageStatus'] ?? 'unavailable') as String,
      positives: List<String>.from(m['positives'] ?? const []),
      concerns: List<String>.from(m['concerns'] ?? const []),
      conditionNotes: List<String>.from(m['conditionNotes'] ?? const []),
      possibleMismatches: List<String>.from(
        m['possibleMismatches'] ?? const [],
      ),
      unverifiedClaims: List<String>.from(
        m['unverifiedClaims'] ?? const [],
      ),
      checklist: List<String>.from(m['checklist'] ?? const []),
      questions: List<String>.from(m['questions'] ?? const []),
      negotiationTips: List<String>.from(
        m['negotiationTips'] ?? const [],
      ),
      safetyTips: List<String>.from(m['safetyTips'] ?? const []),
    );
  }
}
