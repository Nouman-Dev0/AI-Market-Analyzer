import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:localloot/models/ai_analysis.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/services/direct_gemini_service.dart';
import 'package:localloot/services/gemini_service.dart';

Listing listing([Map<String, dynamic> changes = const {}]) => Listing.fromMap({
      'sellerId': 'seller-id-1',
      'sellerName': 'Test Seller',
      'sellerCity': 'Quetta',
      'sellerPhone': '03001234567',
      'brand': 'Samsung',
      'model': 'Galaxy S21',
      'askingPrice': 64321,
      'originalPrice': 98765,
      'batteryHealth': 91,
      'photoUrls': ['https://example.com/photo.jpg'],
      'reasonForSelling': 'Moving abroad',
      'description': 'Call Test Seller on 0300 123 4567, final Rs. 64,000. Used 1.5 years.',
      ...changes,
    }, 'abc');

const lists = <String, Object?>{
  'possibleMismatches': <String>[],
  'unverifiedClaims': ['Battery health is claimed by the seller.'],
  'suggestedChecks': ['Test both cameras.'],
};

String answer(Object? output, {String finishReason = 'STOP'}) => jsonEncode({
      'candidates': [
        {
          'finishReason': finishReason,
          'content': {
            'parts': [
              {'text': 'thinking...', 'thought': true},
              {'text': output is String ? output : jsonEncode(output)},
            ],
          },
        },
      ],
    });

DirectGeminiService service(
  Future<http.Response> Function(http.Request) reply, {
  String apiKey = 'test-key',
  Future<Listing> Function(String)? loadListing,
  Duration timeout = const Duration(seconds: 5),
}) =>
    DirectGeminiService(
      apiKey: apiKey,
      client: MockClient(reply),
      loadListing: loadListing ?? (_) async => listing(),
      timeout: timeout,
    );

Matcher failsWith(AiAnalysisError error) =>
    throwsA(isA<AiAnalysisException>().having((e) => e.error, 'error', error));

void main() {
  test('returns the observations as a text-only analysis', () async {
    late http.Request sent;
    final analysis = await service((request) async {
      sent = request;
      return http.Response(answer(lists), 200);
    }).analyzeListing('abc');

    expect(analysis.listingId, 'abc');
    expect(analysis.imageStatus, ImageStatus.unavailable);
    expect(analysis.visibleObservations, isEmpty);
    expect(analysis.suggestedChecks, ['Test both cameras.']);
    expect(sent.headers['x-goog-api-key'], 'test-key');
    expect(sent.url.toString(), isNot(contains('test-key')));
    expect(sent.body, isNot(contains('test-key')));
  });

  test('sends no private details or prices', () {
    final request = jsonEncode(buildGeminiRequest(listing()));
    for (final private in [
      'seller-id-1', 'Test Seller', 'Quetta', '0300', '64321', '64,000', '98765', 'example.com', 'Moving abroad',
    ]) {
      expect(request, isNot(contains(private)), reason: private);
    }
    expect(buildGeminiInput(listing())['description'],
        'Call [removed] on [removed], final [price removed] Used 1.5 years.');
  });

  test('redacts contact details but keeps phone specs', () {
    for (final text in [
      '03001234567', '0300 123 4567', '+92 300 1234567', '92-300-1234567', '300 1234567',
      '35202-1234567-1', 'a.b@mail.com', 'wa.me/923001234567',
    ]) {
      expect(redactPersonal(text), '[removed]', reason: text);
    }
    const specs = '8 GB RAM, 128 GB, 5000 mAh, 120 Hz, 2022 model, used 1.5 years, 91% battery';
    expect(redactPersonal(specs), specs);
  });

  final malformed = <String, String>{
    'no JSON': 'oops',
    'a blocked prompt': jsonEncode({'promptFeedback': {}}),
    'a cut-off answer': answer(lists, finishReason: 'MAX_TOKENS'),
    'text that is not JSON': answer('Looks fine to me'),
    'a missing list': answer({...lists}..remove('suggestedChecks')),
    'a non-text item': answer({...lists, 'suggestedChecks': [1]}),
    'too many items': answer({...lists, 'suggestedChecks': List.filled(9, 'Check it.')}),
    'an oversized item': answer({...lists, 'suggestedChecks': ['x' * 501]}),
    'visual claims without photos': answer({...lists, 'visibleObservations': ['A scratch.']}),
    'only empty lists': answer({for (final name in lists.keys) name: <String>[]}),
    'a price': answer({...lists, 'suggestedChecks': ['It should cost Rs. 40,000.']}),
    'a verdict': answer({...lists, 'suggestedChecks': ['This is a good deal.']}),
  };
  malformed.forEach((name, body) {
    test('rejects $name', () {
      expect(service((_) async => http.Response(body, 200)).analyzeListing('abc'),
          failsWith(AiAnalysisError.malformedResponse));
    });
  });

  for (final status in [400, 403, 404, 429, 500, 503]) {
    test('HTTP $status is an error that does not show the raw text', () async {
      try {
        await service((_) async => http.Response('raw text', status)).analyzeListing('abc');
        fail('should have thrown');
      } on AiAnalysisException catch (e) {
        expect(e.error, AiAnalysisError.server);
        expect(e.message, isNot(contains('raw text')));
      }
    });
  }

  test('reports a lost connection and a timeout', () {
    expect(service((_) async => throw http.ClientException('offline')).analyzeListing('abc'),
        failsWith(AiAnalysisError.network));
    expect(
        service((_) => Completer<http.Response>().future, timeout: const Duration(milliseconds: 10))
            .analyzeListing('abc'),
        failsWith(AiAnalysisError.timeout));
  });

  test('does not call Gemini without a key or an active listing', () async {
    Future<http.Response> reply(http.Request _) async => fail('Gemini was called');

    await expectLater(
        service(reply, apiKey: '').analyzeListing('abc'), failsWith(AiAnalysisError.server));
    await expectLater(
        service(reply, loadListing: (_) async => listing({'status': 'sold'})).analyzeListing('abc'),
        failsWith(AiAnalysisError.listingUnavailable));
    await expectLater(
        service(reply, loadListing: (_) async => throw Exception('gone')).analyzeListing('abc'),
        failsWith(AiAnalysisError.network));
  });
}
