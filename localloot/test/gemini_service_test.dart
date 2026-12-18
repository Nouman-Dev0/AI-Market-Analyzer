import 'dart:async'; // Imports timers, futures and timeouts

import 'package:cloud_functions/cloud_functions.dart'; // Imports Firebase Cloud Functions
import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login
import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/models/ai_analysis.dart'; // Imports the AI analysis data model
import 'package:localloot/services/gemini_service.dart'; // Imports the gemini service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry

// Typed like the maps the platform channel really returns.
Map<Object?, Object?> response([Map<String, Object?> changes = const {}]) => <Object?, Object?>{ // A good answer of the server, with changes
      'listingId': 'abc', // The listing's id: 'abc'
      'imageStatus': 'analyzed', // Whether the photos could be checked: 'analyzed'
      'imagesAnalyzed': 3, // The number of photos checked: 3
      'photosShowPhone': true, // Whether a photo shows a phone: yes
      'visibleObservations': <Object?>['Scratch on the back glass.'], // Sets what the photos show
      'possibleMismatches': <Object?>[], // Sets possible contradictions
      'unverifiedClaims': <Object?>['Battery health is claimed by the seller.'], // Sets claims that cannot be confirmed
      'suggestedChecks': <Object?>['Test both cameras.'], // Sets things to check in person
      ...changes, // The changes of this test
    };

FirebaseFunctionsException functionsError(String code, [String? reason]) => // Makes a server error
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException( // The error
      code: code, // The code of the error
      message: 'raw server text', // The message to show: 'raw server text'
      details: reason == null ? null : <Object?, Object?>{'reason': reason}, // The reason, when there is one
    );

Matcher failsWith(AiAnalysisError error) => // Checks which error it is
    throwsA(isA<AiAnalysisException>().having((e) => e.error, 'error', error)); // It must be exactly this error

void main() { // The tests start here
  test('sends only the listing id and parses the response', () async { // Test: sends only the listing id and parses the response
    final sent = <String>[]; // The listings that were sent
    final service = GeminiService(call: (id) async { // The real service with a fake server
      sent.add(id); // Remembers the id
      return response(); // Returns the good answer
    });

    final analysis = await service.analyzeListing('abc'); // Asks for the observations

    expect(sent, ['abc']); // Checks that the result is as expected
    expect(analysis.listingId, 'abc'); // Checks that analysis.listingId is 'abc'
    expect(analysis.imageStatus, ImageStatus.analyzed); // Checks that analysis.imageStatus is ImageStatus.analyzed
    expect(analysis.imagesAnalyzed, 3); // Checks that analysis.imagesAnalyzed is 3
    expect(analysis.visibleObservations, ['Scratch on the back glass.']); // Checks that the result is as expected
    expect(analysis.possibleMismatches, isEmpty); // Checks that analysis.possibleMismatches is empty
    expect(analysis.unverifiedClaims, ['Battery health is claimed by the seller.']); // Checks that the result is as expected
    expect(analysis.suggestedChecks, ['Test both cameras.']); // Checks that the result is as expected
  });

  test('reports a text-only analysis as such', () async { // Test: reports a text-only analysis as such
    final service = GeminiService( // The real service with a fake server
      call: (_) async => response({ // Returns a changed answer
        'imageStatus': 'unavailable', // Whether the photos could be checked: 'unavailable'
        'imagesAnalyzed': 0, // The number of photos checked: 0
        'photosShowPhone': false, // Whether a photo shows a phone: no
        'visibleObservations': <Object?>[], // Sets what the photos show
      }),
    );
    expect((await service.analyzeListing('abc')).imageStatus, ImageStatus.unavailable); // Checks that the result is as expected
  });

  test('accepts the largest lists the backend can send', () async { // Test: accepts the largest lists the backend can send
    final service = GeminiService( // The real service with a fake server
      call: (_) async => response({'suggestedChecks': List<Object?>.filled(8, 'x' * 300)}), // Returns the longest texts allowed
    );
    expect((await service.analyzeListing('abc')).suggestedChecks, hasLength(8)); // Checks that the result is as expected
  });

  final malformed = <String, Object?>{ // Answers that must not be accepted
    'null': null, // Example to test: nothing
    'a string': 'ok', // Example to test: a string
    'an empty map': <Object?, Object?>{}, // Example to test: an empty map
    'another listing': response({'listingId': 'other'}), // Example to test: another listing
    'an unknown image status': response({'imageStatus': 'maybe'}), // Example to test: an unknown image status': response({'imageStatus
    'a missing photo answer': response()..remove('photosShowPhone'), // Example to test: a missing photo answer
    'a missing list': response()..remove('suggestedChecks'), // Example to test: a missing list
    'a non-text item': response({'suggestedChecks': <Object?>[1]}), // Example to test: a non-text item
    'a blank item': response({'suggestedChecks': <Object?>[' ']}), // Example to test: a blank item
    'text instead of a list': response({'suggestedChecks': 'Test both cameras.'}), // Example to test: text instead of a list
    'a photo count that is not a whole number': response({'imagesAnalyzed': '3'}), // Example to test: a photo count that is not a whole number
    'too many items': response({'suggestedChecks': List<Object?>.filled(9, 'Check it.')}), // Example to test: too many items
    'an oversized item': response({'suggestedChecks': <Object?>['x' * 501]}), // Example to test: an oversized item
    'visual claims without photos': response( // Claims about photos
        {'imageStatus': 'unavailable', 'imagesAnalyzed': 0, 'photosShowPhone': false}), // although there were no photos
    'a status that contradicts the count': response({'imagesAnalyzed': 0}), // Example to test: a status that contradicts the count
    'nothing in any list': response({ // An answer without any point
      'visibleObservations': <Object?>[], // Sets what the photos show
      'unverifiedClaims': <Object?>[], // Sets claims that cannot be confirmed
      'suggestedChecks': <Object?>[], // Sets things to check in person
    }),
  };
  malformed.forEach((name, data) { // Tries each of them
    test('rejects $name', () { // Test: rejects ...
      final service = GeminiService(call: (_) async => data); // A server that gives this answer
      expect(service.analyzeListing('abc'), failsWith(AiAnalysisError.malformedResponse)); // Checks that the result is as expected
    });
  });

  final failures = <(Object, AiAnalysisError)>[ // Each example: the error and what it must become
    (functionsError('unauthenticated', 'signed-out'), AiAnalysisError.signedOut), // Must be reported as: signed out
    (functionsError('unauthenticated'), AiAnalysisError.signedOut), // Must be reported as: signed out
    (functionsError('permission-denied', 'email-not-verified'), AiAnalysisError.emailNotVerified), // Must be reported as: email not verified
    (functionsError('not-found', 'listing-not-found'), AiAnalysisError.listingUnavailable), // Must be reported as: listing unavailable
    (functionsError('failed-precondition', 'listing-not-active'), AiAnalysisError.listingUnavailable), // Must be reported as: listing unavailable
    (functionsError('resource-exhausted', 'daily-limit'), AiAnalysisError.limitReached), // Must be reported as: limit reached
    (functionsError('deadline-exceeded', 'ai-timeout'), AiAnalysisError.timeout), // Must be reported as: timeout
    (functionsError('deadline-exceeded'), AiAnalysisError.timeout), // Must be reported as: timeout
    (functionsError('internal', 'ai-invalid-response'), AiAnalysisError.malformedResponse), // Must be reported as: malformed response
    (functionsError('unavailable', 'ai-unavailable'), AiAnalysisError.server), // Must be reported as: server
    (functionsError('internal', 'server-error'), AiAnalysisError.server), // Must be reported as: server
    (functionsError('not-found'), AiAnalysisError.server), // function not deployed
    (functionsError('unavailable'), AiAnalysisError.network), // Must be reported as: network
    (functionsError('internal'), AiAnalysisError.network), // Must be reported as: network
    (FirebaseAuthException(code: 'network-request-failed'), AiAnalysisError.network), // Must be reported as: network
    (FirebaseAuthException(code: 'user-token-expired'), AiAnalysisError.signedOut), // Must be reported as: signed out
    (TimeoutException('slow'), AiAnalysisError.timeout), // Must be reported as: timeout
    (StateError('bug'), AiAnalysisError.server), // Must be reported as: server
  ];
  for (final (thrown, expected) in failures) { // Tries each of them
    test('turns $thrown (${thrown is FirebaseFunctionsException ? thrown.details : ''}) into $expected', () { // Test: turns ...
      final service = GeminiService(call: (_) async => throw thrown); // A server that fails like this
      expect(service.analyzeListing('abc'), failsWith(expected)); // Checks that the result is as expected
    });
  }

  test('errors show as a plain sentence, without the raw server text', () async { // Test: errors show as a plain sentence, without the raw server text
    final service = GeminiService(call: (_) async => throw functionsError('internal', 'server-error')); // A server with a problem
    try { // Try this; errors are handled below
      await service.analyzeListing('abc'); // Asks for the observations
      fail('should have thrown'); // It must not get here
    } on AiAnalysisException catch (e) { // If this error happens: AI analysis exception
      expect(errorMessage(e), 'The analysis service is unavailable. Please try again later.'); // Checks that the result is as expected
    }
  });

  test('the analysis service is unconnected until main() sets it', () { // Test: the analysis service is unconnected until main() sets it
    expect(() => ServiceRegistry.analysis.analyzeListing('abc'), // Checks that the result is as expected
        throwsA(isA<BackendNotConnectedException>())); // It must say that there is no backend
  });
}
