import 'dart:io';

import '../models/listing.dart';
import '../models/order.dart';

/// CONTRACT for the storage duo. Receipts must be stored privately: only
/// the buyer and the seller of that order may read them.
///
/// Rule for the backend: when an order becomes `completed`, set its listing
/// to ListingStatus.sold.
abstract class OrderService {
  /// Creates an order with status `requested` for the signed-in buyer.
  Future<Order> createOrder(Listing listing);

  Future<List<Order>> getBuyerOrders();
  Future<List<Order>> getSellerOrders();
  Future<Order> getOrder(String orderId);

  /// Seller accepts (-> accepted) or rejects (-> rejected) a request.
  Future<void> respondToRequest(String orderId, {required bool accept});

  /// Buyer uploads the payment receipt (-> receiptUploaded).
  Future<void> uploadReceipt(String orderId, File receipt);

  /// Seller approves (-> paymentApproved) or rejects with a reason
  /// (-> paymentRejected, buyer may upload a new receipt).
  Future<void> reviewReceipt(String orderId, {required bool approve, String? reason});

  /// Buyer confirms the phone arrived (-> completed).
  Future<void> confirmReceived(String orderId);

  /// Buyer cancels while still `requested` (-> cancelled).
  Future<void> cancelOrder(String orderId);
}
