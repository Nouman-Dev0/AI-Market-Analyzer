import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/ai_analysis.dart';
import 'package:localloot/services/gemini_service.dart';
import 'package:localloot/services/service_registry.dart';

// Typed like the maps the platform channel really returns.
Map<Object?, Object?> response([Map<String, Object?> changes = const {}]) => <Object?, Object?>{
      'listingId': 'abc',
      'imageStatus': 'analyzed',
      'imagesAnalyzed': 3,
      'photosShowPhone': true,
      'visibleObservations': <Object?>['Scratch on the back glass.'],
      'possibleMismatches': <Object?>[],
      'unverifiedClaims': <Object?>['Battery health is claimed by the seller.'],
      'suggestedChecks': <Object?>['Test both cameras.'],
      ...changes,
    };

FirebaseFunctionsException functionsError(String code, [String? reason]) =>
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(
      code: code,
      message: 'raw server text',
      details: reason == null ? null : <Object?, Object?>{'reason': reason},
    );

Matcher failsWith(AiAnalysisError error) =>
    throwsA(isA<AiAnalysisException>().having((e) => e.error, 'error', error));

void main() {
  test('sends only the listing id and parses the response', () async {
    final sent = <String>[];
    final service = GeminiService(call: (id) async {
      sent.add(id);
      return response();
    });

    final analysis = await service.analyzeListing('abc');

    expect(sent, ['abc']);
    expect(analysis.listingId, 'abc');
    expect(analysis.imageStatus, ImageStatus.analyzed);
    expect(analysis.imagesAnalyzed, 3);
    expect(analysis.visibleObservations, ['Scratch on the back glass.']);
    expect(analysis.possibleMismatches, isEmpty);
    expect(analysis.unverifiedClaims, ['Battery health is claimed by the seller.']);
    expect(analysis.suggestedChecks, ['Test both cameras.']);
  });

  test('reports a text-only analysis as such', () async {
    final service = GeminiService(
      call: (_) async => response({
        'imageStatus': 'unavailable',
        'imagesAnalyzed': 0,
        'photosShowPhone': false,
        'visibleObservations': <Object?>[],
      }),
    );
    expect((await service.analyzeListing('abc')).imageStatus, ImageStatus.unavailable);
  });

  test('accepts the largest lists the backend can send', () async {
    final service = GeminiService(
      call: (_) async => response({'suggestedChecks': List<Object?>.filled(8, 'x' * 300)}),
    );
    expect((await service.analyzeListing('abc')).suggestedChecks, hasLength(8));
  });

  final malformed = <String, Object?>{
    'null': null,
    'a string': 'ok',
    'an empty map': <Object?, Object?>{},
    'another listing': response({'listingId': 'other'}),
    'an unknown image status': response({'imageStatus': 'maybe'}),
    'a missing photo answer': response()..remove('photosShowPhone'),
    'a missing list': response()..remove('suggestedChecks'),
    'a non-text item': response({'suggestedChecks': <Object?>[1]}),
    'a blank item': response({'suggestedChecks': <Object?>[' ']}),
    'text instead of a list': response({'suggestedChecks': 'Test both cameras.'}),
    'a photo count that is not a whole number': response({'imagesAnalyzed': '3'}),
    'too many items': response({'suggestedChecks': List<Object?>.filled(9, 'Check it.')}),
    'an oversized item': response({'suggestedChecks': <Object?>['x' * 501]}),
    'visual claims without photos': response(
        {'imageStatus': 'unavailable', 'imagesAnalyzed': 0, 'photosShowPhone': false}),
    'a status that contradicts the count': response({'imagesAnalyzed': 0}),
    'nothing in any list': response({
      'visibleObservations': <Object?>[],
      'unverifiedClaims': <Object?>[],
      'suggestedChecks': <Object?>[],
    }),
  };
  malformed.forEach((name, data) {
    test('rejects $name', () {
      final service = GeminiService(call: (_) async => data);
      expect(service.analyzeListing('abc'), failsWith(AiAnalysisError.malformedResponse));
    });
  });

  final failures = <(Object, AiAnalysisError)>[
    (functionsError('unauthenticated', 'signed-out'), AiAnalysisError.signedOut),
    (functionsError('unauthenticated'), AiAnalysisError.signedOut),
    (functionsError('permission-denied', 'email-not-verified'), AiAnalysisError.emailNotVerified),
    (functionsError('not-found', 'listing-not-found'), AiAnalysisError.listingUnavailable),
    (functionsError('failed-precondition', 'listing-not-active'), AiAnalysisError.listingUnavailable),
    (functionsError('resource-exhausted', 'daily-limit'), AiAnalysisError.limitReached),
    (functionsError('deadline-exceeded', 'ai-timeout'), AiAnalysisError.timeout),
    (functionsError('deadline-exceeded'), AiAnalysisError.timeout),
    (functionsError('internal', 'ai-invalid-response'), AiAnalysisError.malformedResponse),
    (functionsError('unavailable', 'ai-unavailable'), AiAnalysisError.server),
    (functionsError('internal', 'server-error'), AiAnalysisError.server),
    (functionsError('not-found'), AiAnalysisError.server), // function not deployed
    (functionsError('unavailable'), AiAnalysisError.network),
    (functionsError('internal'), AiAnalysisError.network),
    (FirebaseAuthException(code: 'network-request-failed'), AiAnalysisError.network),
    (FirebaseAuthException(code: 'user-token-expired'), AiAnalysisError.signedOut),
    (TimeoutException('slow'), AiAnalysisError.timeout),
    (StateError('bug'), AiAnalysisError.server),
  ];
  for (final (thrown, expected) in failures) {
    test('turns $thrown (${thrown is FirebaseFunctionsException ? thrown.details : ''}) into $expected', () {
      final service = GeminiService(call: (_) async => throw thrown);
      expect(service.analyzeListing('abc'), failsWith(expected));
    });
  }

  test('errors show as a plain sentence, without the raw server text', () async {
    final service = GeminiService(call: (_) async => throw functionsError('internal', 'server-error'));
    try {
      await service.analyzeListing('abc');
      fail('should have thrown');
    } on AiAnalysisException catch (e) {
      expect(errorMessage(e), 'The analysis service is unavailable. Please try again later.');
    }
  });

  test('the analysis service is unconnected until main() sets it', () {
    expect(() => ServiceRegistry.analysis.analyzeListing('abc'),
        throwsA(isA<BackendNotConnectedException>()));
  });
}
