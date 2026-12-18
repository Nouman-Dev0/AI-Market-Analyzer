
import 'dart:io'; // Imports files and network errors

import 'auth_service.dart'; // Imports the auth service
import 'contact_service.dart'; // Imports the contact service
import 'gemini_service.dart'; // Imports the gemini service
import 'listing_service.dart'; // Imports the listing service
import 'order_service.dart'; // Imports the order service
import 'price_service.dart'; // Imports the price service
import 'report_service.dart'; // Imports the report service

/// Thrown by placeholder services until real services are connected.
class BackendNotConnectedException implements Exception { // An error type: backend not connected exception
  const BackendNotConnectedException(); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  String toString() => 'BackendNotConnectedException'; // The text of this error
}

/// Central registry for application services.
class ServiceRegistry { // Defines the type "service registry"
  static AuthService auth = _UnconnectedAuth(); // The account service in use

  static ListingService listings = _UnconnectedListings(); // The listing service in use

  /// Sellers' phone numbers.
  static ContactService contacts = _UnconnectedContacts(); // The contact service in use

  static OrderService orders = _UnconnectedOrders(); // The order service in use

  /// AI image and evidence analysis.
  static AiAnalysisService analysis = _UnconnectedAnalysis(); // The AI service in use

  /// Local market price dataset.
  static PriceService prices = AssetPriceService(); // The price service in use

  /// Combined Deal Report service.
  static ReportService reports = _UnconnectedReports(); // The report service in use
}

/// Converts technical errors into readable messages.
String errorMessage(Object e) { // Turns an error into a readable sentence
  if (e is BackendNotConnectedException) { // When a service was never set up
    return 'The backend is not connected yet.'; // Message for developers
  }

  if (e is SocketException) { // When there is no internet
    return 'You are offline. Check your internet connection.'; // Message about the connection
  }

  final message = e.toString() // The text of the error
      .replaceFirst('Exception: ', '') // Without the word "Exception"
      .trim(); // Without extra spaces

  return message.isEmpty // When nothing is left
      ? 'Something went wrong. Please try again.' // Uses a general message
      : message; // Otherwise the message itself
}

class _UnconnectedAuth implements AuthService { // One version of the auth service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}

class _UnconnectedListings implements ListingService { // One version of the listing service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}

class _UnconnectedContacts implements ContactService { // One version of the contact service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}

class _UnconnectedOrders implements OrderService { // One version of the order service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}

class _UnconnectedAnalysis implements AiAnalysisService { // One version of the AI analysis service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}

class _UnconnectedReports implements ReportService { // One version of the report service
  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => // Handles methods this fake does not define
      throw const BackendNotConnectedException(); // Stops with this error
}
