/// Steps of a purchase. Money never passes through LocalLoot:
/// requested -> accepted -> (meet, inspect, pay seller directly)
/// -> receiptUploaded -> paymentApproved -> completed.
enum OrderStatus {
  requested,
  accepted,
  rejected,
  receiptUploaded,
  paymentRejected,
  paymentApproved,
  completed,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.requested:
        return 'Request sent';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.rejected:
        return 'Rejected';
      case OrderStatus.receiptUploaded:
        return 'Receipt uploaded';
      case OrderStatus.paymentRejected:
        return 'Receipt rejected';
      case OrderStatus.paymentApproved:
        return 'Payment confirmed';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class Order {
  final String id;
  final String listingId;
  final String listingTitle;
  final int listingPrice;
  final String? listingPhotoUrl;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final OrderStatus status;
  final String? receiptUrl; // private: only buyer and seller may read it
  final String? rejectReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Order({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingPrice,
    this.listingPhotoUrl,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.status,
    this.receiptUrl,
    this.rejectReason,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Still in progress (blocks deleting the listing).
  bool get isActive =>
      status != OrderStatus.rejected &&
      status != OrderStatus.completed &&
      status != OrderStatus.cancelled;

  Map<String, dynamic> toMap() => {
        'listingId': listingId,
        'listingTitle': listingTitle,
        'listingPrice': listingPrice,
        'listingPhotoUrl': listingPhotoUrl,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'status': status.name,
        'receiptUrl': receiptUrl,
        'rejectReason': rejectReason,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory Order.fromMap(Map<String, dynamic> m, String id) => Order(
        id: id,
        listingId: (m['listingId'] ?? '') as String,
        listingTitle: (m['listingTitle'] ?? '') as String,
        listingPrice: (m['listingPrice'] ?? 0) as int,
        listingPhotoUrl: m['listingPhotoUrl'] as String?,
        buyerId: (m['buyerId'] ?? '') as String,
        buyerName: (m['buyerName'] ?? '') as String,
        sellerId: (m['sellerId'] ?? '') as String,
        sellerName: (m['sellerName'] ?? '') as String,
        status: OrderStatus.values.byName((m['status'] ?? 'requested') as String),
        receiptUrl: m['receiptUrl'] as String?,
        rejectReason: m['rejectReason'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] ?? 0) as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch((m['updatedAt'] ?? 0) as int),
      );
}
