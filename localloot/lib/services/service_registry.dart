
import 'dart:io';

import 'auth_service.dart';
import 'contact_service.dart';
import 'gemini_service.dart';
import 'listing_service.dart';
import 'order_service.dart';
import 'price_service.dart';
import 'report_service.dart';

/// Thrown by placeholder services until real services are connected.
class BackendNotConnectedException implements Exception {
  const BackendNotConnectedException();

  @override
  String toString() => 'BackendNotConnectedException';
}

/// Central registry for application services.
class ServiceRegistry {
  static AuthService auth = _UnconnectedAuth();

  static ListingService listings = _UnconnectedListings();

  /// Sellers' phone numbers.
  static ContactService contacts = _UnconnectedContacts();

  static OrderService orders = _UnconnectedOrders();

  /// AI image and evidence analysis.
  static AiAnalysisService analysis = _UnconnectedAnalysis();

  /// Local market price dataset.
  static PriceService prices = AssetPriceService();

  /// Combined Deal Report service.
  static ReportService reports = _UnconnectedReports();
}

/// Converts technical errors into readable messages.
String errorMessage(Object e) {
  if (e is BackendNotConnectedException) {
    return 'The backend is not connected yet.';
  }

  if (e is SocketException) {
    return 'You are offline. Check your internet connection.';
  }

  final message = e.toString()
      .replaceFirst('Exception: ', '')
      .trim();

  return message.isEmpty
      ? 'Something went wrong. Please try again.'
      : message;
}

class _UnconnectedAuth implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}

class _UnconnectedListings implements ListingService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}

class _UnconnectedContacts implements ContactService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}

class _UnconnectedOrders implements OrderService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}

class _UnconnectedAnalysis implements AiAnalysisService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}

class _UnconnectedReports implements ReportService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const BackendNotConnectedException();
}
