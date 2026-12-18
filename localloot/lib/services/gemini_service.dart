import 'dart:async'; // Imports timers, futures and timeouts

import 'package:cloud_functions/cloud_functions.dart'; // Imports Firebase Cloud Functions
import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login
import 'package:http/http.dart' show ClientException; // Imports the HTTP client for web requests

import '../models/ai_analysis.dart'; // Imports the AI analysis data model
import 'verified_user.dart'; // Imports the verified user

/// Why an analysis failed, for screens that want to react differently.
enum AiAnalysisError { // The possible values of AI analysis error
  signedOut, // Nobody is signed in
  emailNotVerified, // The email is not verified
  listingUnavailable, // The listing is gone or sold
  limitReached, // The daily limit is reached
  network, // There is no connection
  timeout, // It took too long
  malformedResponse, // The answer could not be read
  server, // The server had a problem
}

/// [toString] is the plain sentence to show, as errorMessage() expects.
class AiAnalysisException implements Exception { // An error type: AI analysis exception
  final AiAnalysisError error; // Holds the error
  final String message; // Holds the message (text)
  const AiAnalysisException(this.error, this.message); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  String toString() => message; // Shows only the message when printed
}

/// CONTRACT for AI observations about a listing. Throws [AiAnalysisException]
/// on any failure and never returns an empty or made-up analysis.
abstract class AiAnalysisService { // Lists what every AI analysis service must be able to do
  Future<AiAnalysis> analyzeListing(String listingId); // Gets the AI observations for a listing
}

/// Sends a listing id to the backend and returns the raw response.
typedef AnalyzeListingCall = Future<Object?> Function(String listingId); // The shape of a function that asks the server

/// Asks the backend for the analysis: supabaseAnalysis in the live app, or the
/// analyzeListing Cloud Function (see functions/) with the local backend.
/// The app never talks to Gemini itself and never holds the Gemini key.
class GeminiService implements AiAnalysisService { // One version of the AI analysis service
  /// Without [call], the Cloud Function is used.
  GeminiService({AnalyzeListingCall? call}) : _call = call ?? _callFunction; // Uses the given function, or the local one

  final AnalyzeListingCall _call; // Holds the call

  @override // Replaces the version from the parent class
  Future<AiAnalysis> analyzeListing(String listingId) async { // Gets the AI observations for a listing
    try { // Try this; errors are handled below
      return AiAnalysis.fromResponse(await _call(listingId), listingId: listingId); // Asks the server and checks the answer
    } on AiAnalysisException { // If this error happens: AI analysis exception
      rethrow; // Passes the same error on to the caller
    } on FirebaseFunctionsException catch (e) { // If this error happens: firebase functions exception
      throw _fromFunctions(e); // Turns a function error into our own error
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw e.code == 'network-request-failed' ? _network : _signedOut; // No connection, or a login problem
    } on ClientException { // If this error happens: client exception
      throw _network; // Reports the problem: network
    } on TimeoutException { // If this error happens: timeout exception
      throw _timeout; // Reports the problem: timeout
    } on FormatException { // If this error happens: format exception
      throw _malformed; // Reports the problem: malformed
    } catch (_) { // If anything goes wrong
      throw _server; // Reports the problem: server
    }
  }

  static Future<Object?> _callFunction(String listingId) async { // Asks the local Cloud Function
    final user = FirebaseAuth.instance.currentUser; // The signed-in user
    if (user == null) throw _signedOut; // Stops when nobody is signed in

    // If it is not verified, the function refuses the call with that reason.
    await confirmEmailVerified(user); // Makes sure the login is up to date

    // The region must match functions/src/index.ts.
    final result = await FirebaseFunctions.instanceFor(region: 'us-central1') // Finds the function in this region
        .httpsCallable( // Prepares the call
          'analyzeListing', // The name of the function
          // A little longer than the function's own 90 second limit.
          options: HttpsCallableOptions(timeout: const Duration(seconds: 95)), // Waits at most 95 seconds
        )
        .call<Object?>({'listingId': listingId}); // Sends only the id of the listing
    return result.data; // Returns the answer
  }

  /// The function adds a reason to every error it raises. An error without one
  /// never got that far, so the status code decides.
  static AiAnalysisException _fromFunctions(FirebaseFunctionsException e) { // Turns a function error into our own error
    final details = e.details; // Extra details from the server
    final known = fromReason(details is Map ? details['reason'] : null); // Looks for a known reason
    if (known != null) return known; // Uses it when there is one
    switch (e.code) { // Otherwise checks the error code
      case 'unauthenticated': // When it is "unauthenticated"
        return _signedOut; // Reports the problem: signed out
      case 'deadline-exceeded': // When it is "deadline-exceeded"
        return _timeout; // Reports the problem: timeout
      // Without a reason these mean the request got no proper answer. The
      // Android SDK reports a lost connection as "internal".
      case 'unavailable': // When it is "unavailable"
      case 'internal': // When it is "internal"
        return _network; // Reports the problem: network
      default: // Any other platform
        return _server; // Reports the problem: server
    }
  }

  /// What to show for a reason given by the backend, or null if it is unknown.
  static AiAnalysisException? fromReason(Object? reason) => switch (reason) { // Turns a reason from the server into an error
        'signed-out' => _signedOut, // Turns this server reason into the matching error
        'email-not-verified' => const AiAnalysisException( // The server said: email not verified
            AiAnalysisError.emailNotVerified, 'Please verify your email first. Open Profile and tap Verify email.'), // The message asks to verify the email
        'invalid-listing-id' || 'listing-not-found' => const AiAnalysisException( // The server said: invalid listing id
            AiAnalysisError.listingUnavailable, 'This listing no longer exists.'), // The message says the listing is gone
        'listing-not-active' => const AiAnalysisException( // The server said: listing not active
            AiAnalysisError.listingUnavailable, 'This phone is no longer for sale.'), // The message says the phone is sold
        'daily-limit' => const AiAnalysisException(AiAnalysisError.limitReached, // The server said: daily limit
            "You have reached today's analysis limit. Try again tomorrow."), // The message asks to wait until tomorrow
        'ai-timeout' => _timeout, // Turns this server reason into the matching error
        'ai-invalid-response' => _malformed, // Turns this server reason into the matching error
        'ai-unavailable' || 'server-error' => _server, // Turns this server reason into the matching error
        _ => null, // An unknown reason
      };

  static const _signedOut = // The error for: signed out
      AiAnalysisException(AiAnalysisError.signedOut, 'Please log in to continue.'); // The kind of problem and its message
  static const _network = AiAnalysisException(AiAnalysisError.network, // The error for: network
      'Could not reach the analysis service. Check your internet connection and try again.'); // The message about the connection
  static const _timeout = AiAnalysisException( // The error for: timeout
      AiAnalysisError.timeout, 'The analysis took too long. Please try again.'); // The kind of problem and its message
  static const _malformed = AiAnalysisException(AiAnalysisError.malformedResponse, // The error for: malformed
      'The analysis could not be completed. Please try again.'); // The message asks to try again
  static const _server = AiAnalysisException(AiAnalysisError.server, // The error for: server
      'The analysis service is unavailable. Please try again later.'); // The message asks to try later
}
