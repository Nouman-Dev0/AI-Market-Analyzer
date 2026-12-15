
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';

import '../models/listing.dart';
import '../models/order.dart';
import 'order_receipt_storage.dart';
import 'order_service.dart';

/// Firebase implementation of the OrderService contract.
///
/// Firestore stores order information.
/// Firebase Storage stores payment receipts.
class FirestoreOrderService implements OrderService {
  FirestoreOrderService({
    required this._receiptStorage,
  });

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final OrderReceiptStorage _receiptStorage;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  CollectionReference<Map<String, dynamic>> get _listings =>
      _firestore.collection('listings');

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in to continue.');
    }

    return user.uid;
  }

  Future<Order> _getOrderDocument(String orderId) async {
    final document = await _orders.doc(orderId).get();

    if (!document.exists || document.data() == null) {
      throw Exception('Order not found.');
    }

    return Order.fromMap(document.data()!, document.id);
  }

  void _requireBuyer(Order order) {
    if (order.buyerId != _userId) {
      throw Exception('Only the buyer can perform this action.');
    }
  }

  void _requireSeller(Order order) {
    if (order.sellerId != _userId) {
      throw Exception('Only the seller can perform this action.');
    }
  }

  void _requireParticipant(Order order) {
    if (order.buyerId != _userId && order.sellerId != _userId) {
      throw Exception('You are not allowed to access this order.');
    }
  }

  List<Order> _sortOrders(List<Order> orders) {
    orders.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return orders;
  }

  @override
  Future<Order> createOrder(Listing listing) async {
    final buyerId = _userId;

    if (listing.sellerId == buyerId) {
      throw Exception('You cannot buy your own listing.');
    }

    final listingReference = _listings.doc(listing.id);
    final listingSnapshot = await listingReference.get();

    if (!listingSnapshot.exists || listingSnapshot.data() == null) {
      throw Exception('This listing is no longer available.');
    }

    final listingData = listingSnapshot.data()!;

    if (listingData['status'] != ListingStatus.active.name) {
      throw Exception('This phone is no longer available.');
    }

    if (listingData['sellerId'] != listing.sellerId) {
      throw Exception(
        'Listing information has changed. Refresh and try again.',
      );
    }

    // Prevent another active order by this buyer for the same listing.
    final existingOrders = await _orders
        .where('buyerId', isEqualTo: buyerId)
        .where('listingId', isEqualTo: listing.id)
        .get();

    for (final document in existingOrders.docs) {
      final existing = Order.fromMap(document.data(), document.id);

      if (existing.isActive) {
        throw Exception(
          'You already have an active request for this phone.',
        );
      }
    }

    final buyerDocument =
        await _firestore.collection('users').doc(buyerId).get();

    final buyerData = buyerDocument.data();

    if (buyerData == null) {
      throw Exception('Your account information could not be found.');
    }

    final buyerName = (buyerData['fullName'] ?? '').toString().trim();

    if (buyerName.isEmpty) {
      throw Exception(
        'Please complete your profile before placing an order.',
      );
    }

    final now = DateTime.now();
    final reference = _orders.doc();

    final order = Order(
      id: reference.id,
      listingId: listing.id,
      listingTitle: listing.title,
      listingPrice: listing.askingPrice,
      listingPhotoUrl:
          listing.photoUrls.isEmpty ? null : listing.photoUrls.first,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: listing.sellerId,
      sellerName: listing.sellerName,
      status: OrderStatus.requested,
      createdAt: now,
      updatedAt: now,
    );

    // Recheck listing availability inside the transaction.
    await _firestore.runTransaction((transaction) async {
      final freshListing = await transaction.get(listingReference);

      if (!freshListing.exists ||
          freshListing.data()?['status'] != ListingStatus.active.name) {
        throw Exception('This phone is no longer available.');
      }

      transaction.set(reference, order.toMap());
    });

    return order;
  }

  @override
  Future<List<Order>> getBuyerOrders() async {
    final snapshot = await _orders
        .where('buyerId', isEqualTo: _userId)
        .get();

    return _sortOrders(
      snapshot.docs
          .map((document) => Order.fromMap(document.data(), document.id))
          .toList(),
    );
  }

  @override
  Future<List<Order>> getSellerOrders() async {
    final snapshot = await _orders
        .where('sellerId', isEqualTo: _userId)
        .get();

    return _sortOrders(
      snapshot.docs
          .map((document) => Order.fromMap(document.data(), document.id))
          .toList(),
    );
  }

  @override
  Future<Order> getOrder(String orderId) async {
    final order = await _getOrderDocument(orderId);
    _requireParticipant(order);

    return order;
  }

  @override
  Future<void> respondToRequest(
    String orderId, {
    required bool accept,
  }) async {
    final reference = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Order not found.');
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id);

      _requireSeller(order);

      if (order.status != OrderStatus.requested) {
        throw Exception('This order request has already been processed.');
      }

      transaction.update(reference, {
        'status': accept
            ? OrderStatus.accepted.name
            : OrderStatus.rejected.name,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> uploadReceipt(String orderId, File receipt) async {
    final order = await _getOrderDocument(orderId);
    _requireBuyer(order);

    if (order.status != OrderStatus.accepted &&
        order.status != OrderStatus.paymentRejected) {
      throw Exception('You cannot upload a receipt at this stage.');
    }

    final receiptUrl = await _receiptStorage.upload(
      buyerId: order.buyerId,
      orderId: orderId,
      file: receipt,
    );

    final reference = _orders.doc(orderId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists || snapshot.data() == null) {
          throw Exception('Order not found.');
        }

        final latestOrder =
            Order.fromMap(snapshot.data()!, snapshot.id);

        _requireBuyer(latestOrder);

        if (latestOrder.status != OrderStatus.accepted &&
            latestOrder.status != OrderStatus.paymentRejected) {
          throw Exception(
            'The order status has changed. Please try again.',
          );
        }

        transaction.update(reference, {
          'receiptUrl': receiptUrl,
          'rejectReason': null,
          'status': OrderStatus.receiptUploaded.name,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });
      });
    } catch (_) {
      await _receiptStorage.deleteByUrl(receiptUrl);
      rethrow;
    }
  }

  @override
  Future<void> reviewReceipt(
    String orderId, {
    required bool approve,
    String? reason,
  }) async {
    final orderReference = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderReference);

      if (!orderSnapshot.exists || orderSnapshot.data() == null) {
        throw Exception('Order not found.');
      }

      final order = Order.fromMap(
        orderSnapshot.data()!,
        orderSnapshot.id,
      );

      _requireSeller(order);

      if (order.status != OrderStatus.receiptUploaded) {
        throw Exception('There is no receipt waiting for review.');
      }

      if (!approve && (reason == null || reason.trim().isEmpty)) {
        throw Exception(
          'Please provide a reason for rejecting the receipt.',
        );
      }

      // When the seller approves payment, mark the listing as sold.
      if (approve) {
        final listingReference = _listings.doc(order.listingId);
        final listingSnapshot = await transaction.get(listingReference);

        if (!listingSnapshot.exists) {
          throw Exception('The listing could not be found.');
        }

        if (listingSnapshot.data()?['sellerId'] != _userId) {
          throw Exception('You cannot update this listing.');
        }

        if (listingSnapshot.data()?['status'] !=
            ListingStatus.active.name) {
          throw Exception('This listing is no longer available.');
        }

        transaction.update(listingReference, {
          'status': ListingStatus.sold.name,
        });
      }

      transaction.update(orderReference, {
        'status': approve
            ? OrderStatus.paymentApproved.name
            : OrderStatus.paymentRejected.name,
        'rejectReason': approve ? null : reason!.trim(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> confirmReceived(String orderId) async {
    final reference = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Order not found.');
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id);

      _requireBuyer(order);

      if (order.status != OrderStatus.paymentApproved) {
        throw Exception(
          'The seller must confirm your payment first.',
        );
      }

      transaction.update(reference, {
        'status': OrderStatus.completed.name,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    final reference = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Order not found.');
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id);

      _requireBuyer(order);

      if (order.status != OrderStatus.requested) {
        throw Exception('Only a pending request can be cancelled.');
      }

      transaction.update(reference, {
        'status': OrderStatus.cancelled.name,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }
}
