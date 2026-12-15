import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/listing.dart';
import '../../providers/listing_provider.dart';
import '../../providers/order_provider.dart';
import '../orders/my_orders_screen.dart';
import 'sell_form_screen.dart';

/// The seller's space: Active and Sold tabs, and Orders when enabled.
class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ListingProvider>().loadMyListings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final pending = context.watch<OrderProvider>().sellerPendingCount;
    final active = lp.myListings.where((l) => l.status == ListingStatus.active).toList();
    final sold = lp.myListings.where((l) => l.status == ListingStatus.sold).toList();

    return DefaultTabController(
      length: kOrdersEnabled ? 3 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Listings'),
          bottom: TabBar(
            labelColor: AppColors.cream,
            unselectedLabelColor: const Color(0xB3F4EBD6),
            indicatorColor: AppColors.orange,
            tabs: [
              const Tab(text: 'Active'),
              const Tab(text: 'Sold'),
              if (kOrdersEnabled)
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Orders'),
                      if (pending > 0) ...[
                        const SizedBox(width: 6),
                        Badge(label: Text('$pending')),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(
              context,
              lp,
              active,
              isActiveTab: true,
              emptyMessage: 'Your first listing takes 2 minutes.',
              showSellButton: true,
            ),
            _buildList(
              context,
              lp,
              sold,
              isActiveTab: false,
              emptyMessage: 'Sold phones will show up here.',
            ),
            if (kOrdersEnabled) const _SellerOrdersTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    ListingProvider lp,
    List<Listing> items, {
    required bool isActiveTab,
    required String emptyMessage,
    bool showSellButton = false,
  }) {
    if (lp.myLoading && lp.myListings.isEmpty) return const ListShimmer();
    if (lp.myError != null && lp.myListings.isEmpty) {
      return ErrorState(message: lp.myError!, onRetry: lp.loadMyListings);
    }
    return RefreshIndicator(
      onRefresh: lp.loadMyListings,
      child: items.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyState(
                  icon: Icons.sell_outlined,
                  message: emptyMessage,
                  actionLabel: showSellButton ? 'Sell a phone' : null,
                  onAction: showSellButton
                      ? () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SellFormScreen()),
                          )
                      : null,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _ListingCard(listing: items[i], canManage: isActiveTab),
            ),
    );
  }
}

class _SellerOrdersTab extends StatelessWidget {
  const _SellerOrdersTab();

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    return OrderListView(orders: op.selling, role: OrderRole.seller);
  }
}

class _ListingCard extends StatelessWidget {
  final Listing listing;
  final bool canManage;
  const _ListingCard({required this.listing, required this.canManage});

  Future<bool> _confirm(BuildContext context, String title, String body, String yes) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _onMenu(BuildContext context, String action) async {
    final lp = context.read<ListingProvider>();
    final op = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (action == 'edit') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SellFormScreen(existing: listing)),
      );
      return;
    }

    if (action == 'sold') {
      final yes = await _confirm(context, 'Mark as sold?', 'It will leave the feed and move to your Sold tab.', 'Mark as sold');
      if (!yes) return;
      final ok = await lp.markAsSold(listing.id);
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'Marked as sold.' : (lp.actionError ?? 'Something went wrong.'))));
      return;
    }

    if (action == 'delete') {
      if (op.hasActiveOrderFor(listing.id)) {
        messenger.showSnackBar(const SnackBar(content: Text('Finish or reject the open order for this phone first.')));
        return;
      }
      if (!context.mounted) return;
      final yes = await _confirm(context, 'Delete listing?', 'This cannot be undone.', 'Delete');
      if (!yes) return;
      final ok = await lp.deleteListing(listing.id);
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'Listing deleted.' : (lp.actionError ?? 'Something went wrong.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasOrder = context.watch<OrderProvider>().hasActiveOrderFor(listing.id);
    final sold = listing.status == ListingStatus.sold;

    Widget statusChip;
    if (sold) {
      statusChip = const StatusChip(label: 'Sold', background: Color(0x225B6B63), foreground: AppColors.muted);
    } else if (hasOrder) {
      statusChip = const StatusChip(label: 'Pending order', background: AppColors.orangeSoft, foreground: AppColors.ink);
    } else {
      statusChip = const StatusChip(label: 'Active');
    }

    return Container(
      padding: const EdgeInsets.all(10),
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
              width: 80,
              height: 80,
              child: listing.photoUrls.isEmpty
                  ? Container(color: AppColors.forestSoft, child: const Icon(Icons.phone_android, color: AppColors.forest))
                  : Image.network(
                      listing.photoUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.forestSoft,
                        child: const Icon(Icons.broken_image_outlined, color: AppColors.forest),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(listing.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(formatRs(listing.askingPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.forest)),
                const SizedBox(height: 6),
                statusChip,
              ],
            ),
          ),
          if (canManage)
            PopupMenuButton<String>(
              onSelected: (a) => _onMenu(context, a),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'sold', child: Text('Mark as sold')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
    );
  }
}
