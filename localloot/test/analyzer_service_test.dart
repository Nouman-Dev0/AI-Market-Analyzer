import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/models/ai_analysis.dart'; // Imports the AI analysis data model
import 'package:localloot/models/deal_report.dart'; // Imports the deal report data model
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/models/price_estimate.dart'; // Imports the price estimate data model
import 'package:localloot/services/analyzer_service.dart'; // Imports the analyzer service
import 'package:localloot/services/price_service.dart'; // Imports the price service

/// A good phone at a good price, unless changed. The range is 40,000 to 50,000.
DealVerdict decide({ // Makes a verdict from a few facts
  int asking = 42000, // Takes the asking; default: 42000
  String condition = 'Good', // Takes the condition of the phone; default: 'Good'
  String defects = 'None', // Takes the defects; default: 'None'
  String description = 'Works well.', // Takes the seller's description; default: 'Works well.'
  ImageStatus images = ImageStatus.analyzed, // Takes the images; default: ImageStatus.analyzed
  bool photosShowPhone = true, // Takes whether a photo shows a phone; default: true
  List<String> mismatches = const [], // Takes the mismatches; default: const []
  bool enoughPrices = true, // Takes the enough prices; default: true
  String? priceMessage, // Takes the price message
}) => // All facts have a normal value
    decideVerdict( // Asks the real rules
      listing: Listing.fromMap({ // The listing
        'askingPrice': asking, // Sets the price the seller asks
        'condition': condition, // Passes on the condition of the phone
        'knownDefects': defects, // Sets the defects the seller lists
        'description': description, // Passes on the seller's description
      }, 'id'), // With a made-up id
      analysis: AiAnalysis( // The observations of the AI
        listingId: 'id', // The listing's id: 'id'
        imageStatus: images, // Sets whether the photos could be checked
        imagesAnalyzed: images == ImageStatus.unavailable ? 0 : 3, // Sets the number of photos checked
        photosShowPhone: photosShowPhone && images != ImageStatus.unavailable, // Sets whether a photo shows a phone
        visibleObservations: const [], // Sets what the photos show
        possibleMismatches: mismatches, // Sets possible contradictions
        unverifiedClaims: const [], // Sets claims that cannot be confirmed
        suggestedChecks: const ['Test it.'], // Sets things to check in person
      ),
      price: enoughPrices // The price range
          ? PriceEstimate( // A known range
              minPrice: 40000, // The lowest price of the range: 40000
              maxPrice: 50000, // The highest price of the range: 50000
              comparableCount: 5, // How many prices were compared: 5
              dataFreshness: 'Prices from Dec 2026', // How recent the prices are: 'Prices from Dec 2026'
              hasEnoughData: true, // Whether there are enough prices: yes
              message: priceMessage, // The message to show
            )
          : PriceEstimate.insufficientData(), // or an unknown price
    );

void main() { // The tests start here
  group('the test cases in the project proposal', () { // Tests about: the test cases in the project proposal
    test('good condition and competitive price: positive, with reasons', () { // Test: good condition and competitive price: positive, with reasons
      final r = decide(); // A normal phone
      expect(r.verdict, Verdict.mustBuy); // Checks that r.verdict is Verdict.mustBuy
      expect(r.positives, isNotEmpty); // Checks that the result is as expected
      expect(r.concerns, isEmpty); // Checks that r.concerns is empty
    });

    test('overpriced: a price concern', () { // Test: overpriced: a price concern
      final r = decide(asking: 60000); // A price that is too high
      expect(r.verdict, Verdict.notRecommended); // Checks that r.verdict is Verdict.notRecommended
      expect(r.concerns.single, contains('well above')); // Checks that the result is as expected
    });

    test('photo contradicts description: flagged, never Must Buy', () { // Test: photo contradicts description: flagged, never Must Buy
      final r = decide(mismatches: ['The photo shows another model.']); // The photos do not match
      expect(r.verdict, Verdict.canBuy); // Checks that r.verdict is Verdict.canBuy
      expect(r.concerns.single, contains('mismatches')); // Checks that the result is as expected
    });

    test('missing photos or prices: no forced verdict', () { // Test: missing photos or prices: no forced verdict
      expect(decide(images: ImageStatus.unavailable).verdict, Verdict.insufficientInformation); // Checks that the result is as expected
      expect(decide(photosShowPhone: false).verdict, Verdict.insufficientInformation); // Checks that the result is as expected
      expect(decide(enoughPrices: false).verdict, Verdict.insufficientInformation); // Checks that the result is as expected
    });

    test('suspiciously low price: caution, not an accusation', () { // Test: suspiciously low price: caution, not an accusation
      final r = decide(asking: 15000); // A price that is suspiciously low
      expect(r.verdict, Verdict.canBuy); // Checks that r.verdict is Verdict.canBuy
      expect(r.concerns.single, contains('much lower')); // Checks that the result is as expected
      expect(r.concerns.join().toLowerCase(), isNot(matches('scam|fraud|stolen|fake'))); // Checks that the result is as expected
    });
    // AI failure shows an error and no report: see report_screen_test.dart.
  });

  test('a low price never cancels a serious warning', () { // Test: a low price never cancels a serious warning
    for (final asking in [15000, 40000]) { // Tries a low and a high price
      expect(decide(asking: asking, condition: 'Poor').verdict, Verdict.notRecommended); // Checks that the result is as expected
      expect(decide(asking: asking, defects: 'Screen cracked').verdict, Verdict.notRecommended); // Checks that the result is as expected
    }
  });

  test('price limits', () { // Test: price limits
    expect(decide(asking: 45000).verdict, Verdict.mustBuy); // Checks that the result is as expected
    expect(decide(asking: 45001).verdict, Verdict.canBuy); // Checks that the result is as expected
    expect(decide(asking: 57500).verdict, Verdict.canBuy); // Checks that the result is as expected
    expect(decide(asking: 57501).verdict, Verdict.notRecommended); // Checks that the result is as expected
    expect(decide(asking: 28000).verdict, Verdict.mustBuy); // Checks that the result is as expected
    expect(decide(asking: 27999).verdict, Verdict.canBuy); // Checks that the result is as expected
  });

  test('fair condition or a small defect is at most Can Buy', () { // Test: fair condition or a small defect is at most Can Buy
    expect(decide(condition: 'Fair').verdict, Verdict.canBuy); // Checks that the result is as expected
    expect(decide(condition: 'Like new').verdict, Verdict.mustBuy); // Checks that the result is as expected
    expect(decide(defects: 'Light scratches').verdict, Verdict.canBuy); // Checks that the result is as expected
  });

  test('damage in the description counts when the seller says there is none', () { // Test: damage in the description counts when the seller says there is none
    final r = decide(description: 'Works well, small scratches on the back.'); // Only small damage
    expect(r.verdict, Verdict.canBuy); // Checks that r.verdict is Verdict.canBuy
    expect(r.concerns.single, contains('"scratches"')); // Checks that the result is as expected
    expect(decide(description: 'Back glass is broken').verdict, Verdict.notRecommended); // Checks that the result is as expected
  });

  test('finds serious defects, but not ones the seller rules out', () { // Test: finds serious defects, but not ones the seller rules out
    for (final text in [ // Tries descriptions with real problems
      'cracked back', 'Water damage', 'Fingerprint not working', "doesn't charge", // Broken glass, water and faults
      'iCloud locked', 'screen burn-in', 'no signal', 'No box. Screen broken', // Locked, bad screen and no signal
    ]) { // End of the list
      expect(decide(defects: text).verdict, Verdict.notRecommended, reason: text); // Checks that the result is as expected
    }
    for (final text in [ // Tries descriptions with real problems
      'No scratches or cracks', 'not cracked', 'crack-free', 'never broken', // These are not problems
      'without any dents', 'Snapdragon chip, scratchless', 'condition 10/10', // These are not problems either
    ]) { // End of the list
      expect(decide(description: text).verdict, Verdict.mustBuy, reason: text); // Checks that the result is as expected
    }
  });

  test('says when the prices are samples', () { // Test: says when the prices are samples
    expect(decide(priceMessage: kSamplePriceNotice).concerns.single, contains('sample prices')); // Checks that the result is as expected
  });

  group('buyer checklist', () { // Tests about: buyer checklist
    BuyerChecklist build(Map<String, dynamic> data, {bool enoughPrices = true}) => buildChecklist( // Builds a checklist for a phone
          listing: Listing.fromMap({'askingPrice': 42000, ...data}, 'id'), // Sets the listing
          analysis: const AiAnalysis( // The observations of the AI
            listingId: 'id', // The listing's id: 'id'
            imageStatus: ImageStatus.unavailable, // Sets whether the photos could be checked
            imagesAnalyzed: 0, // The number of photos checked: 0
            photosShowPhone: false, // Whether a photo shows a phone: no
            visibleObservations: [], // Sets what the photos show
            possibleMismatches: [], // Sets possible contradictions
            unverifiedClaims: [], // Sets claims that cannot be confirmed
            suggestedChecks: ['From the AI.'], // Sets things to check in person
          ),
          price: enoughPrices // The price range
              ? const PriceEstimate( // A known price range
                  minPrice: 40000, // The lowest price of the range: 40000
                  maxPrice: 50000, // The highest price of the range: 50000
                  comparableCount: 5, // How many prices were compared: 5
                  dataFreshness: 'Prices from Dec 2026', // How recent the prices are: 'Prices from Dec 2026'
                  hasEnoughData: true, // Whether there are enough prices: yes
                )
              : PriceEstimate.insufficientData(), // or an unknown price
        );

    test('negotiation follows the price', () { // Test: negotiation follows the price
      String tip(int asking) => build({'askingPrice': asking}).negotiation.first; // The first price tip for this price
      expect(tip(60000), contains('up to Rs. 50,000')); // Checks that the result is as expected
      expect(tip(48000), contains('offer about Rs. 45,000')); // Checks that the result is as expected
      expect(tip(42000), contains('already low')); // Checks that the result is as expected
    });

    test('gives no price without enough data', () { // Test: gives no price without enough data
      final c = build({}, enoughPrices: false); // A phone without a known price
      expect(c.negotiation.join(), isNot(contains('Rs.'))); // Checks that the result is as expected
    });

    test('asks only about what the seller left out', () { // Test: asks only about what the seller left out
      expect(build({}).questions, hasLength(5)); // Checks that the result is as expected
      final full = build({ // A phone with all facts filled in
        'reasonForSelling': 'Upgrade', // Why it is being sold: 'Upgrade'
        'repairHistory': 'Never', // Past repairs: 'Never'
        'batteryHealth': 90, // The battery health in percent: 90
        'warranty': 'None', // The warranty details: 'None'
        'accessories': ['Box', 'Charger'], // Sets the included accessories
      });
      expect(full.questions, hasLength(1)); // Checks that the result is as expected
      expect(full.negotiation, hasLength(1)); // Checks that the result is as expected
    });

    test('keeps the AI checks and adds the right PTA check', () { // Test: keeps the AI checks and adds the right PTA check
      expect(build({'ptaStatus': 'PTA approved'}).tests, ['From the AI.', contains('*#06#')]); // Checks that the result is as expected
      expect(build({'ptaStatus': 'Non-PTA'}).tests.last, contains('PTA tax')); // Checks that the result is as expected
    });

    test('a very low price and known defects are raised', () { // Test: a very low price and known defects are raised
      final c = build({'askingPrice': 20000, 'knownDefects': 'Cracked back'}); // A cheap phone with damage
      expect(c.questions.first, contains('price lower')); // Checks that the result is as expected
      expect(c.negotiation.join(), contains('known defects')); // Checks that the result is as expected
    });
  });
}
