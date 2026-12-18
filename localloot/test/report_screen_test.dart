import 'dart:async'; // Imports timers, futures and timeouts

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/core/constants.dart'; // Imports the constants
import 'package:localloot/models/ai_analysis.dart'; // Imports the AI analysis data model
import 'package:localloot/models/deal_report.dart'; // Imports the deal report data model
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/models/price_estimate.dart'; // Imports the price estimate data model
import 'package:localloot/providers/analysis_provider.dart'; // Imports the analysis provider
import 'package:localloot/screens/report/report_screen.dart'; // Imports the report screen
import 'package:localloot/services/combined_report_service.dart'; // Imports the combined report service
import 'package:localloot/services/gemini_service.dart'; // Imports the gemini service
import 'package:localloot/services/price_service.dart'; // Imports the price service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

class FakeAnalysis implements AiAnalysisService { // A fake version of the AI analysis service
  FakeAnalysis(this.answer); // Needs the answer it should give
  Future<AiAnalysis> Function() answer; // The answer to give
  final ids = <String>[]; // The listings that were asked for

  @override // Replaces the version from the parent class
  Future<AiAnalysis> analyzeListing(String listingId) { // Gets the AI observations
    ids.add(listingId); // Remembers the listing
    return answer(); // Gives the answer
  }
}

class FakePrices implements PriceService { // A fake version of the price service
  FakePrices(this.answer); // Needs the answer it should give
  final PriceEstimate answer; // Holds the answer

  @override // Replaces the version from the parent class
  Future<PriceEstimate> estimate(Listing listing) async => answer; // Always returns this price
}

class FailingPrices implements PriceService { // A fake version of the price service
  @override // Replaces the version from the parent class
  Future<PriceEstimate> estimate(Listing listing) async => throw Exception('no prices'); // Always fails
}

PriceEstimate range(int min, int max) => PriceEstimate( // Makes a price range
      minPrice: min, // Sets the lowest price of the range
      maxPrice: max, // Sets the highest price of the range
      comparableCount: 4, // How many prices were compared: 4
      dataFreshness: 'Prices from Dec 2026', // How recent the prices are: 'Prices from Dec 2026'
      hasEnoughData: true, // Whether there are enough prices: yes
    );

final listing = Listing.fromMap({ // A test listing
  'brand': 'Samsung', // The phone brand: 'Samsung'
  'model': 'Galaxy S21', // The phone model: 'Galaxy S21'
  'condition': 'Good', // The condition of the phone: 'Good'
  'ptaStatus': 'PTA approved', // The PTA approval status: 'PTA approved'
  'batteryHealth': 91, // The battery health in percent: 91
  'askingPrice': 64321, // The price the seller asks: 64321
}, 'abc'); // With a made-up id

const textOnly = AiAnalysis( // Observations without photos
  listingId: 'abc', // The listing's id: 'abc'
  imageStatus: ImageStatus.unavailable, // Sets whether the photos could be checked
  imagesAnalyzed: 0, // The number of photos checked: 0
  photosShowPhone: false, // Whether a photo shows a phone: no
  visibleObservations: [], // Sets what the photos show
  possibleMismatches: ['Defects say none but a repair is mentioned.'], // Sets possible contradictions
  unverifiedClaims: ['Battery health is 91 percent.'], // Sets claims that cannot be confirmed
  suggestedChecks: ['Test both cameras.'], // Sets things to check in person
);

const withPhotos = AiAnalysis( // Observations with photos
  listingId: 'abc', // The listing's id: 'abc'
  imageStatus: ImageStatus.partial, // Sets whether the photos could be checked
  imagesAnalyzed: 2, // The number of photos checked: 2
  photosShowPhone: true, // Whether a photo shows a phone: yes
  visibleObservations: ['There appears to be a scratch on the back.'], // Sets what the photos show
  possibleMismatches: [], // Sets possible contradictions
  unverifiedClaims: [], // Sets claims that cannot be confirmed
  suggestedChecks: [], // Sets things to check in person
);

void main() { // The tests start here
  final original = ServiceRegistry.analysis; // Remembers the AI service from before
  final originalPrices = ServiceRegistry.prices; // Remembers the price service from before
  final originalReports = ServiceRegistry.reports; // Remembers the report service from before
  setUp(() => ServiceRegistry.prices = FakePrices(PriceEstimate.insufficientData())); // Runs before every test
  tearDown(() { // Runs after every test
    ServiceRegistry.analysis = original; // Puts the service from before back
    ServiceRegistry.prices = originalPrices; // Puts the service from before back
    ServiceRegistry.reports = originalReports; // Puts the service from before back
  });

  /// The real report service, as main() connects it, with the fakes of this test.
  void connect() => ServiceRegistry.reports = CombinedReportService( // Uses the fake services for the report
        analysis: ServiceRegistry.analysis, // Sets the AI observations
        prices: ServiceRegistry.prices, // Uses the shared price service
      );

  Future<void> open(WidgetTester tester) { // Opens the report screen
    connect(); // Connects the fake services
    return tester.pumpWidget( // Shows the screen
        Provider( // Gives the screen its data
          create: (_) => AnalysisProvider(), // Creates the object
          child: MaterialApp(home: ReportScreen(listing: listing)), // The root of the app
        ),
      );
  }

  /// Everything on screen, including what is further down the list.
  String allText(WidgetTester tester) => // All text on the screen
      tester.widgetList<Text>(find.byType(Text, skipOffstage: false)).map((t) => t.data).join('\n'); // Finds every text, also below the visible part

  testWidgets('shows loading, then the observations', (tester) async { // Test: shows loading, then the observations
    tester.view.physicalSize = const Size(800, 3000); // the whole report at once
    tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
    addTearDown(tester.view.reset); // Undoes this after the test
    final pending = Completer<AiAnalysis>(); // An answer that comes later
    final service = FakeAnalysis(() => pending.future); // A service that waits for it
    ServiceRegistry.analysis = service; // Uses a fake analysis service in the test

    await open(tester); // Shows the buttons
    expect(find.textContaining('Preparing your Deal Report'), findsOneWidget); // Checks that 'Preparing your Deal Report' is shown

    pending.complete(textOnly); // Now the answer comes
    await tester.pump(); // Draws the next frame
    await tester.pump(); // Draws the next frame

    expect(service.ids, ['abc']); // Checks that the result is as expected
    expect(find.text('Samsung Galaxy S21'), findsOneWidget); // Checks that 'Samsung Galaxy S21' is shown
    expect(find.text('Defects say none but a repair is mentioned.'), findsOneWidget); // Checks that 'Defects say none but a repair is mentioned.' is shown
    expect(find.text('Battery health is 91 percent.'), findsOneWidget); // Checks that 'Battery health is 91 percent.' is shown
    expect(find.text('Test both cameras.'), findsOneWidget); // Checks that 'Test both cameras.' is shown
    expect(find.textContaining('No photos were checked'), findsOneWidget); // Checks that 'No photos were checked' is shown
    expect(find.text('What the photos appear to show'), findsNothing); // Checks that 'What the photos appear to show' is not shown
    expect(find.text('Seller says: Good · PTA approved · Battery 91%'), findsOneWidget); // Checks that 'Seller says: Good · PTA approved · Battery 91%' is shown
  });

  testWidgets('shows photo observations and says when a list is empty', (tester) async { // Test: shows photo observations and says when a list is empty
    tester.view.physicalSize = const Size(800, 3000); // the whole report at once
    tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
    addTearDown(tester.view.reset); // Undoes this after the test
    ServiceRegistry.analysis = FakeAnalysis(() async => withPhotos); // Uses a fake analysis service in the test
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame

    expect(find.textContaining('2 photos. Some photos could not be checked'), findsOneWidget); // Checks that '2 photos. Some photos could not be checked' is shown
    expect(find.text('There appears to be a scratch on the back.'), findsOneWidget); // Checks that 'There appears to be a scratch on the back.' is shown
    expect(find.textContaining('did not notice any'), findsOneWidget); // Checks that 'did not notice any' is shown
  });

  for (final (min, max, expected) in [ // Each example: range and expected sentence
    (60000, 70000, 'good compared with similar phones'), // A price inside the range
    (50000, 60000, 'a little above the estimated range'), // A price a little too high
    (40000, 50000, 'well above the estimated range'), // A price far too high
    (99000, 99900, 'much lower than for similar phones'), // A price that is very low
  ]) { // End of the list
    testWidgets('compares the asking price: $expected', (tester) async { // Test: compares the asking price: ...
      ServiceRegistry.analysis = FakeAnalysis(() async => textOnly); // Uses a fake analysis service in the test
      ServiceRegistry.prices = FakePrices(range(min, max)); // Uses a fake prices service in the test
      await open(tester); // Shows the buttons
      await tester.pump(); // Draws the next frame
      await tester.pump(); // Draws the next frame
      expect(find.text('Rs. 64,321'), findsOneWidget); // Checks that 'Rs. 64,321' is shown
      expect(find.text(formatRs(min)), findsOneWidget); // Checks that the result is as expected
      expect(find.text(formatRs(max)), findsOneWidget); // Checks that the result is as expected
      expect(find.textContaining(expected), findsOneWidget); // Checks that the result is as expected
      expect(find.textContaining('Source advertisements: 4'), findsOneWidget); // Checks that 'Source advertisements: 4' is shown
    });
  }

  testWidgets('shows the verdict with its reasons', (tester) async { // Test: shows the verdict with its reasons
    ServiceRegistry.analysis = FakeAnalysis(() async => withPhotos); // Uses a fake analysis service in the test
    ServiceRegistry.prices = FakePrices(range(64000, 70000)); // Uses a fake prices service in the test
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    await tester.pump(); // Draws the next frame
    expect(find.text('Must Buy'), findsOneWidget); // Checks that 'Must Buy' is shown
    expect(find.textContaining('good compared with similar phones'), findsOneWidget); // Checks that 'good compared with similar phones' is shown
  });

  testWidgets('a phone is not called too expensive when its condition is the problem', (tester) async { // Test: a phone is not called too expensive when its condition is the problem
    tester.view.physicalSize = const Size(800, 3000); // Sets the size of the test screen
    tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
    addTearDown(tester.view.reset); // Undoes this after the test
    ServiceRegistry.analysis = FakeAnalysis(() async => withPhotos); // Uses a fake analysis service in the test
    ServiceRegistry.prices = FakePrices(range(64000, 70000)); // Uses a fake prices service in the test
    connect(); // Connects the fake services
    final poor = Listing.fromMap({...listing.toMap(), 'condition': 'Poor'}, 'abc'); // The same phone in poor condition
    await tester.pumpWidget(Provider( // Draws this widget in the test
      create: (_) => AnalysisProvider(), // Creates the object
      child: MaterialApp(home: ReportScreen(listing: poor)), // The root of the app
    ));
    await tester.pump(); // Draws the next frame
    await tester.pump(); // Draws the next frame

    final text = allText(tester); // All text on the screen
    expect(text, contains('Not Recommended')); // Checks that the result is as expected
    expect(text, contains('rates the condition as poor')); // Checks that the result is as expected
    expect(text, isNot(contains('above the estimated'))); // Checks that the result is as expected
  });

  testWidgets('forces no verdict and no range without enough data', (tester) async { // Test: forces no verdict and no range without enough data
    tester.view.physicalSize = const Size(800, 3000); // the whole report at once
    tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
    addTearDown(tester.view.reset); // Undoes this after the test
    ServiceRegistry.analysis = FakeAnalysis(() async => textOnly); // Uses a fake analysis service in the test
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    await tester.pump(); // Draws the next frame

    final text = allText(tester); // All text on the screen
    expect(text, contains('Decided by fixed rules')); // Checks that the result is as expected
    expect(text, contains('Not enough comparable market data available.')); // Checks that the result is as expected
    expect(text, contains('Always inspect the phone')); // Checks that the result is as expected
    expect(text, isNot(contains('Estimated minimum'))); // Checks that the result is as expected
    for (final verdict in Verdict.values) { // Tries every verdict
      final shown = verdict == Verdict.insufficientInformation; // Whether the missing facts are explained
      expect(text.contains(verdict.label), shown, reason: verdict.label); // Checks that the result is as expected
    }
  });

  for (final lookupFails in [false, true]) { // With and without a price service
    testWidgets('always shows the full checklist (price lookup fails: $lookupFails)', (tester) async { // Test: always shows the full checklist (price lookup fails: ...
      tester.view.physicalSize = const Size(800, 4000); // the whole report at once
      tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
      addTearDown(tester.view.reset); // Undoes this after the test
      ServiceRegistry.analysis = FakeAnalysis(() async => withPhotos); // no AI suggestions
      if (lookupFails) ServiceRegistry.prices = FailingPrices(); // Uses a price service that fails
      await open(tester); // Shows the buttons
      await tester.pump(); // Draws the next frame
      await tester.pump(); // Draws the next frame
      for (final title in ['Check in person', 'Ask the seller', 'Negotiation tips', 'Stay safe']) { // Each section of the report
        expect(find.text(title), findsOneWidget); // Checks that the result is as expected
      }
      expect(find.textContaining('busy public place'), findsOneWidget); // Checks that 'busy public place' is shown
    });
  }

  testWidgets('rebuilding does not ask again', (tester) async { // Test: rebuilding does not ask again
    final service = FakeAnalysis(() async => textOnly); // A service that answers at once
    ServiceRegistry.analysis = service; // Uses a fake analysis service in the test
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    expect(service.ids, ['abc']); // Checks that the result is as expected
  });

  for (final fails in [false, true]) { // Tries success and failure
    testWidgets('leaving early is safe when the request ${fails ? 'fails' : 'succeeds'}', (tester) async { // Test: leaving early is safe when the request ...
      final pending = Completer<AiAnalysis>(); // An answer that comes later
      ServiceRegistry.analysis = FakeAnalysis(() => pending.future); // Uses a fake analysis service in the test
      await open(tester); // Shows the buttons
      await tester.pumpWidget(const SizedBox()); // Draws this widget in the test

      fails // When this example should fail
          ? pending.completeError(const AiAnalysisException(AiAnalysisError.network, 'Offline.')) // the answer is an error
          : pending.complete(textOnly); // otherwise it is a good answer
      await tester.pump(); // Draws the next frame
      expect(tester.takeException(), isNull); // Checks that the result is as expected
    });
  }

  test('asking again while a request is running joins it', () async { // Test: asking again while a request is running joins it
    final pending = Completer<AiAnalysis>(); // An answer that comes later
    final service = FakeAnalysis(() => pending.future); // A service that waits for it
    ServiceRegistry.analysis = service; // Uses a fake analysis service in the test
    connect(); // Connects the fake services
    final provider = AnalysisProvider(); // The real report logic

    final both = [provider.report(listing), provider.report(listing)]; // Asks twice at the same time
    await Future<void>.value(); // Lets the app work for a moment
    expect(service.ids, ['abc']); // Checks that the result is as expected
    pending.complete(textOnly); // Now the answer comes
    final reports = await Future.wait(both); // Waits for both reports
    expect(reports.first, same(reports.last)); // Checks that the result is as expected

    await provider.report(listing); // finished, so this is a new request
    expect(service.ids, ['abc', 'abc']); // Checks that the result is as expected
  });

  test('a request is not shared with the next user', () async { // Test: a request is not shared with the next user
    final service = FakeAnalysis(() => Completer<AiAnalysis>().future); // A service that never answers
    ServiceRegistry.analysis = service; // Uses a fake analysis service in the test
    connect(); // Connects the fake services
    final provider = AnalysisProvider()..onUserChanged('first'); // The first user is logged in
    provider.report(listing); // Asks for a report
    provider.onUserChanged('second'); // Another user logs in
    provider.report(listing); // Asks for a report
    await Future<void>.value(); // Lets the app work for a moment
    expect(service.ids, ['abc', 'abc']); // Checks that the result is as expected
  });

  testWidgets('shows an error and can try again', (tester) async { // Test: shows an error and can try again
    tester.view.physicalSize = const Size(800, 4000); // the whole report at once
    tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
    addTearDown(tester.view.reset); // Undoes this after the test
    final service = FakeAnalysis(() async => // A service that gives this answer
        throw const AiAnalysisException(AiAnalysisError.network, 'Could not reach it.')); // Stops with this error
    ServiceRegistry.analysis = service; // Uses a fake analysis service in the test

    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    expect(find.text('Could not reach it.'), findsOneWidget); // Checks that 'Could not reach it.' is shown
    expect(find.text('Check in person'), findsNothing); // no empty report
    for (final verdict in Verdict.values) { // Tries every verdict
      expect(find.text(verdict.label), findsNothing); // Checks that the result is as expected
    }

    service.answer = () async => textOnly; // From now on it works
    await tester.tap(find.text('Try again')); // Taps 'Try again'
    await tester.pump(); // Draws the next frame
    await tester.pump(); // Draws the next frame
    await tester.pump(); // the checklist waits for the price, which loads with the report
    expect(find.text('Test both cameras.'), findsOneWidget); // Checks that 'Test both cameras.' is shown
    expect(service.ids, ['abc', 'abc']); // Checks that the result is as expected
  });

  testWidgets('does not offer a retry when the daily limit is reached', (tester) async { // Test: does not offer a retry when the daily limit is reached
    ServiceRegistry.analysis = FakeAnalysis(() async => // Uses a fake analysis service in the test
        throw const AiAnalysisException(AiAnalysisError.limitReached, 'Try again tomorrow.')); // Stops with this error
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    expect(find.text('Try again tomorrow.'), findsOneWidget); // Checks that 'Try again tomorrow.' is shown
    expect(find.text('Try again'), findsNothing); // Checks that 'Try again' is not shown
  });

  testWidgets('shows a message when the service is not connected', (tester) async { // Test: shows a message when the service is not connected
    await open(tester); // Shows the buttons
    await tester.pump(); // Draws the next frame
    expect(find.textContaining('backend is not connected yet'), findsOneWidget); // Checks that 'backend is not connected yet' is shown
  });
}
