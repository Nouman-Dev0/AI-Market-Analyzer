import 'dart:io'; // Imports files and network errors

import '../models/listing.dart'; // Imports the listing data model
import '../models/order.dart'; // Imports the order data model

/// CONTRACT for the storage duo. Receipts must be stored privately: only
/// the buyer and the seller of that order may read them.
///
/// Rule for the backend: when an order becomes `completed`, set its listing
/// to ListingStatus.sold.
abstract class OrderService { // Lists what every order service must be able to do
  /// Creates an order with status `requested` for the signed-in buyer.
  Future<Order> createOrder(Listing listing); // Sends a buy request

  Future<List<Order>> getBuyerOrders(); // Gets the orders as buyer
  Future<List<Order>> getSellerOrders(); // Gets the orders as seller
  Future<Order> getOrder(String orderId); // Gets one order

  /// Seller accepts (-> accepted) or rejects (-> rejected) a request.
  Future<void> respondToRequest(String orderId, {required bool accept}); // Accepts or rejects a request

  /// Buyer uploads the payment receipt (-> receiptUploaded).
  Future<void> uploadReceipt(String orderId, File receipt); // Sends proof of payment

  /// Seller approves (-> paymentApproved) or rejects with a reason
  /// (-> paymentRejected, buyer may upload a new receipt).
  Future<void> reviewReceipt(String orderId, {required bool approve, String? reason}); // Accepts or rejects the proof

  /// Buyer confirms the phone arrived (-> completed).
  Future<void> confirmReceived(String orderId); // Confirms the phone was received

  /// Buyer cancels while still `requested` (-> cancelled).
  Future<void> cancelOrder(String orderId); // Stops an order
}
