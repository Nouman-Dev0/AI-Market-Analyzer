
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/listing.dart';
import '../models/order.dart';
import '../services/order_service.dart';
import '../services/service_registry.dart';

/// Buy requests, receipts and order status for both roles.
class OrderProvider extends ChangeNotifier {
  OrderService get _svc => ServiceRegistry.orders;

  String? _userId;

  List<Order> buying = [];
  List<Order> selling = [];

  bool loading = false;
  String? error;

  bool busy = false;
  String? actionError;

  /// Seller orders waiting for a response or receipt review.
  int get sellerPendingCount => selling
      .where(
        (order) =>
            order.status == OrderStatus.requested ||
            order.status == OrderStatus.receiptUploaded,
      )
      .length;

  Order? byId(String id) {
    for (final order in [...buying, ...selling]) {
      if (order.id == id) return order;
    }
    return null;
  }

  /// Whether someone has an unfinished order for this listing.
  bool hasActiveOrderFor(String listingId) =>
      selling.any((order) => order.listingId == listingId && order.isActive);

  bool buyerHasActiveOrderFor(String listingId) =>
      buying.any((order) => order.listingId == listingId && order.isActive);

  void onUserChanged(String? id) {
    if (id == _userId) return;

    _userId = id;
    buying = [];
    selling = [];
    error = null;
    actionError = null;

    notifyListeners();
  }

  Future<void> _fetch() async {
    buying = await _svc.getBuyerOrders();
    selling = await _svc.getSellerOrders();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      await _fetch();
    } catch (e) {
      error = errorMessage(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> _act(Future<void> Function() action) async {
    busy = true;
    actionError = null;
    notifyListeners();

    try {
      await action();
      await _fetch();
      return true;
    } catch (e) {
      actionError = errorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> createOrder(Listing listing) {
    return _act(() async {
      await _svc.createOrder(listing);
    });
  }

  Future<bool> respond(String orderId, {required bool accept}) {
    return _act(() async {
      await _svc.respondToRequest(orderId, accept: accept);
    });
  }

  Future<bool> uploadReceipt(String orderId, File receipt) {
    return _act(() async {
      await _svc.uploadReceipt(orderId, receipt);
    });
  }

  Future<bool> reviewReceipt(
    String orderId, {
    required bool approve,
    String? reason,
  }) {
    return _act(() async {
      await _svc.reviewReceipt(
        orderId,
        approve: approve,
        reason: reason,
      );
    });
  }

  Future<bool> confirmReceived(String orderId) {
    return _act(() async {
      await _svc.confirmReceived(orderId);
    });
  }

  Future<bool> cancel(String orderId) {
    return _act(() async {
      await _svc.cancelOrder(orderId);
    });
  }
}
