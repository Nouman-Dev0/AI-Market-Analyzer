
enum Verdict { // The possible values of verdict
  mustBuy, // A very good deal
  canBuy, // An acceptable deal
  notRecommended, // A bad deal
  insufficientInformation // Not enough facts to decide
}

extension VerdictX on Verdict { // Adds a readable name to each verdict
  String get label { // The name shown to the user
    switch (this) { // Checks which value this is
      case Verdict.mustBuy: // When it is "must buy"
        return 'Must Buy'; // Name for a very good deal
      case Verdict.canBuy: // When it is "can buy"
        return 'Can Buy'; // Name for an acceptable deal
      case Verdict.notRecommended: // When it is "not recommended"
        return 'Not Recommended'; // Name for a bad deal
      case Verdict.insufficientInformation: // When it is "insufficient information"
        return 'Insufficient Information'; // Name when facts are missing
    }
  }
}

/// Complete report assembled from AI observations and local rule-based checks.
class DealReport { // Defines the type "deal report"
  final String listingId; // Holds the listing's id (text)
  final Verdict verdict; // Holds the verdict

  // Price analysis
  final int? priceRangeMin; // Holds the price range min (whole number, may be empty)
  final int? priceRangeMax; // Holds the price range max (whole number, may be empty)
  final int? comparableCount; // Holds how many prices were compared (whole number, may be empty)
  final String? dataFreshness; // Holds how recent the prices are (text, may be empty)
  final String? priceMessage; // Holds the price message (text, may be empty)

  // Image analysis
  final int imagesAnalyzed; // Holds the number of photos checked (whole number)
  final String imageStatus; // Holds whether the photos could be checked (text)

  // AI and rule-based findings
  final List<String> positives; // Holds the good points (list of texts)
  final List<String> concerns; // Holds the points to worry about (list of texts)
  final List<String> conditionNotes; // Holds the condition notes (list of texts)
  final List<String> possibleMismatches; // Holds possible contradictions (list of texts)
  final List<String> unverifiedClaims; // Holds claims that cannot be confirmed (list of texts)

  // Buyer guidance
  final List<String> checklist; // Holds the checklist (list of texts)
  final List<String> questions; // Holds the questions (list of texts)
  final List<String> negotiationTips; // Holds the negotiation tips (list of texts)
  final List<String> safetyTips; // Holds the safety tips (list of texts)

  const DealReport({ // Constructor; its values are listed below
    required this.listingId, // The listing's id (required)
    required this.verdict, // The verdict (required)
    this.priceRangeMin, // The price range min (optional)
    this.priceRangeMax, // The price range max (optional)
    this.comparableCount, // How many prices were compared (optional)
    this.dataFreshness, // How recent the prices are (optional)
    this.priceMessage, // The price message (optional)
    this.imagesAnalyzed = 0, // The number of photos checked; default: 0
    this.imageStatus = 'unavailable', // Whether the photos could be checked; default: 'unavailable'
    this.positives = const [], // The good points; default: []
    this.concerns = const [], // The points to worry about; default: []
    this.conditionNotes = const [], // The condition notes; default: []
    this.possibleMismatches = const [], // Possible contradictions; default: []
    this.unverifiedClaims = const [], // Claims that cannot be confirmed; default: []
    this.checklist = const [], // The checklist; default: []
    this.questions = const [], // The questions; default: []
    this.negotiationTips = const [], // The negotiation tips; default: []
    this.safetyTips = const [], // The safety tips; default: []
  });

  /// Converts the report into a Firestore-compatible map.
  Map<String, dynamic> toMap() => { // Turns the user into data for the database
        'verdict': verdict.name, // Sets the verdict
        'priceRangeMin': priceRangeMin, // Stores the price range min
        'priceRangeMax': priceRangeMax, // Stores the price range max
        'comparableCount': comparableCount, // Passes on how many prices were compared
        'dataFreshness': dataFreshness, // Passes on how recent the prices are
        'priceMessage': priceMessage, // Stores the price message
        'imagesAnalyzed': imagesAnalyzed, // Passes on the number of photos checked
        'imageStatus': imageStatus, // Passes on whether the photos could be checked
        'positives': positives, // Passes on the good points
        'concerns': concerns, // Passes on the points to worry about
        'conditionNotes': conditionNotes, // Stores the condition notes
        'possibleMismatches': possibleMismatches, // Passes on possible contradictions
        'unverifiedClaims': unverifiedClaims, // Passes on claims that cannot be confirmed
        'checklist': checklist, // Stores the checklist
        'questions': questions, // Stores the questions
        'negotiationTips': negotiationTips, // Stores the negotiation tips
        'safetyTips': safetyTips, // Stores the safety tips
      };

  /// Creates a report from stored Firestore data.
  factory DealReport.fromMap( // Builds the report from saved data
    Map<String, dynamic> m, // The data to read
    String listingId, // Takes the listing's id
  ) { // Starts the function body
    return DealReport( // Returns the report object
      listingId: listingId, // Passes on the listing's id
      verdict: Verdict.values.byName( // Finds the verdict by its name
        (m['verdict'] ?? 'insufficientInformation') as String, // Uses "insufficient information" when missing
      ),
      priceRangeMin: m['priceRangeMin'] as int?, // Reads the price range min
      priceRangeMax: m['priceRangeMax'] as int?, // Reads the price range max
      comparableCount: m['comparableCount'] as int?, // Sets how many prices were compared
      dataFreshness: m['dataFreshness'] as String?, // Sets how recent the prices are
      priceMessage: m['priceMessage'] as String?, // Reads the price message
      imagesAnalyzed: (m['imagesAnalyzed'] ?? 0) as int, // Sets the number of photos checked
      imageStatus: (m['imageStatus'] ?? 'unavailable') as String, // Sets whether the photos could be checked
      positives: List<String>.from(m['positives'] ?? const []), // Sets the good points
      concerns: List<String>.from(m['concerns'] ?? const []), // Sets the points to worry about
      conditionNotes: List<String>.from(m['conditionNotes'] ?? const []), // Reads the condition notes
      possibleMismatches: List<String>.from( // Reads possible contradictions as a list
        m['possibleMismatches'] ?? const [], // Uses an empty list when missing
      ),
      unverifiedClaims: List<String>.from( // Reads claims that cannot be confirmed as a list
        m['unverifiedClaims'] ?? const [], // Uses an empty list when missing
      ),
      checklist: List<String>.from(m['checklist'] ?? const []), // Reads the checklist
      questions: List<String>.from(m['questions'] ?? const []), // Reads the questions
      negotiationTips: List<String>.from( // Reads the negotiation tips as a list
        m['negotiationTips'] ?? const [], // Uses an empty list when missing
      ),
      safetyTips: List<String>.from(m['safetyTips'] ?? const []), // Reads the safety tips
    );
  }
}
