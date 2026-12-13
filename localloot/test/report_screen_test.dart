import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/ai_analysis.dart';
import 'package:localloot/models/deal_report.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/providers/analysis_provider.dart';
import 'package:localloot/screens/report/report_screen.dart';
import 'package:localloot/services/gemini_service.dart';
import 'package:localloot/services/service_registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class FakeAnalysis implements AiAnalysisService {
  FakeAnalysis(this.answer);
  Future<AiAnalysis> Function() answer;
  final ids = <String>[];

  @override
  Future<AiAnalysis> analyzeListing(String listingId) {
    ids.add(listingId);
    return answer();
  }
}

final listing = Listing.fromMap({
  'brand': 'Samsung',
  'model': 'Galaxy S21',
  'condition': 'Good',
  'ptaStatus': 'PTA approved',
  'batteryHealth': 91,
  'askingPrice': 64321,
}, 'abc');

const textOnly = AiAnalysis(
  listingId: 'abc',
  imageStatus: ImageStatus.unavailable,
  imagesAnalyzed: 0,
  visibleObservations: [],
  possibleMismatches: ['Defects say none but a repair is mentioned.'],
  unverifiedClaims: ['Battery health is 91 percent.'],
  suggestedChecks: ['Test both cameras.'],
);

const withPhotos = AiAnalysis(
  listingId: 'abc',
  imageStatus: ImageStatus.partial,
  imagesAnalyzed: 2,
  visibleObservations: ['There appears to be a scratch on the back.'],
  possibleMismatches: [],
  unverifiedClaims: [],
  suggestedChecks: [],
);

void main() {
  final original = ServiceRegistry.analysis;
  tearDown(() => ServiceRegistry.analysis = original);

  Future<void> open(WidgetTester tester) =>
      tester.pumpWidget(
        Provider(
          create: (_) => AnalysisProvider(),
          child: MaterialApp(home: ReportScreen(listing: listing)),
        ),
      );

  /// Everything on screen, including what is further down the list.
  String allText(WidgetTester tester) =>
      tester.widgetList<Text>(find.byType(Text, skipOffstage: false)).map((t) => t.data).join('\n');

  testWidgets('shows loading, then the observations', (tester) async {
    final pending = Completer<AiAnalysis>();
    final service = FakeAnalysis(() => pending.future);
    ServiceRegistry.analysis = service;

    await open(tester);
    expect(find.textContaining('Checking this listing'), findsOneWidget);

    pending.complete(textOnly);
    await tester.pump();
    await tester.pump();

    expect(service.ids, ['abc']);
    expect(find.text('Samsung Galaxy S21'), findsOneWidget);
    expect(find.text('Defects say none but a repair is mentioned.'), findsOneWidget);
    expect(find.text('Battery health is 91 percent.'), findsOneWidget);
    expect(find.text('Test both cameras.'), findsOneWidget);
    expect(find.textContaining('No photos were checked'), findsOneWidget);
    expect(find.text('Not enough evidence'), findsOneWidget);
    expect(find.text('What the photos appear to show'), findsNothing);
    expect(find.text('Seller says: Good · PTA approved · Battery 91%'), findsOneWidget);
  });

  testWidgets('shows photo observations and says when a list is empty', (tester) async {
    ServiceRegistry.analysis = FakeAnalysis(() async => withPhotos);
    await open(tester);
    await tester.pump();

    expect(find.text('Not enough evidence'), findsNothing);
    expect(find.textContaining('2 photos. Some photos could not be checked'), findsOneWidget);
    expect(find.text('There appears to be a scratch on the back.'), findsOneWidget);
    expect(find.textContaining('did not notice any'), findsOneWidget);
  });

  testWidgets('never shows a price or a verdict', (tester) async {
    tester.view.physicalSize = const Size(800, 3000); // the whole report at once
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ServiceRegistry.analysis = FakeAnalysis(() async => textOnly);
    await open(tester);
    await tester.pump();

    final text = allText(tester);
    expect(text, contains('They do not include a price or a verdict.'));
    expect(text, contains('Always inspect the phone in person.'));
    expect(text, isNot(matches(RegExp(r'\b(Rs|PKR)\b|64,?321'))));
    for (final verdict in Verdict.values) {
      expect(text, isNot(contains(verdict.label)));
    }
  });

  testWidgets('rebuilding does not ask again', (tester) async {
    final service = FakeAnalysis(() async => textOnly);
    ServiceRegistry.analysis = service;
    await open(tester);
    await tester.pump();
    await open(tester);
    await tester.pump();
    expect(service.ids, ['abc']);
  });

  for (final fails in [false, true]) {
    testWidgets('leaving early is safe when the request ${fails ? 'fails' : 'succeeds'}', (tester) async {
      final pending = Completer<AiAnalysis>();
      ServiceRegistry.analysis = FakeAnalysis(() => pending.future);
      await open(tester);
      await tester.pumpWidget(const SizedBox());

      fails
          ? pending.completeError(const AiAnalysisException(AiAnalysisError.network, 'Offline.'))
          : pending.complete(textOnly);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  test('asking again while a request is running joins it', () async {
    final pending = Completer<AiAnalysis>();
    final service = FakeAnalysis(() => pending.future);
    ServiceRegistry.analysis = service;
    final provider = AnalysisProvider();

    final both = [provider.analyze('abc'), provider.analyze('abc')];
    expect(service.ids, ['abc']);
    pending.complete(textOnly);
    expect(await Future.wait(both), [textOnly, textOnly]);

    await provider.analyze('abc'); // finished, so this is a new request
    expect(service.ids, ['abc', 'abc']);
  });

  test('a request is not shared with the next user', () async {
    final service = FakeAnalysis(() => Completer<AiAnalysis>().future);
    ServiceRegistry.analysis = service;
    final provider = AnalysisProvider()..onUserChanged('first');
    provider.analyze('abc');
    provider.onUserChanged('second');
    provider.analyze('abc');
    expect(service.ids, ['abc', 'abc']);
  });

  testWidgets('shows an error and can try again', (tester) async {
    final service = FakeAnalysis(() async =>
        throw const AiAnalysisException(AiAnalysisError.network, 'Could not reach it.'));
    ServiceRegistry.analysis = service;

    await open(tester);
    await tester.pump();
    expect(find.text('Could not reach it.'), findsOneWidget);
    expect(find.text('Check in person'), findsNothing); // no empty report

    service.answer = () async => textOnly;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Test both cameras.'), findsOneWidget);
    expect(service.ids, ['abc', 'abc']);
  });

  testWidgets('does not offer a retry when the daily limit is reached', (tester) async {
    ServiceRegistry.analysis = FakeAnalysis(() async =>
        throw const AiAnalysisException(AiAnalysisError.limitReached, 'Try again tomorrow.'));
    await open(tester);
    await tester.pump();
    expect(find.text('Try again tomorrow.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('shows a message when the service is not connected', (tester) async {
    await open(tester);
    await tester.pump();
    expect(find.textContaining('backend is not connected yet'), findsOneWidget);
  });
}
