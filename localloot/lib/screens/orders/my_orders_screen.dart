import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import 'order_details_screen.dart';

enum OrderRole { buyer, seller }

/// Orders where I am the buyer. The Profile screen (partner) links here.
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: OrderListView(orders: op.buying, role: OrderRole.buyer),
    );
  }
}

/// Reusable list used by My Orders (buyer) and the Orders tab (seller).
class OrderListView extends StatelessWidget {
  final List<Order> orders;
  final OrderRole role;
  const OrderListView({super.key, required this.orders, required this.role});

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    if (op.loading && orders.isEmpty) return const ListShimmer();
    if (op.error != null && orders.isEmpty) {
      return ErrorState(message: op.error!, onRetry: op.load);
    }
    return RefreshIndicator(
      onRefresh: op.load,
      child: orders.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 60),
                EmptyState(icon: Icons.receipt_long_outlined, message: 'No orders yet.'),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => OrderTile(order: orders[i], role: role),
            ),
    );
  }
}

class OrderTile extends StatelessWidget {
  final Order order;
  final OrderRole role;
  const OrderTile({super.key, required this.order, required this.role});

  /// True when the next move belongs to me.
  bool get _myTurn {
    if (role == OrderRole.seller) {
      return order.status == OrderStatus.requested || order.status == OrderStatus.receiptUploaded;
    }
    return order.status == OrderStatus.accepted ||
        order.status == OrderStatus.paymentRejected ||
        order.status == OrderStatus.paymentApproved;
  }

  @override
  Widget build(BuildContext context) {
    final other = role == OrderRole.seller ? 'Buyer: ${order.buyerName}' : 'Seller: ${order.sellerName}';

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailsScreen(orderId: order.id)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 64,
                height: 64,
                child: order.listingPhotoUrl == null
                    ? Container(color: AppColors.forestSoft, child: const Icon(Icons.phone_android, color: AppColors.forest))
                    : Image.network(
                        order.listingPhotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: AppColors.forestSoft),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.listingTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(formatRs(order.listingPrice), style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w700)),
                  Text(other, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      StatusChip(label: order.status.label),
                      if (_myTurn)
                        const StatusChip(label: 'Your turn', background: AppColors.orange, foreground: AppColors.forest),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
