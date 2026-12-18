import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")

import '../core/constants.dart'; // Imports the constants
import 'gemini_service.dart'; // Imports the gemini service
import 'supabase_functions.dart'; // Imports the supabase functions

/// Calls the analyze-listing function (see supabase/), for [GeminiService].
/// The parameters are only replaced in tests.
AnalyzeListingCall supabaseAnalysis({http.Client? client, Future<String?> Function()? token}) { // Creates the function that asks Supabase for a report
  final httpClient = client ?? http.Client(); // Uses the given web client, or a new one
  final getToken = token ?? verifiedToken; // Uses the given login, or the real one

  return (listingId) async { // The function that is returned
    final login = await getToken(); // Gets proof of the login
    if (login == null) throw GeminiService.fromReason('signed-out')!; // Stops when nobody is signed in

    final response = await httpClient // Sends the request
        .post( // as a POST request
          Uri.parse('$kSupabaseUrl/functions/v1/analyze-listing'), // The address of the AI function
          headers: {'Authorization': 'Bearer $login', 'Content-Type': 'application/json'}, // Sends the login and the data type
          body: jsonEncode({'listingId': listingId}), // The data that is sent
        )
        // Longer than the function waits for Gemini.
        .timeout(const Duration(seconds: 75)); // Waits at most 75 seconds

    // Not response.body: without a charset that would not read it as UTF-8.
    final text = utf8.decode(response.bodyBytes, allowMalformed: true); // Reads the answer as text
    if (response.statusCode == 200) return jsonDecode(text); // Returns the data after success

    final reason = reasonFrom(text); // Reads why it failed
    debugPrint('AI analysis failed: ${response.statusCode} $reason'); // Writes the problem to the log
    throw GeminiService.fromReason(reason) ?? GeminiService.fromReason('server-error')!; // Turns the reason into an error for the user
  };
}
