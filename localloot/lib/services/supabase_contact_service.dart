import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'contact_service.dart';
import 'supabase_functions.dart';

/// Phone numbers through the seller-contact function (see supabase/).
class SupabaseContactService implements ContactService {
  /// The parameters are only replaced in tests.
  SupabaseContactService({http.Client? client, Future<String?> Function()? token})
      : _client = client ?? http.Client(),
        _token = token ?? verifiedToken;

  final http.Client _client;
  final Future<String?> Function() _token;

  @override
  Future<void> saveMine(String phone) => _send('PUT', {'phone': phone});

  @override
  Future<String> sellerPhone(String listingId) async {
    final phone = (await _send('POST', {'listingId': listingId}))['phone'];
    if (phone is! String || phone.isEmpty) throw ContactException(_message(null));
    return phone;
  }

  Future<Map<String, dynamic>> _send(String method, Map<String, String> body) async {
    final http.Response response;
    try {
      final login = await _token();
      if (login == null) throw ContactException(_message('signed-out'));
      final request = http.Request(method, Uri.parse('$kSupabaseUrl/functions/v1/seller-contact'))
        ..headers['Authorization'] = 'Bearer $login'
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
      response = await _client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 30));
    } on ContactException {
      rethrow;
    } catch (_) {
      throw const ContactException(
          'Could not reach the contact service. Check your internet connection and try again.');
    }

    if (response.statusCode == 200) {
      try {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw ContactException(_message(null));
      }
    }
    final reason = reasonFrom(response.body);
    debugPrint('Contact request failed: ${response.statusCode} $reason');
    throw ContactException(_message(reason));
  }

  /// The reasons are in supabase/functions/seller-contact/handler.ts.
  static String _message(Object? reason) => switch (reason) {
        'signed-out' => 'Please log in again.',
        'email-not-verified' => 'Please verify your email first. Open Profile and tap Verify email.',
        'bad-phone' => 'Please add a valid phone number in your profile first.',
        'listing-not-found' => 'This listing no longer exists.',
        'listing-not-active' => 'This phone is no longer for sale.',
        'daily-limit' => 'You have contacted many sellers today. Please try again tomorrow.',
        'no-contact' => 'This seller has not added a phone number yet.',
        _ => 'The contact service is unavailable. Please try again later.',
      };
}
