/// Steps of a purchase. Money never passes through LocalLoot:
/// requested -> accepted -> (meet, inspect, pay seller directly)
/// -> receiptUploaded -> paymentApproved -> completed.
enum OrderStatus { // The possible values of order status
  requested, // The buyer asked to buy
  accepted, // The seller said yes
  rejected, // The seller said no
  receiptUploaded, // The buyer uploaded proof of payment
  paymentRejected, // The seller did not accept the proof
  paymentApproved, // The seller confirmed the payment
  completed, // The buyer received the phone
  cancelled, // The order was stopped
}

extension OrderStatusX on OrderStatus { // Adds a readable name to each status
  String get label { // The name shown to the user
    switch (this) { // Checks which value this is
      case OrderStatus.requested: // When it is "requested"
        return 'Request sent'; // Name of the "requested" status
      case OrderStatus.accepted: // When it is "accepted"
        return 'Accepted'; // Name of the "accepted" status
      case OrderStatus.rejected: // When it is "rejected"
        return 'Rejected'; // Name of the "rejected" status
      case OrderStatus.receiptUploaded: // When it is "receipt uploaded"
        return 'Receipt uploaded'; // Name of the "receipt uploaded" status
      case OrderStatus.paymentRejected: // When it is "payment rejected"
        return 'Receipt rejected'; // Name of the "payment rejected" status
      case OrderStatus.paymentApproved: // When it is "payment approved"
        return 'Payment confirmed'; // Name of the "payment approved" status
      case OrderStatus.completed: // When it is "completed"
        return 'Completed'; // Name of the "completed" status
      case OrderStatus.cancelled: // When it is "cancelled"
        return 'Cancelled'; // Name of the "cancelled" status
    }
  }
}

class Order { // Defines the type "order"
  final String id; // Holds the unique id (text)
  final String listingId; // Holds the listing's id (text)
  final String listingTitle; // Holds the listing's title (text)
  final int listingPrice; // Holds the listing's price (whole number)
  final String? listingPhotoUrl; // Holds the listing's photo link (text, may be empty)
  final String buyerId; // Holds the buyer's user id (text)
  final String buyerName; // Holds the buyer's name (text)
  final String sellerId; // Holds the seller's user id (text)
  final String sellerName; // Holds the seller's name (text)
  final OrderStatus status; // Holds the current status
  final String? receiptUrl; // private: only buyer and seller may read it
  final String? rejectReason; // Holds why it was rejected (text, may be empty)
  final DateTime createdAt; // Holds when it was created (date)
  final DateTime updatedAt; // Holds when it was last changed (date)

  const Order({ // Constructor; its values are listed below
    required this.id, // The unique id (required)
    required this.listingId, // The listing's id (required)
    required this.listingTitle, // The listing's title (required)
    required this.listingPrice, // The listing's price (required)
    this.listingPhotoUrl, // The listing's photo link (optional)
    required this.buyerId, // The buyer's user id (required)
    required this.buyerName, // The buyer's name (required)
    required this.sellerId, // The seller's user id (required)
    required this.sellerName, // The seller's name (required)
    required this.status, // The current status (required)
    this.receiptUrl, // The link to the payment receipt (optional)
    this.rejectReason, // Why it was rejected (optional)
    required this.createdAt, // When it was created (required)
    required this.updatedAt, // When it was last changed (required)
  });

  /// Still in progress (blocks deleting the listing).
  bool get isActive => // Whether the order is still going on
      status != OrderStatus.rejected && // The order is not "rejected", and
      status != OrderStatus.completed && // The order is not "completed", and
      status != OrderStatus.cancelled; // The order is not "cancelled"

  Map<String, dynamic> toMap() => { // Turns the user into data for the database
        'listingId': listingId, // Passes on the listing's id
        'listingTitle': listingTitle, // Passes on the listing's title
        'listingPrice': listingPrice, // Passes on the listing's price
        'listingPhotoUrl': listingPhotoUrl, // Passes on the listing's photo link
        'buyerId': buyerId, // Passes on the buyer's user id
        'buyerName': buyerName, // Passes on the buyer's name
        'sellerId': sellerId, // Passes on the seller's user id
        'sellerName': sellerName, // Passes on the seller's name
        'status': status.name, // Sets the current status
        'receiptUrl': receiptUrl, // Passes on the link to the payment receipt
        'rejectReason': rejectReason, // Passes on why it was rejected
        'createdAt': createdAt.millisecondsSinceEpoch, // Sets when it was created
        'updatedAt': updatedAt.millisecondsSinceEpoch, // Sets when it was last changed
      };

  factory Order.fromMap(Map<String, dynamic> m, String id) => Order( // Builds an order from database data
        id: id, // Passes on the unique id
        listingId: (m['listingId'] ?? '') as String, // Sets the listing's id
        listingTitle: (m['listingTitle'] ?? '') as String, // Sets the listing's title
        listingPrice: (m['listingPrice'] ?? 0) as int, // Sets the listing's price
        listingPhotoUrl: m['listingPhotoUrl'] as String?, // Sets the listing's photo link
        buyerId: (m['buyerId'] ?? '') as String, // Sets the buyer's user id
        buyerName: (m['buyerName'] ?? '') as String, // Sets the buyer's name
        sellerId: (m['sellerId'] ?? '') as String, // Sets the seller's user id
        sellerName: (m['sellerName'] ?? '') as String, // Sets the seller's name
        status: OrderStatus.values.byName((m['status'] ?? 'requested') as String), // Sets the current status
        receiptUrl: m['receiptUrl'] as String?, // Sets the link to the payment receipt
        rejectReason: m['rejectReason'] as String?, // Sets why it was rejected
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] ?? 0) as int), // Sets when it was created
        updatedAt: DateTime.fromMillisecondsSinceEpoch((m['updatedAt'] ?? 0) as int), // Sets when it was last changed
      );
}
