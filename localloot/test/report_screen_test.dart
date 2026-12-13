import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/ai_analysis.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/screens/report/report_screen.dart';
import 'package:localloot/services/gemini_service.dart';
import 'package:localloot/services/service_registry.dart';
import 'package:material_ui/material_ui.dart';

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

final listing = Listing.fromMap({'brand': 'Samsung', 'model': 'Galaxy S21'}, 'abc');

const textOnly = AiAnalysis(
  listingId: 'abc',
  imageStatus: ImageStatus.unavailable,
  imagesAnalyzed: 0,
  visibleObservations: [],
  possibleMismatches: ['Defects say none but a repair is mentioned.'],
  unverifiedClaims: ['Battery health is 91 percent.'],
  suggestedChecks: ['Test both cameras.'],
);

void main() {
  final original = ServiceRegistry.analysis;
  tearDown(() => ServiceRegistry.analysis = original);

  Future<void> open(WidgetTester tester) =>
      tester.pumpWidget(MaterialApp(home: ReportScreen(listing: listing)));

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
    expect(find.text('Seen in the photos'), findsNothing);
  });

  testWidgets('shows an error and can try again', (tester) async {
    final service = FakeAnalysis(() async =>
        throw const AiAnalysisException(AiAnalysisError.network, 'Could not reach it.'));
    ServiceRegistry.analysis = service;

    await open(tester);
    await tester.pump();
    expect(find.text('Could not reach it.'), findsOneWidget);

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
