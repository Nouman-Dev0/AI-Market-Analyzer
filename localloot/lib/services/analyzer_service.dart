import '../core/constants.dart'; // Imports the constants
import '../models/ai_analysis.dart'; // Imports the AI analysis data model
import '../models/deal_report.dart'; // Imports the deal report data model
import '../models/listing.dart'; // Imports the listing data model
import '../models/price_estimate.dart'; // Imports the price estimate data model
import 'price_service.dart'; // Imports the price service

/// The verdict and the reasons for it.
class DealVerdict { // Defines the type "deal verdict"
  final Verdict verdict; // Holds the verdict
  final List<String> positives; // Holds the good points (list of texts)
  final List<String> concerns; // Holds the points to worry about (list of texts)

  const DealVerdict(this.verdict, {this.positives = const [], this.concerns = const []}); // Constructor with the values it needs
}

/// Above this percentage of the range's highest price the phone is not
/// recommended; below that, negotiate.
const int kOverpricedPercent = 115; // Over 115% of the highest price is too expensive

/// Below this percentage of the range's lowest price, caution is needed.
const int kSuspiciousPercent = 70; // Under 70% of the lowest price is suspicious

/// The rule engine. The AI supplies observations; only these fixed rules turn
/// them into a verdict, so the same facts always give the same result.
///
/// 1. No photo of the phone, or no price range: Insufficient Information.
/// 2. Poor condition, a serious defect or far too expensive: Not Recommended.
///    A low price never changes this.
/// 3. Nothing left to check, good condition and a good price: Must Buy.
/// 4. Everything else: Can Buy.
DealVerdict decideVerdict({ // Decides the verdict with fixed rules
  required Listing listing, // Takes the listing (required)
  required AiAnalysis analysis, // Takes the AI observations (required)
  required PriceEstimate price, // Takes the price (required)
}) { // Starts the function body
  final positives = <String>[]; // The good points; starts empty
  final concerns = <String>[]; // The points to worry about; starts empty

  // Damage the seller mentions
  final saysNoDefects = _isNone(listing.knownDefects); // Whether the seller says there are no defects
  final written = '${saysNoDefects ? '' : listing.knownDefects}. ${listing.description}'; // Puts the defects and description together
  final serious = _mentions(written, _seriousDefects); // Looks for serious problems in the text
  final poor = listing.condition == 'Poor'; // Whether the condition is poor
  if (serious != null) concerns.add('The seller mentions a serious problem: "$serious".'); // Adds this concern when it applies
  if (poor) concerns.add('The seller rates the condition as poor.'); // Adds this concern when it applies
  if (!saysNoDefects && serious == null) { // Smaller defects are listed
    concerns.add('The seller lists known defects: ${listing.knownDefects.trim()}'); // Adds a point to worry about
  }
  final hidden = saysNoDefects ? _mentions(listing.description, _minorDamage) : null; // Looks for damage the seller did not list
  if (hidden != null) { // When the description names such damage
    concerns.add('The seller says there are no defects, but the description mentions "$hidden".'); // Adds a point to worry about
  }

  // Evidence
  final hasPhotos = analysis.imageStatus != ImageStatus.unavailable && analysis.photosShowPhone; // Whether at least one photo shows the phone
  if (analysis.imageStatus == ImageStatus.unavailable) { // When no photo could be checked
    concerns.add('No photos could be checked. Ask the seller for some.'); // Adds a point to worry about
  } else if (!analysis.photosShowPhone) { // When the photos show something else
    concerns.add('The photos do not appear to show the phone. Ask the seller for real ones.'); // Adds a point to worry about
  }
  if (analysis.possibleMismatches.isNotEmpty) { // When the AI found contradictions
    concerns.add('The AI noticed possible mismatches. See the list below.'); // Adds a point to worry about
  }

  // Price
  final min = price.minPrice; // The lowest comparable price
  final max = price.maxPrice; // The highest comparable price
  final asking = listing.askingPrice; // The price the seller asks
  final hasRange = price.hasEnoughData && min != null && max != null; // Whether there is a price range
  var overpriced = false; // Remembers "overpriced"; starts as no
  var goodPrice = false; // Remembers "good price"; starts as no
  if (!hasRange) { // When there is no price range
    concerns.add('There are not enough comparable prices to judge the asking price.'); // Adds a point to worry about
  } else if (asking > max) { // When the price is above the range
    overpriced = asking * 100 > max * kOverpricedPercent; // Whether it is far above the range
    concerns.add(overpriced // Adds a point about the high price
        ? 'The asking price is well above the estimated range.' // Text when it is far too high
        : 'The asking price is a little above the estimated range. Try to negotiate.'); // Text when it is a little too high
  } else if (asking * 100 < min * kSuspiciousPercent) { // When the price is suspiciously low
    concerns.add('The asking price is much lower than for similar phones. There may be a good ' // Adds a point to worry about
        'reason, so ask the seller why, meet in a public place and test the phone before paying.'); // The second half of the advice
  } else { // Otherwise
    goodPrice = asking <= (min + max) / 2; // Good when it is in the lower half of the range
    positives.add(goodPrice // Adds a point about the price
        ? 'The asking price is good compared with similar phones.' // Text for the lower half
        : 'The asking price is within the estimated range.'); // Text for the upper half
  }

  final goodCondition = listing.condition == 'Like new' || listing.condition == 'Good'; // Whether the condition is good enough
  if (goodCondition && serious == null) { // Good condition and no serious problem
    positives.add('The seller rates the condition as ${listing.condition.toLowerCase()}.'); // Adds a good point
  }
  if (hasPhotos && analysis.possibleMismatches.isEmpty) { // Photos are there and nothing contradicts them
    positives.add('The AI noticed no mismatch between the photos and the description.'); // Adds a good point
  }

  final Verdict verdict; // Holds the verdict
  if (!hasPhotos || !hasRange) { // Rule 1: facts are missing
    verdict = Verdict.insufficientInformation; // Verdict: not enough information
  } else if (poor || serious != null || overpriced) { // Rule 2: something is clearly bad
    verdict = Verdict.notRecommended; // Verdict: not recommended
  } else if (concerns.isEmpty && goodCondition && goodPrice) { // Rule 3: everything is good
    verdict = Verdict.mustBuy; // Verdict: must buy
  } else { // Otherwise
    verdict = Verdict.canBuy; // Rule 4: everything else can be bought
  }

  if (price.message?.contains(kSamplePriceNotice) ?? false) { // When sample prices were used
    concerns.add('This verdict uses sample prices for testing, so do not rely on it.'); // Adds a point to worry about
  }
  return DealVerdict(verdict, positives: positives, concerns: concerns); // Returns the verdict with its reasons
}

/// What to do before buying: tests, questions, negotiation and safety.
class BuyerChecklist { // Defines the type "buyer checklist"
  final List<String> tests; // Holds the tests (list of texts)
  final List<String> questions; // Holds the questions (list of texts)
  final List<String> negotiation; // Holds the negotiation (list of texts)

  const BuyerChecklist({required this.tests, required this.questions, required this.negotiation}); // Constructor with the values it needs

  static const safety = [ // Safety advice, the same for every phone
    'Meet in a busy public place in daylight, and take someone with you.', // Advice about the meeting place
    'Test the phone fully before you pay. Never pay in advance.', // Advice about paying
    'Make sure the seller has removed their Google or iCloud account.', // Advice about locked accounts
    "Ask for a written receipt with the IMEI and the seller's name.", // Advice about the receipt
  ];
}

/// Fits the checklist to this listing: it asks about what the seller left out.
BuyerChecklist buildChecklist({ // Builds the checklist for this phone
  required Listing listing, // Takes the listing (required)
  required AiAnalysis analysis, // Takes the AI observations (required)
  required PriceEstimate price, // Takes the price (required)
}) { // Starts the function body
  final asking = listing.askingPrice; // The price the seller asks
  final min = price.minPrice; // The lowest comparable price
  final max = price.maxPrice; // The highest comparable price
  final hasRange = price.hasEnoughData && min != null && max != null; // Whether there is a price range
  final middle = hasRange ? (min + max) ~/ 2 : 0; // The middle of the price range
  final missing = ['Box', 'Charger'].where((item) => !listing.accessories.contains(item)); // Box or charger that the seller did not list

  return BuyerChecklist( // Returns the checklist
    tests: [ // Things to test in person
      ...analysis.suggestedChecks, // The checks the AI suggested
      if (listing.ptaStatus == 'Non-PTA') // When the phone is not PTA approved
        'This phone is not PTA approved, so its SIM may stop working in Pakistan. ' // Warns about the SIM
            'Find out the PTA tax before you decide.' // and about the tax
      else // Otherwise
        'Dial *#06# to see the IMEI, then check with PTA that it is approved.', // Otherwise, how to check the approval
    ],
    questions: [ // Questions for the seller
      if (hasRange && asking < min) 'Why is the price lower than for similar phones?', // Asks about a low price
      if (listing.reasonForSelling == null) 'Why are you selling it?', // Question for when this is missing: reason for selling
      if (listing.repairHistory == null) 'Has it ever been opened or repaired?', // Question for when this is missing: repair history
      if (listing.batteryHealth == null) 'What is the battery health, and is the battery original?', // Question for when this is missing: battery health
      if (listing.warranty == null) 'Is there any warranty left?', // Question for when this is missing: warranty
      'Do calls, cameras, speakers, charging and the fingerprint or face unlock all work?', // Always asks about the main functions
    ],
    negotiation: [ // Tips for a lower price
      if (!hasRange) // Without a price range
        'Compare a few similar phones before you offer a price.' // advises to compare first
      else if (asking > max) // When the price is above the range
        'Similar phones cost up to ${formatRs(max)}. Use that to ask for a lower price.' // uses the highest price as an argument
      else if (asking > middle) // When it is in the upper half
        'Similar phones start at ${formatRs(min)}. You could offer about ${formatRs(middle)}.' // suggests the middle price
      else // Otherwise
        'The price is already low, so check the condition before asking for a discount.', // Otherwise the price is low already
      if (!_isNone(listing.knownDefects)) 'Ask for less because of the known defects.', // Defects are a reason to pay less
      if (missing.isNotEmpty) // When box or charger is not listed
        'The seller did not list: ${missing.join(', ').toLowerCase()}. If it is not included, ask for less.', // suggests to ask for less
    ],
  );
}

bool _isNone(String defects) => // Whether the text means "no defects"
    RegExp(r'^\W*(none|no|nil|n/?a|no (known )?(defects?|issues?|faults?|problems?))?\W*$', // Matches "none", "no issues" and similar
            caseSensitive: false) // Capital letters do not matter
        .hasMatch(defects); // Compares it with the text

final _seriousDefects = RegExp( // Words that mean a serious problem
  r"\b(?:crack(?:s|ed)?(?![ -]?free)|broken|shattered|swollen battery|battery swollen" // Broken glass and swollen batteries
  r"|(?:water|liquid)[ -]?damaged?|burn[ -]?in|green line" // Water damage and screen faults
  r"|dead (?:screen|display|battery|touch)|no (?:signal|network)" // Dead parts and no signal
  r"|(?:not|never|stopped) working|(?:does not|doesn't|doesnt|won't|wont|will not) " // Things that do not work
  r"(?:work|charge|turn on|switch on)" // The ends of those phrases
  r"|(?:icloud|google|frp|account|network)[ -]?lock(?:ed)?)\b", // Locked accounts
  caseSensitive: false, // Capital letters do not matter
);

final _minorDamage = RegExp( // Words that mean small damage
  r'\b(?:scratch(?:es|ed)?|dent(?:s|ed)?|chipped|scuff(?:s|ed)?|dead pixels?)\b(?![ -]?(?:free|less))', // Scratches, dents, chips and dead pixels
  caseSensitive: false, // Capital letters do not matter
);

/// "no", "not" or "without" shortly before a word, as in "no scratches or cracks".
final _negated = RegExp(r"\b(?:no|not|isn't|without|never|zero)\s+(?:[\w/]+\s+){0,2}$", // Words such as "no" just before the damage
    caseSensitive: false); // Capital letters do not matter

/// The first match of [pattern] in [text] that is not negated, or null.
String? _mentions(String text, RegExp pattern) { // Finds the first real mention of a problem
  for (final match in pattern.allMatches(text)) { // Goes through every match
    if (!_negated.hasMatch(text.substring(0, match.start))) return match[0]; // Returns it, unless it says "no ..."
  }
  return null; // Returns nothing
}
