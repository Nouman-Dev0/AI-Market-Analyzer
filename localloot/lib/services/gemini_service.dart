import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/ai_analysis.dart';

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

/// Asks the analyzeListing Cloud Function (see functions/) for the analysis.
/// The app never talks to Gemini itself and never holds the Gemini key.
class GeminiService implements AiAnalysisService {
  /// [call] is only replaced in tests.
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

    // The email may have been verified in a browser since login.
    if (!user.emailVerified) await user.reload();

    // Right after the email is verified, the cached token still says it is
    // not, and the function would refuse it. Fetch a new one in that case.
    final token = await user.getIdTokenResult();
    final verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
    if (verified && token.claims?['email_verified'] != true) {
      await user.getIdToken(true);
    }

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
    switch (details is Map ? details['reason'] : null) {
      case 'signed-out':
        return _signedOut;
      case 'email-not-verified':
        return const AiAnalysisException(
            AiAnalysisError.emailNotVerified, 'Please verify your email first. Open Profile and tap Verify email.');
      case 'invalid-listing-id':
      case 'listing-not-found':
        return const AiAnalysisException(
            AiAnalysisError.listingUnavailable, 'This listing no longer exists.');
      case 'listing-not-active':
        return const AiAnalysisException(
            AiAnalysisError.listingUnavailable, 'This phone is no longer for sale.');
      case 'daily-limit':
        return const AiAnalysisException(AiAnalysisError.limitReached,
            "You have reached today's analysis limit. Try again tomorrow.");
      case 'ai-timeout':
        return _timeout;
      case 'ai-invalid-response':
        return _malformed;
      case 'ai-unavailable':
      case 'server-error':
        return _server;
    }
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
