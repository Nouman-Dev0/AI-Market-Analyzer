enum Verdict { mustBuy, canBuy, notRecommended, insufficientInformation }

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

/// What the AI + rule engine returns for one listing.
/// The AI duo builds the report screen from this.
class DealReport {
  final String listingId;
  final Verdict verdict;
  final int? priceRangeMin; // null when comparable data is too weak
  final int? priceRangeMax;
  final int? comparableCount;
  final String? dataFreshness; // e.g. "Prices from the last 30 days"
  final List<String> positives;
  final List<String> conditionNotes;
  final List<String> unverifiedClaims;
  final List<String> checklist;

  const DealReport({
    required this.listingId,
    required this.verdict,
    this.priceRangeMin,
    this.priceRangeMax,
    this.comparableCount,
    this.dataFreshness,
    this.positives = const [],
    this.conditionNotes = const [],
    this.unverifiedClaims = const [],
    this.checklist = const [],
  });

  Map<String, dynamic> toMap() => {
        'verdict': verdict.name,
        'priceRangeMin': priceRangeMin,
        'priceRangeMax': priceRangeMax,
        'comparableCount': comparableCount,
        'dataFreshness': dataFreshness,
        'positives': positives,
        'conditionNotes': conditionNotes,
        'unverifiedClaims': unverifiedClaims,
        'checklist': checklist,
      };

  factory DealReport.fromMap(Map<String, dynamic> m, String listingId) => DealReport(
        listingId: listingId,
        verdict: Verdict.values.byName((m['verdict'] ?? 'insufficientInformation') as String),
        priceRangeMin: m['priceRangeMin'] as int?,
        priceRangeMax: m['priceRangeMax'] as int?,
        comparableCount: m['comparableCount'] as int?,
        dataFreshness: m['dataFreshness'] as String?,
        positives: List<String>.from(m['positives'] ?? const []),
        conditionNotes: List<String>.from(m['conditionNotes'] ?? const []),
        unverifiedClaims: List<String>.from(m['unverifiedClaims'] ?? const []),
        checklist: List<String>.from(m['checklist'] ?? const []),
      );
}
