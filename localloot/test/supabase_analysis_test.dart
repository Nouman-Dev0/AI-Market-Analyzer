import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:localloot/core/constants.dart';
import 'package:localloot/services/gemini_service.dart';
import 'package:localloot/services/supabase_analysis.dart';

void main() {
  GeminiService service(MockClientHandler handler, {String? token = 'login'}) => GeminiService(
      call: supabaseAnalysis(client: MockClient(handler), token: () async => token));

  Matcher failsWith(AiAnalysisError error) =>
      throwsA(isA<AiAnalysisException>().having((e) => e.error, 'error', error));

  test('sends the login and only the listing id, and reads the answer as UTF-8', () async {
    late http.Request sent;
    final analysis = await service((request) async {
      sent = request;
      return http.Response.bytes(
        utf8.encode(jsonEncode({
          'listingId': 'abc',
          'imageStatus': 'analyzed',
          'imagesAnalyzed': 3,
          'photosShowPhone': true,
          'visibleObservations': ['Scratch – on the back.'],
          'possibleMismatches': [],
          'unverifiedClaims': [],
          'suggestedChecks': [],
        })),
        200,
      );
    }).analyzeListing('abc');

    expect(sent.url.toString(), '$kSupabaseUrl/functions/v1/analyze-listing');
    expect(sent.headers['Authorization'], 'Bearer login');
    expect(jsonDecode(sent.body), {'listingId': 'abc'});
    expect(analysis.visibleObservations, ['Scratch – on the back.']);
  });

  for (final (status, body, error) in [
    (401, '{"reason":"signed-out"}', AiAnalysisError.signedOut),
    (403, '{"reason":"email-not-verified"}', AiAnalysisError.emailNotVerified),
    (404, '{"reason":"listing-not-found"}', AiAnalysisError.listingUnavailable),
    (409, '{"reason":"listing-not-active"}', AiAnalysisError.listingUnavailable),
    (429, '{"reason":"daily-limit"}', AiAnalysisError.limitReached),
    (502, '{"reason":"ai-invalid-response"}', AiAnalysisError.malformedResponse),
    (503, '{"reason":"ai-unavailable"}', AiAnalysisError.server),
    (504, '{"reason":"ai-timeout"}', AiAnalysisError.timeout),
    (404, '{"code":"NOT_FOUND"}', AiAnalysisError.server), // function not deployed
    (500, '<html>', AiAnalysisError.server),
    (200, '<html>', AiAnalysisError.malformedResponse),
  ]) {
    test('turns $status $body into $error', () {
      expect(service((_) async => http.Response(body, status)).analyzeListing('abc'), failsWith(error));
    });
  }

  test('reports a lost connection, a slow answer and a missing login', () async {
    await expectLater(service((_) async => throw http.ClientException('x')).analyzeListing('abc'),
        failsWith(AiAnalysisError.network));
    await expectLater(service((_) async => throw TimeoutException('x')).analyzeListing('abc'),
        failsWith(AiAnalysisError.timeout));
    await expectLater(service((_) async => http.Response('', 200), token: null).analyzeListing('abc'),
        failsWith(AiAnalysisError.signedOut));
  });
}
