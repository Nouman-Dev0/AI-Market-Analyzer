import 'dart:async'; // Imports timers, futures and timeouts
import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")
import 'package:http/testing.dart'; // Imports a fake HTTP client for tests
import 'package:localloot/core/constants.dart'; // Imports the constants
import 'package:localloot/services/gemini_service.dart'; // Imports the gemini service
import 'package:localloot/services/supabase_analysis.dart'; // Imports the supabase analysis

void main() { // The tests start here
  GeminiService service(MockClientHandler handler, {String? token = 'login'}) => GeminiService( // Makes the real service with a fake server
      call: supabaseAnalysis(client: MockClient(handler), token: () async => token)); // and a made-up login

  Matcher failsWith(AiAnalysisError error) => // Checks which error it is
      throwsA(isA<AiAnalysisException>().having((e) => e.error, 'error', error)); // It must be exactly this error

  test('sends the login and only the listing id, and reads the answer as UTF-8', () async { // Test: sends the login and only the listing id, and reads the answer as UTF-8
    late http.Request sent; // The request that was sent
    final analysis = await service((request) async { // Asks for the observations
      sent = request; // Remembers the request
      return http.Response.bytes( // Returns an answer
        utf8.encode(jsonEncode({ // with this data
          'listingId': 'abc', // The listing's id: 'abc'
          'imageStatus': 'analyzed', // Whether the photos could be checked: 'analyzed'
          'imagesAnalyzed': 3, // The number of photos checked: 3
          'photosShowPhone': true, // Whether a photo shows a phone: yes
          'visibleObservations': ['Scratch – on the back.'], // Sets what the photos show
          'possibleMismatches': [], // Sets possible contradictions
          'unverifiedClaims': [], // Sets claims that cannot be confirmed
          'suggestedChecks': [], // Sets things to check in person
        })),
        200, // The number for success
      );
    }).analyzeListing('abc'); // for this listing

    expect(sent.url.toString(), '$kSupabaseUrl/functions/v1/analyze-listing'); // Checks that the result is as expected
    expect(sent.headers['Authorization'], 'Bearer login'); // Checks that the result is as expected
    expect(jsonDecode(sent.body), {'listingId': 'abc'}); // Checks that the result is as expected
    expect(analysis.visibleObservations, ['Scratch – on the back.']); // Checks that the result is as expected
  });

  for (final (status, body, error) in [ // Each example: number, data and error
    (401, '{"reason":"signed-out"}', AiAnalysisError.signedOut), // The server answers 401: signed out
    (403, '{"reason":"email-not-verified"}', AiAnalysisError.emailNotVerified), // The server answers 403: email not verified
    (404, '{"reason":"listing-not-found"}', AiAnalysisError.listingUnavailable), // The server answers 404: listing not found
    (409, '{"reason":"listing-not-active"}', AiAnalysisError.listingUnavailable), // The server answers 409: listing not active
    (429, '{"reason":"daily-limit"}', AiAnalysisError.limitReached), // The server answers 429: daily limit
    (502, '{"reason":"ai-invalid-response"}', AiAnalysisError.malformedResponse), // The server answers 502: ai invalid response
    (503, '{"reason":"ai-unavailable"}', AiAnalysisError.server), // The server answers 503: ai unavailable
    (504, '{"reason":"ai-timeout"}', AiAnalysisError.timeout), // The server answers 504: ai timeout
    (404, '{"code":"NOT_FOUND"}', AiAnalysisError.server), // function not deployed
    (500, '<html>', AiAnalysisError.server), // The server answers 500 with data that cannot be used
    (200, '<html>', AiAnalysisError.malformedResponse), // The server answers 200 with data that cannot be used
  ]) { // End of the list
    test('turns $status $body into $error', () { // Test: turns ...
      expect(service((_) async => http.Response(body, status)).analyzeListing('abc'), failsWith(error)); // Checks that the result is as expected
    });
  }

  test('reports a lost connection, a slow answer and a missing login', () async { // Test: reports a lost connection, a slow answer and a missing login
    await expectLater(service((_) async => throw http.ClientException('x')).analyzeListing('abc'), // A server that cannot be reached
        failsWith(AiAnalysisError.network)); // It must be a connection error
    await expectLater(service((_) async => throw TimeoutException('x')).analyzeListing('abc'), // A server that is too slow
        failsWith(AiAnalysisError.timeout)); // It must be a "too slow" error
    await expectLater(service((_) async => http.Response('', 200), token: null).analyzeListing('abc'), // Without a login
        failsWith(AiAnalysisError.signedOut)); // it must say so
  });
}
