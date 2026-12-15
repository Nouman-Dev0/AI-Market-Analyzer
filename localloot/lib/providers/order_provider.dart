
import 'package:image_picker/image_picker.dart';

import 'package:flutter/foundation.dart';

import '../models/listing.dart';
import '../models/order.dart';
import '../services/order_service.dart';
import '../services/service_registry.dart';

/// Buy requests, receipts and order status for both roles (buyer and seller).
class OrderProvider extends ChangeNotifier {
  OrderService get _svc => ServiceRegistry.orders;
  String? _userId;

  List<Order> buying = []; // orders where I am the buyer
  List<Order> selling = []; // orders where I am the seller
  bool loading = false;
  String? error;

  bool busy = false;
  String? actionError;

  /// Seller orders waiting for me (new request or receipt to check).
  int get sellerPendingCount => selling
      .where((o) => o.status == OrderStatus.requested || o.status == OrderStatus.receiptUploaded)
      .length;

  Order? byId(String id) {
    for (final o in [...buying, ...selling]) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// True when someone has an unfinished order for this listing.
  bool hasActiveOrderFor(String listingId) =>
      selling.any((o) => o.listingId == listingId && o.isActive);

  bool buyerHasActiveOrderFor(String listingId) =>
      buying.any((o) => o.listingId == listingId && o.isActive);

  void onUserChanged(String? id) {
    if (id == _userId) return;
    _userId = id;
    buying = [];
    selling = [];
    error = null;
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

  Future<bool> createOrder(Listing listing) => _act(() async {
        await _svc.createOrder(listing);
      });

  Future<bool> respond(String orderId, {required bool accept}) =>
      _act(() => _svc.respondToRequest(orderId, accept: accept));

  Future<bool> uploadReceipt(String orderId, XFile receipt) =>
      _act(() => _svc.uploadReceipt(orderId, receipt));

  Future<bool> reviewReceipt(String orderId, {required bool approve, String? reason}) =>
      _act(() => _svc.reviewReceipt(orderId, approve: approve, reason: reason));

  Future<bool> confirmReceived(String orderId) => _act(() => _svc.confirmReceived(orderId));

  Future<bool> cancel(String orderId) => _act(() => _svc.cancelOrder(orderId));
}
