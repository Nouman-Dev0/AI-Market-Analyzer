import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")

import '../core/constants.dart'; // Imports the constants
import 'contact_service.dart'; // Imports the contact service
import 'supabase_functions.dart'; // Imports the supabase functions

/// Phone numbers through the seller-contact function (see supabase/).
class SupabaseContactService implements ContactService { // One version of the contact service
  /// The parameters are only replaced in tests.
  SupabaseContactService({http.Client? client, Future<String?> Function()? token}) // Takes a web client and a login, for tests
      : _client = client ?? http.Client(), // Uses the given client, or a new one
        _token = token ?? verifiedToken; // Uses the given login, or the real one

  final http.Client _client; // Sends web requests
  final Future<String?> Function() _token; // Gives proof of the login

  @override // Replaces the version from the parent class
  Future<void> saveMine(String phone) => _send('PUT', {'phone': phone}); // Sends the user's own number to the server

  @override // Replaces the version from the parent class
  Future<String> sellerPhone(String listingId) async { // Gets the number of a seller
    final phone = (await _send('POST', {'listingId': listingId}))['phone']; // Asks the server and reads the number
    if (phone is! String || phone.isEmpty) throw ContactException(_message(null)); // Stops when there is no number
    return phone; // Returns the number
  }

  Future<Map<String, dynamic>> _send(String method, Map<String, String> body) async { // Sends one request to the contact function
    final http.Response response; // The answer of the server
    try { // Try this; errors are handled below
      final login = await _token(); // Gets proof of the login
      if (login == null) throw ContactException(_message('signed-out')); // Stops when nobody is signed in
      final request = http.Request(method, Uri.parse('$kSupabaseUrl/functions/v1/seller-contact')) // Prepares the request
        ..headers['Authorization'] = 'Bearer $login' // Adds proof of the login
        ..headers['Content-Type'] = 'application/json' // Says that the data is JSON
        ..body = jsonEncode(body); // Adds the data as JSON
      response = await _client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 30)); // Sends it and waits at most 30 seconds
    } on ContactException { // If this error happens: contact exception
      rethrow; // Passes the same error on to the caller
    } catch (_) { // If anything goes wrong
      throw const ContactException( // Stops with this error
          'Could not reach the contact service. Check your internet connection and try again.'); // Message about the connection
    }

    if (response.statusCode == 200) { // After success
      try { // Try this; errors are handled below
        return jsonDecode(response.body) as Map<String, dynamic>; // Returns the data
      } catch (_) { // If anything goes wrong
        throw ContactException(_message(null)); // Stops with this error
      }
    }
    final reason = reasonFrom(response.body); // Reads why it failed
    debugPrint('Contact request failed: ${response.statusCode} $reason'); // Writes the problem to the log
    throw ContactException(_message(reason)); // Stops with this error
  }

  /// The reasons are in supabase/functions/seller-contact/handler.ts.
  static String _message(Object? reason) => switch (reason) { // Turns a reason into a sentence
        'signed-out' => 'Please log in again.', // Message: not logged in
        'email-not-verified' => 'Please verify your email first. Open Profile and tap Verify email.', // Message: email not verified
        'bad-phone' => 'Please add a valid phone number in your profile first.', // Message: wrong phone number
        'listing-not-found' => 'This listing no longer exists.', // Message: listing is gone
        'listing-not-active' => 'This phone is no longer for sale.', // Message: phone is sold
        'daily-limit' => 'You have contacted many sellers today. Please try again tomorrow.', // Message: daily limit reached
        'no-contact' => 'This seller has not added a phone number yet.', // Message: seller has no number
        _ => 'The contact service is unavailable. Please try again later.', // Message for everything else
      };
}
