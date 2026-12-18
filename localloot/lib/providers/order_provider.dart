
import 'dart:io'; // Imports files and network errors

import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import '../models/listing.dart'; // Imports the listing data model
import '../models/order.dart'; // Imports the order data model
import '../services/order_service.dart'; // Imports the order service
import '../services/service_registry.dart'; // Imports the service registry

/// Buy requests, receipts and order status for both roles.
class OrderProvider extends ChangeNotifier { // Shares the order state with the screens
  OrderService get _svc => ServiceRegistry.orders; // Shortcut to the order service

  String? _userId; // Holds the user id (text, may be empty)

  List<Order> buying = []; // Orders where the user is the buyer
  List<Order> selling = []; // Orders where the user is the seller

  bool loading = false; // Remembers "loading"; starts as no
  String? error; // Holds the error (text, may be empty)

  bool busy = false; // Remembers "busy"; starts as no
  String? actionError; // Holds the action error (text, may be empty)

  /// Seller orders waiting for a response or receipt review.
  int get sellerPendingCount => selling // How many orders wait for the seller
      .where( // Keeps only the orders that match
        (order) => // Checks each order
            order.status == OrderStatus.requested || // The order is "requested", or
            order.status == OrderStatus.receiptUploaded, // The order is "receipt uploaded"
      )
      .length; // Counts them

  Order? byId(String id) { // Finds an order by its id
    for (final order in [...buying, ...selling]) { // Looks in both lists
      if (order.id == id) return order; // Returns the matching order
    }
    return null; // Returns nothing
  }

  /// Whether someone has an unfinished order for this listing.
  bool hasActiveOrderFor(String listingId) => // Whether the seller has an open order for a phone
      selling.any((order) => order.listingId == listingId && order.isActive); // Looks for one that is still going on

  bool buyerHasActiveOrderFor(String listingId) => // Whether the buyer has an open order for a phone
      buying.any((order) => order.listingId == listingId && order.isActive); // Looks for one that is still going on

  void onUserChanged(String? id) { // Runs when someone logs in or out
    if (id == _userId) return; // Nothing to do for the same user

    _userId = id; // Remembers the new user
    buying = []; // Empties the buying
    selling = []; // Empties the selling
    error = null; // Clears the error
    actionError = null; // Clears the action error

    notifyListeners(); // Tells the screens to redraw
  }

  Future<void> _fetch() async { // Gets both order lists
    buying = await _svc.getBuyerOrders(); // Loads the orders as buyer
    selling = await _svc.getSellerOrders(); // Loads the orders as seller
  }

  Future<void> load() async { // Loads the orders and shows progress
    loading = true; // Switches on: loading
    error = null; // Clears the error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      await _fetch(); // Gets the newest orders
    } catch (e) { // If anything goes wrong
      error = errorMessage(e); // Keeps a readable error to show
    } finally { // Always runs, after success or failure
      loading = false; // Switches off: loading
      notifyListeners(); // Tells the screens to redraw
    }
  }

  Future<bool> _act(Future<void> Function() action) async { // Runs an order action and then reloads
    busy = true; // Switches on: busy
    actionError = null; // Clears the action error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      await action(); // Does the actual work
      await _fetch(); // Gets the newest orders
      return true; // Returns yes
    } catch (e) { // If anything goes wrong
      actionError = errorMessage(e); // Keeps a readable error to show
      return false; // Returns no
    } finally { // Always runs, after success or failure
      busy = false; // Switches off: busy
      notifyListeners(); // Tells the screens to redraw
    }
  }

  Future<bool> createOrder(Listing listing) { // Sends a buy request
    return _act(() async { // Runs this with error handling
      await _svc.createOrder(listing); // Asks the service to create the order
    });
  }

  Future<bool> respond(String orderId, {required bool accept}) { // The seller accepts or rejects a request
    return _act(() async { // Runs this with error handling
      await _svc.respondToRequest(orderId, accept: accept); // Saves the answer
    });
  }

  Future<bool> uploadReceipt(String orderId, File receipt) { // The buyer uploads proof of payment
    return _act(() async { // Runs this with error handling
      await _svc.uploadReceipt(orderId, receipt); // Sends the file
    });
  }

  Future<bool> reviewReceipt( // The seller checks the proof of payment
    String orderId, { // The id of the order
    required bool approve, // Takes the approve (required)
    String? reason, // Takes the reason
  }) { // Starts the function body
    return _act(() async { // Runs this with error handling
      await _svc.reviewReceipt( // Saves the seller's decision
        orderId, // Passes on the order's id
        approve: approve, // Whether it was accepted
        reason: reason, // Explanation shown if the check fails
      );
    });
  }

  Future<bool> confirmReceived(String orderId) { // The buyer confirms the phone was received
    return _act(() async { // Runs this with error handling
      await _svc.confirmReceived(orderId); // Saves that in the database
    });
  }

  Future<bool> cancel(String orderId) { // Cancels an order
    return _act(() async { // Runs this with error handling
      await _svc.cancelOrder(orderId); // Saves that in the database
    });
  }
}
