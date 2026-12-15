
import 'dart:io';

import 'auth_service.dart';
import 'gemini_service.dart';
import 'listing_service.dart';
import 'order_service.dart';
import 'price_service.dart';
import 'report_service.dart';
import 'price_service.dart';

/// Thrown by the placeholder services until the real ones are plugged in.
class BackendNotConnectedException implements Exception {
  const BackendNotConnectedException();

  @override
  String toString() => 'BackendNotConnectedException';
}

/// The ONE place the app finds its services.
class ServiceRegistry {
  static AuthService auth = _UnconnectedAuth();
  static ListingService listings = _UnconnectedListings();
  static OrderService orders = _UnconnectedOrders();

  /// AI observations.
  static AiAnalysisService analysis = _UnconnectedAnalysis();

  /// Needs no backend: the price data is part of the app.
  static PriceService prices = AssetPriceService();

  /// Combined deal reports.
  static ReportService reports = _UnconnectedReports();

  /// Used-phone market price estimation.
  static final PriceService prices = PriceService();
}

/// Turns any error into a short sentence for the user.
String errorMessage(Object e) {
  if (e is BackendNotConnectedException) {
    return 'The backend is not connected yet. This will work once the storage and AI services are added.';
  }

  if (e is SocketException) {
    return 'You are offline. Check your internet connection and try again.';
  }

  final text = e.toString().replaceFirst('Exception: ', '').trim();

  return text.isEmpty ? 'Something went wrong. Please try again.' : text;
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
