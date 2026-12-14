import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/ai_analysis.dart';
import 'package:localloot/models/deal_report.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/models/price_estimate.dart';
import 'package:localloot/services/analyzer_service.dart';
import 'package:localloot/services/price_service.dart';

/// A good phone at a good price, unless changed. The range is 40,000 to 50,000.
DealVerdict decide({
  int asking = 42000,
  String condition = 'Good',
  String defects = 'None',
  String description = 'Works well.',
  ImageStatus images = ImageStatus.analyzed,
  bool photosShowPhone = true,
  List<String> mismatches = const [],
  bool enoughPrices = true,
  String? priceMessage,
}) =>
    decideVerdict(
      listing: Listing.fromMap({
        'askingPrice': asking,
        'condition': condition,
        'knownDefects': defects,
        'description': description,
      }, 'id'),
      analysis: AiAnalysis(
        listingId: 'id',
        imageStatus: images,
        imagesAnalyzed: images == ImageStatus.unavailable ? 0 : 3,
        photosShowPhone: photosShowPhone && images != ImageStatus.unavailable,
        visibleObservations: const [],
        possibleMismatches: mismatches,
        unverifiedClaims: const [],
        suggestedChecks: const ['Test it.'],
      ),
      price: enoughPrices
          ? PriceEstimate(
              minPrice: 40000,
              maxPrice: 50000,
              comparableCount: 5,
              dataFreshness: 'Prices from Dec 2026',
              hasEnoughData: true,
              message: priceMessage,
            )
          : PriceEstimate.insufficientData(),
    );

void main() {
  group('the test cases in the project proposal', () {
    test('good condition and competitive price: positive, with reasons', () {
      final r = decide();
      expect(r.verdict, Verdict.mustBuy);
      expect(r.positives, isNotEmpty);
      expect(r.concerns, isEmpty);
    });

    test('overpriced: a price concern', () {
      final r = decide(asking: 60000);
      expect(r.verdict, Verdict.notRecommended);
      expect(r.concerns.single, contains('well above'));
    });

    test('photo contradicts description: flagged, never Must Buy', () {
      final r = decide(mismatches: ['The photo shows another model.']);
      expect(r.verdict, Verdict.canBuy);
      expect(r.concerns.single, contains('mismatches'));
    });

    test('missing photos or prices: no forced verdict', () {
      expect(decide(images: ImageStatus.unavailable).verdict, Verdict.insufficientInformation);
      expect(decide(photosShowPhone: false).verdict, Verdict.insufficientInformation);
      expect(decide(enoughPrices: false).verdict, Verdict.insufficientInformation);
    });

    test('suspiciously low price: caution, not an accusation', () {
      final r = decide(asking: 15000);
      expect(r.verdict, Verdict.canBuy);
      expect(r.concerns.single, contains('much lower'));
      expect(r.concerns.join().toLowerCase(), isNot(matches('scam|fraud|stolen|fake')));
    });
    // AI failure shows an error and no report: see report_screen_test.dart.
  });

  test('a low price never cancels a serious warning', () {
    for (final asking in [15000, 40000]) {
      expect(decide(asking: asking, condition: 'Poor').verdict, Verdict.notRecommended);
      expect(decide(asking: asking, defects: 'Screen cracked').verdict, Verdict.notRecommended);
    }
  });

  test('price limits', () {
    expect(decide(asking: 45000).verdict, Verdict.mustBuy);
    expect(decide(asking: 45001).verdict, Verdict.canBuy);
    expect(decide(asking: 57500).verdict, Verdict.canBuy);
    expect(decide(asking: 57501).verdict, Verdict.notRecommended);
    expect(decide(asking: 28000).verdict, Verdict.mustBuy);
    expect(decide(asking: 27999).verdict, Verdict.canBuy);
  });

  test('fair condition or a small defect is at most Can Buy', () {
    expect(decide(condition: 'Fair').verdict, Verdict.canBuy);
    expect(decide(condition: 'Like new').verdict, Verdict.mustBuy);
    expect(decide(defects: 'Light scratches').verdict, Verdict.canBuy);
  });

  test('damage in the description counts when the seller says there is none', () {
    final r = decide(description: 'Works well, small scratches on the back.');
    expect(r.verdict, Verdict.canBuy);
    expect(r.concerns.single, contains('"scratches"'));
    expect(decide(description: 'Back glass is broken').verdict, Verdict.notRecommended);
  });

  test('finds serious defects, but not ones the seller rules out', () {
    for (final text in [
      'cracked back', 'Water damage', 'Fingerprint not working', "doesn't charge",
      'iCloud locked', 'screen burn-in', 'no signal', 'No box. Screen broken',
    ]) {
      expect(decide(defects: text).verdict, Verdict.notRecommended, reason: text);
    }
    for (final text in [
      'No scratches or cracks', 'not cracked', 'crack-free', 'never broken',
      'without any dents', 'Snapdragon chip, scratchless', 'condition 10/10',
    ]) {
      expect(decide(description: text).verdict, Verdict.mustBuy, reason: text);
    }
  });

  test('says when the prices are samples', () {
    expect(decide(priceMessage: kSamplePriceNotice).concerns.single, contains('sample prices'));
  });

  group('buyer checklist', () {
    BuyerChecklist build(Map<String, dynamic> data, {bool enoughPrices = true}) => buildChecklist(
          listing: Listing.fromMap({'askingPrice': 42000, ...data}, 'id'),
          analysis: const AiAnalysis(
            listingId: 'id',
            imageStatus: ImageStatus.unavailable,
            imagesAnalyzed: 0,
            photosShowPhone: false,
            visibleObservations: [],
            possibleMismatches: [],
            unverifiedClaims: [],
            suggestedChecks: ['From the AI.'],
          ),
          price: enoughPrices
              ? const PriceEstimate(
                  minPrice: 40000,
                  maxPrice: 50000,
                  comparableCount: 5,
                  dataFreshness: 'Prices from Dec 2026',
                  hasEnoughData: true,
                )
              : PriceEstimate.insufficientData(),
        );

    test('negotiation follows the price', () {
      String tip(int asking) => build({'askingPrice': asking}).negotiation.first;
      expect(tip(60000), contains('up to Rs. 50,000'));
      expect(tip(48000), contains('offer about Rs. 45,000'));
      expect(tip(42000), contains('already low'));
    });

    test('gives no price without enough data', () {
      final c = build({}, enoughPrices: false);
      expect(c.negotiation.join(), isNot(contains('Rs.')));
    });

    test('asks only about what the seller left out', () {
      expect(build({}).questions, hasLength(5));
      final full = build({
        'reasonForSelling': 'Upgrade',
        'repairHistory': 'Never',
        'batteryHealth': 90,
        'warranty': 'None',
        'accessories': ['Box', 'Charger'],
      });
      expect(full.questions, hasLength(1));
      expect(full.negotiation, hasLength(1));
    });

    test('keeps the AI checks and adds the right PTA check', () {
      expect(build({'ptaStatus': 'PTA approved'}).tests, ['From the AI.', contains('*#06#')]);
      expect(build({'ptaStatus': 'Non-PTA'}).tests.last, contains('PTA tax'));
    });

    test('a very low price and known defects are raised', () {
      final c = build({'askingPrice': 20000, 'knownDefects': 'Cracked back'});
      expect(c.questions.first, contains('price lower'));
      expect(c.negotiation.join(), contains('known defects'));
    });
  });
}
