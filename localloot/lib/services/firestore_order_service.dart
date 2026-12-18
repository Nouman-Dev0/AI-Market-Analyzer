
import 'dart:io'; // Imports files and network errors

import 'package:cloud_firestore/cloud_firestore.dart' hide Order; // Imports the Firestore database
import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login

import '../models/listing.dart'; // Imports the listing data model
import '../models/order.dart'; // Imports the order data model
import 'order_receipt_storage.dart'; // Imports the order receipt storage
import 'order_service.dart'; // Imports the order service

/// Firebase implementation of the OrderService contract.
///
/// Firestore stores order information.
/// Firebase Storage stores payment receipts.
class FirestoreOrderService implements OrderService { // One version of the order service
  FirestoreOrderService({ // Needs a place to store receipts
    required this._receiptStorage, // The receipt storage (required)
  });

  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // The Firestore database
  final FirebaseAuth _auth = FirebaseAuth.instance; // The Firebase login tool
  final OrderReceiptStorage _receiptStorage; // Holds the receipt storage

  CollectionReference<Map<String, dynamic>> get _orders => // The collection with all orders
      _firestore.collection('orders'); // Its name in the database

  CollectionReference<Map<String, dynamic>> get _listings => // The collection with all listings
      _firestore.collection('listings'); // Its name in the database

  String get _userId { // The id of the signed-in user
    final user = _auth.currentUser; // The current Firebase login

    if (user == null) { // When the signed-in user is missing
      throw Exception('Please log in to continue.'); // Stops with this error
    }

    return user.uid; // Returns the id
  }

  Future<Order> _getOrderDocument(String orderId) async { // Loads one order
    final document = await _orders.doc(orderId).get(); // Gets its document

    if (!document.exists || document.data() == null) { // When it does not exist
      throw Exception('Order not found.'); // Stops with this error
    }

    return Order.fromMap(document.data()!, document.id); // Returns the order
  }

  void _requireBuyer(Order order) { // Only the buyer may continue
    if (order.buyerId != _userId) { // When somebody else tries
      throw Exception('Only the buyer can perform this action.'); // Stops with this error
    }
  }

  void _requireSeller(Order order) { // Only the seller may continue
    if (order.sellerId != _userId) { // When somebody else tries
      throw Exception('Only the seller can perform this action.'); // Stops with this error
    }
  }

  void _requireParticipant(Order order) { // Only the buyer or seller may continue
    if (order.buyerId != _userId && order.sellerId != _userId) { // When it is neither of them
      throw Exception('You are not allowed to access this order.'); // Stops with this error
    }
  }

  List<Order> _sortOrders(List<Order> orders) { // Puts the newest orders first
    orders.sort( // Sorts the orders
      (a, b) => b.createdAt.compareTo(a.createdAt), // Newest first
    );

    return orders; // Returns the orders
  }

  @override // Replaces the version from the parent class
  Future<Order> createOrder(Listing listing) async { // Sends a buy request
    final buyerId = _userId; // The buyer is the signed-in user

    if (listing.sellerId == buyerId) { // Nobody can buy their own phone
      throw Exception('You cannot buy your own listing.'); // Stops with this error
    }

    final listingReference = _listings.doc(listing.id); // The document of the phone
    final listingSnapshot = await listingReference.get(); // Loads the stored version

    if (!listingSnapshot.exists || listingSnapshot.data() == null) { // When it does not exist
      throw Exception('This listing is no longer available.'); // Stops with this error
    }

    final listingData = listingSnapshot.data()!; // The stored fields

    if (listingData['status'] != ListingStatus.active.name) { // It must still be for sale
      throw Exception('This phone is no longer available.'); // Stops with this error
    }

    if (listingData['sellerId'] != listing.sellerId) { // The seller must be the same
      throw Exception( // Stops with the error below
        'Listing information has changed. Refresh and try again.', // Asks the user to refresh
      );
    }

    // Prevent another active order by this buyer for the same listing.
    final existingOrders = await _orders // Looks for earlier orders
        .where('buyerId', isEqualTo: buyerId) // by this buyer
        .where('listingId', isEqualTo: listing.id) // for this phone
        .get(); // Runs the request

    for (final document in existingOrders.docs) { // Goes through them
      final existing = Order.fromMap(document.data(), document.id); // Reads this order

      if (existing.isActive) { // When it is still going on
        throw Exception( // Stops with the error below
          'You already have an active request for this phone.', // Tells the user about it
        );
      }
    }

    final buyerDocument = // Loads the buyer's profile
        await _firestore.collection('users').doc(buyerId).get(); // by the buyer's id

    final buyerData = buyerDocument.data(); // The stored fields

    if (buyerData == null) { // When the buyer data is missing
      throw Exception('Your account information could not be found.'); // Stops with this error
    }

    final buyerName = (buyerData['fullName'] ?? '').toString().trim(); // The buyer's name

    if (buyerName.isEmpty) { // When there is no name
      throw Exception( // Stops with the error below
        'Please complete your profile before placing an order.', // Asks for a complete profile
      );
    }

    final now = DateTime.now(); // The current time
    final reference = _orders.doc(); // Creates a document with a new id

    final order = Order( // Creates the order
      id: reference.id, // Sets the unique id
      listingId: listing.id, // Sets the listing's id
      listingTitle: listing.title, // Sets the listing's title
      listingPrice: listing.askingPrice, // Sets the listing's price
      listingPhotoUrl: // The photo of the phone
          listing.photoUrls.isEmpty ? null : listing.photoUrls.first, // The first photo, if there is one
      buyerId: buyerId, // Passes on the buyer's user id
      buyerName: buyerName, // Passes on the buyer's name
      sellerId: listing.sellerId, // Sets the seller's user id
      sellerName: listing.sellerName, // Sets the seller's name
      status: OrderStatus.requested, // Sets the current status
      createdAt: now, // Sets when it was created
      updatedAt: now, // Sets when it was last changed
    );

    // Recheck listing availability inside the transaction.
    await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
      final freshListing = await transaction.get(listingReference); // Loads the phone again

      if (!freshListing.exists || // It must still exist
          freshListing.data()?['status'] != ListingStatus.active.name) { // and still be for sale
        throw Exception('This phone is no longer available.'); // Stops with this error
      }

      transaction.set(reference, order.toMap()); // Saves the order
    });

    return order; // Returns the order
  }

  @override // Replaces the version from the parent class
  Future<List<Order>> getBuyerOrders() async { // Gets the orders as buyer
    final snapshot = await _orders // Asks the database
        .where('buyerId', isEqualTo: _userId) // for orders of this buyer
        .get(); // Runs the request

    return _sortOrders( // Returns them, newest first
      snapshot.docs // The documents found
          .map((document) => Order.fromMap(document.data(), document.id)) // Turns each into an order
          .toList(), // Turns the result into a list
    );
  }

  @override // Replaces the version from the parent class
  Future<List<Order>> getSellerOrders() async { // Gets the orders as seller
    final snapshot = await _orders // Asks the database
        .where('sellerId', isEqualTo: _userId) // for listings of this seller
        .get(); // Runs the request

    return _sortOrders( // Returns them, newest first
      snapshot.docs // The documents found
          .map((document) => Order.fromMap(document.data(), document.id)) // Turns each into an order
          .toList(), // Turns the result into a list
    );
  }

  @override // Replaces the version from the parent class
  Future<Order> getOrder(String orderId) async { // Gets one order
    final order = await _getOrderDocument(orderId); // Loads it
    _requireParticipant(order); // Checks that the user belongs to it

    return order; // Returns the order
  }

  @override // Replaces the version from the parent class
  Future<void> respondToRequest( // The seller answers a request
    String orderId, { // The id of the order
    required bool accept, // Takes the accept (required)
  }) async { // Starts the function body
    final reference = _orders.doc(orderId); // The document of the order

    await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
      final snapshot = await transaction.get(reference); // Loads the newest version

      if (!snapshot.exists || snapshot.data() == null) { // When it does not exist
        throw Exception('Order not found.'); // Stops with this error
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id); // Reads the order

      _requireSeller(order); // Only the seller may do this

      if (order.status != OrderStatus.requested) { // It must still be waiting
        throw Exception('This order request has already been processed.'); // Stops with this error
      }

      transaction.update(reference, { // Saves the change
        'status': accept // The new status
            ? OrderStatus.accepted.name // Accepted
            : OrderStatus.rejected.name, // or rejected
        'updatedAt': DateTime.now().millisecondsSinceEpoch, // Sets when it was last changed
      });
    });
  }

  @override // Replaces the version from the parent class
  Future<void> uploadReceipt(String orderId, File receipt) async { // The buyer sends proof of payment
    final order = await _getOrderDocument(orderId); // Loads it
    _requireBuyer(order); // Only the buyer may do this

    if (order.status != OrderStatus.accepted && // The order must be accepted
        order.status != OrderStatus.paymentRejected) { // or have a rejected receipt
      throw Exception('You cannot upload a receipt at this stage.'); // Stops with this error
    }

    final receiptUrl = await _receiptStorage.upload( // Uploads the photo of the receipt
      buyerId: order.buyerId, // Sets the buyer's user id
      orderId: orderId, // Passes on the order's id
      file: receipt, // The photo file
    );

    final reference = _orders.doc(orderId); // The document of the order

    try { // Try this; errors are handled below
      await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
        final snapshot = await transaction.get(reference); // Loads the newest version

        if (!snapshot.exists || snapshot.data() == null) { // When it does not exist
          throw Exception('Order not found.'); // Stops with this error
        }

        final latestOrder = // The newest version of the order
            Order.fromMap(snapshot.data()!, snapshot.id); // Reads it

        _requireBuyer(latestOrder); // Only the buyer may do this

        if (latestOrder.status != OrderStatus.accepted && // The status must still be accepted
            latestOrder.status != OrderStatus.paymentRejected) { // or have a rejected receipt
          throw Exception( // Stops with the error below
            'The order status has changed. Please try again.', // Asks the user to try again
          );
        }

        transaction.update(reference, { // Saves the change
          'receiptUrl': receiptUrl, // Passes on the link to the payment receipt
          'rejectReason': null, // Why it was rejected: none
          'status': OrderStatus.receiptUploaded.name, // Sets the current status
          'updatedAt': DateTime.now().millisecondsSinceEpoch, // Sets when it was last changed
        });
      });
    } catch (_) { // If anything goes wrong
      await _receiptStorage.deleteByUrl(receiptUrl); // Removes the photo when saving failed
      rethrow; // Passes the same error on to the caller
    }
  }

  @override // Replaces the version from the parent class
  Future<void> reviewReceipt( // The seller checks the receipt
    String orderId, { // The id of the order
    required bool approve, // Takes the approve (required)
    String? reason, // Takes the reason
  }) async { // Starts the function body
    final orderReference = _orders.doc(orderId); // The document of the order

    await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
      final orderSnapshot = await transaction.get(orderReference); // Loads the newest version

      if (!orderSnapshot.exists || orderSnapshot.data() == null) { // When it does not exist
        throw Exception('Order not found.'); // Stops with this error
      }

      final order = Order.fromMap( // Reads the order
        orderSnapshot.data()!, // The stored fields
        orderSnapshot.id, // The id of the document
      );

      _requireSeller(order); // Only the seller may do this

      if (order.status != OrderStatus.receiptUploaded) { // There must be a receipt to check
        throw Exception('There is no receipt waiting for review.'); // Stops with this error
      }

      if (!approve && (reason == null || reason.trim().isEmpty)) { // A rejection needs a reason
        throw Exception( // Stops with the error below
          'Please provide a reason for rejecting the receipt.', // Asks for the reason
        );
      }

      // When the seller approves payment, mark the listing as sold.
      if (approve) { // When the payment is accepted
        final listingReference = _listings.doc(order.listingId); // The document of the phone
        final listingSnapshot = await transaction.get(listingReference); // Loads the newest version

        if (!listingSnapshot.exists) { // When it does not exist
          throw Exception('The listing could not be found.'); // Stops with this error
        }

        if (listingSnapshot.data()?['sellerId'] != _userId) { // The phone must belong to the seller
          throw Exception('You cannot update this listing.'); // Stops with this error
        }

        if (listingSnapshot.data()?['status'] != // The phone
            ListingStatus.active.name) { // must still be for sale
          throw Exception('This listing is no longer available.'); // Stops with this error
        }

        transaction.update(listingReference, { // Marks the phone as sold
          'status': ListingStatus.sold.name, // Sets the current status
        });
      }

      transaction.update(orderReference, { // Saves the new status of the order
        'status': approve // The new status
            ? OrderStatus.paymentApproved.name // Payment approved
            : OrderStatus.paymentRejected.name, // or payment rejected
        'rejectReason': approve ? null : reason!.trim(), // Sets why it was rejected
        'updatedAt': DateTime.now().millisecondsSinceEpoch, // Sets when it was last changed
      });
    });
  }

  @override // Replaces the version from the parent class
  Future<void> confirmReceived(String orderId) async { // The buyer has received the phone
    final reference = _orders.doc(orderId); // The document of the order

    await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
      final snapshot = await transaction.get(reference); // Loads the newest version

      if (!snapshot.exists || snapshot.data() == null) { // When it does not exist
        throw Exception('Order not found.'); // Stops with this error
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id); // Reads the order

      _requireBuyer(order); // Only the buyer may do this

      if (order.status != OrderStatus.paymentApproved) { // The payment must be approved first
        throw Exception( // Stops with the error below
          'The seller must confirm your payment first.', // Tells the buyer to wait
        );
      }

      transaction.update(reference, { // Saves the change
        'status': OrderStatus.completed.name, // Sets the current status
        'updatedAt': DateTime.now().millisecondsSinceEpoch, // Sets when it was last changed
      });
    });
  }

  @override // Replaces the version from the parent class
  Future<void> cancelOrder(String orderId) async { // The buyer stops the request
    final reference = _orders.doc(orderId); // The document of the order

    await _firestore.runTransaction((transaction) async { // Does all of this at once, or nothing
      final snapshot = await transaction.get(reference); // Loads the newest version

      if (!snapshot.exists || snapshot.data() == null) { // When it does not exist
        throw Exception('Order not found.'); // Stops with this error
      }

      final order = Order.fromMap(snapshot.data()!, snapshot.id); // Reads the order

      _requireBuyer(order); // Only the buyer may do this

      if (order.status != OrderStatus.requested) { // It must still be waiting
        throw Exception('Only a pending request can be cancelled.'); // Stops with this error
      }

      transaction.update(reference, { // Saves the change
        'status': OrderStatus.cancelled.name, // Sets the current status
        'updatedAt': DateTime.now().millisecondsSinceEpoch, // Sets when it was last changed
      });
    });
  }
}
