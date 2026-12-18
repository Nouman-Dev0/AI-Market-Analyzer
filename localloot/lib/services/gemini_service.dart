import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' show ClientException;

import '../models/ai_analysis.dart';
import 'verified_user.dart';

/// Why an analysis failed, for screens that want to react differently.
enum AiAnalysisError {
  signedOut,
  emailNotVerified,
  listingUnavailable,
  limitReached,
  network,
  timeout,
  malformedResponse,
  server,
}

/// [toString] is the plain sentence to show, as errorMessage() expects.
class AiAnalysisException implements Exception {
  final AiAnalysisError error;
  final String message;
  const AiAnalysisException(this.error, this.message);

  @override
  String toString() => message;
}

/// CONTRACT for AI observations about a listing. Throws [AiAnalysisException]
/// on any failure and never returns an empty or made-up analysis.
abstract class AiAnalysisService {
  Future<AiAnalysis> analyzeListing(String listingId);
}

/// Sends a listing id to the backend and returns the raw response.
typedef AnalyzeListingCall = Future<Object?> Function(String listingId);

/// Asks the backend for the analysis: supabaseAnalysis in the live app, or the
/// analyzeListing Cloud Function (see functions/) with the local backend.
/// The app never talks to Gemini itself and never holds the Gemini key.
class GeminiService implements AiAnalysisService {
  /// Without [call], the Cloud Function is used.
  GeminiService({AnalyzeListingCall? call}) : _call = call ?? _callFunction;

  final AnalyzeListingCall _call;

  @override
  Future<AiAnalysis> analyzeListing(String listingId) async {
    try {
      return AiAnalysis.fromResponse(await _call(listingId), listingId: listingId);
    } on AiAnalysisException {
      rethrow;
    } on FirebaseFunctionsException catch (e) {
      throw _fromFunctions(e);
    } on FirebaseAuthException catch (e) {
      throw e.code == 'network-request-failed' ? _network : _signedOut;
    } on ClientException {
      throw _network;
    } on TimeoutException {
      throw _timeout;
    } on FormatException {
      throw _malformed;
    } catch (_) {
      throw _server;
    }
  }

  static Future<Object?> _callFunction(String listingId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw _signedOut;

    // If it is not verified, the function refuses the call with that reason.
    await confirmEmailVerified(user);

    // The region must match functions/src/index.ts.
    final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(
          'analyzeListing',
          // A little longer than the function's own 90 second limit.
          options: HttpsCallableOptions(timeout: const Duration(seconds: 95)),
        )
        .call<Object?>({'listingId': listingId});
    return result.data;
  }

  /// The function adds a reason to every error it raises. An error without one
  /// never got that far, so the status code decides.
  static AiAnalysisException _fromFunctions(FirebaseFunctionsException e) {
    final details = e.details;
    final known = fromReason(details is Map ? details['reason'] : null);
    if (known != null) return known;
    switch (e.code) {
      case 'unauthenticated':
        return _signedOut;
      case 'deadline-exceeded':
        return _timeout;
      // Without a reason these mean the request got no proper answer. The
      // Android SDK reports a lost connection as "internal".
      case 'unavailable':
      case 'internal':
        return _network;
      default:
        return _server;
    }
  }

  /// What to show for a reason given by the backend, or null if it is unknown.
  static AiAnalysisException? fromReason(Object? reason) => switch (reason) {
        'signed-out' => _signedOut,
        'email-not-verified' => const AiAnalysisException(
            AiAnalysisError.emailNotVerified, 'Please verify your email first. Open Profile and tap Verify email.'),
        'invalid-listing-id' || 'listing-not-found' => const AiAnalysisException(
            AiAnalysisError.listingUnavailable, 'This listing no longer exists.'),
        'listing-not-active' => const AiAnalysisException(
            AiAnalysisError.listingUnavailable, 'This phone is no longer for sale.'),
        'daily-limit' => const AiAnalysisException(AiAnalysisError.limitReached,
            "You have reached today's analysis limit. Try again tomorrow."),
        'ai-timeout' => _timeout,
        'ai-invalid-response' => _malformed,
        'ai-unavailable' || 'server-error' => _server,
        _ => null,
      };

  static const _signedOut =
      AiAnalysisException(AiAnalysisError.signedOut, 'Please log in to continue.');
  static const _network = AiAnalysisException(AiAnalysisError.network,
      'Could not reach the analysis service. Check your internet connection and try again.');
  static const _timeout = AiAnalysisException(
      AiAnalysisError.timeout, 'The analysis took too long. Please try again.');
  static const _malformed = AiAnalysisException(AiAnalysisError.malformedResponse,
      'The analysis could not be completed. Please try again.');
  static const _server = AiAnalysisException(AiAnalysisError.server,
      'The analysis service is unavailable. Please try again later.');
}
