import '../models/ai_analysis.dart';
import '../models/deal_report.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';
import 'price_service.dart';

/// The verdict and the reasons for it.
class DealVerdict {
  final Verdict verdict;
  final List<String> positives;
  final List<String> concerns;

  const DealVerdict(this.verdict, {this.positives = const [], this.concerns = const []});
}

/// Above this percentage of the range's highest price the phone is not
/// recommended; below that, negotiate.
const int kOverpricedPercent = 115;

/// Below this percentage of the range's lowest price, caution is needed.
const int kSuspiciousPercent = 70;

/// The rule engine. The AI supplies observations; only these fixed rules turn
/// them into a verdict, so the same facts always give the same result.
///
/// 1. No photo of the phone, or no price range: Insufficient Information.
/// 2. Poor condition, a serious defect or far too expensive: Not Recommended.
///    A low price never changes this.
/// 3. Nothing left to check, good condition and a good price: Must Buy.
/// 4. Everything else: Can Buy.
DealVerdict decideVerdict({
  required Listing listing,
  required AiAnalysis analysis,
  required PriceEstimate price,
}) {
  final positives = <String>[];
  final concerns = <String>[];

  // Damage the seller mentions
  final saysNoDefects = _isNone(listing.knownDefects);
  final written = '${saysNoDefects ? '' : listing.knownDefects}. ${listing.description}';
  final serious = _mentions(written, _seriousDefects);
  final poor = listing.condition == 'Poor';
  if (serious != null) concerns.add('The seller mentions a serious problem: "$serious".');
  if (poor) concerns.add('The seller rates the condition as poor.');
  if (!saysNoDefects && serious == null) {
    concerns.add('The seller lists known defects: ${listing.knownDefects.trim()}');
  }
  final hidden = saysNoDefects ? _mentions(listing.description, _minorDamage) : null;
  if (hidden != null) {
    concerns.add('The seller says there are no defects, but the description mentions "$hidden".');
  }

  // Evidence
  final hasPhotos = analysis.imageStatus != ImageStatus.unavailable && analysis.photosShowPhone;
  if (analysis.imageStatus == ImageStatus.unavailable) {
    concerns.add('There are no photos to check. Ask the seller for some.');
  } else if (!analysis.photosShowPhone) {
    concerns.add('The photos do not appear to show the phone. Ask the seller for real ones.');
  }
  if (analysis.possibleMismatches.isNotEmpty) {
    concerns.add('The AI noticed possible mismatches. See the list below.');
  }

  // Price
  final min = price.minPrice;
  final max = price.maxPrice;
  final asking = listing.askingPrice;
  final hasRange = price.hasEnoughData && min != null && max != null;
  var overpriced = false;
  var goodPrice = false;
  if (!hasRange) {
    concerns.add('There are not enough comparable prices to judge the asking price.');
  } else if (asking > max) {
    overpriced = asking * 100 > max * kOverpricedPercent;
    concerns.add(overpriced
        ? 'The asking price is well above the estimated range.'
        : 'The asking price is a little above the estimated range. Try to negotiate.');
  } else if (asking * 100 < min * kSuspiciousPercent) {
    concerns.add('The asking price is much lower than for similar phones. There may be a good '
        'reason, so ask the seller why, meet in a public place and test the phone before paying.');
  } else {
    goodPrice = asking <= (min + max) / 2;
    positives.add(goodPrice
        ? 'The asking price is good compared with similar phones.'
        : 'The asking price is within the estimated range.');
  }

  final goodCondition = listing.condition == 'Like new' || listing.condition == 'Good';
  if (goodCondition && serious == null) {
    positives.add('The seller rates the condition as ${listing.condition.toLowerCase()}.');
  }
  if (hasPhotos && analysis.possibleMismatches.isEmpty) {
    positives.add('The AI noticed no mismatch between the photos and the description.');
  }

  final Verdict verdict;
  if (!hasPhotos || !hasRange) {
    verdict = Verdict.insufficientInformation;
  } else if (poor || serious != null || overpriced) {
    verdict = Verdict.notRecommended;
  } else if (concerns.isEmpty && goodCondition && goodPrice) {
    verdict = Verdict.mustBuy;
  } else {
    verdict = Verdict.canBuy;
  }

  if (price.message?.contains(kSamplePriceNotice) ?? false) {
    concerns.add('This verdict uses sample prices for testing, so do not rely on it.');
  }
  return DealVerdict(verdict, positives: positives, concerns: concerns);
}

bool _isNone(String defects) =>
    RegExp(r'^\W*(none|no|nil|n/?a|no (known )?(defects?|issues?|faults?|problems?))?\W*$',
            caseSensitive: false)
        .hasMatch(defects);

final _seriousDefects = RegExp(
  r"\b(?:crack(?:s|ed)?(?![ -]?free)|broken|shattered|swollen battery|battery swollen"
  r"|(?:water|liquid)[ -]?damaged?|burn[ -]?in|green line"
  r"|dead (?:screen|display|battery|touch)|no (?:signal|network)"
  r"|(?:not|never|stopped) working|(?:does not|doesn't|doesnt|won't|wont|will not) "
  r"(?:work|charge|turn on|switch on)"
  r"|(?:icloud|google|frp|account|network)[ -]?lock(?:ed)?)\b",
  caseSensitive: false,
);

final _minorDamage = RegExp(
  r'\b(?:scratch(?:es|ed)?|dent(?:s|ed)?|chipped|scuff(?:s|ed)?|dead pixels?)\b(?![ -]?(?:free|less))',
  caseSensitive: false,
);

/// "no", "not" or "without" shortly before a word, as in "no scratches or cracks".
final _negated = RegExp(r"\b(?:no|not|isn't|without|never|zero)\s+(?:[\w/]+\s+){0,2}$",
    caseSensitive: false);

/// The first match of [pattern] in [text] that is not negated, or null.
String? _mentions(String text, RegExp pattern) {
  for (final match in pattern.allMatches(text)) {
    if (!_negated.hasMatch(text.substring(0, match.start))) return match[0];
  }
  return null;
}
