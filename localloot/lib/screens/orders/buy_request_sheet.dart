import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';

/// Opens the "Send buy request" sheet. The product page (partner) calls this
/// from its Buy request button: showBuyRequestSheet(context, listing);
Future<void> showBuyRequestSheet(BuildContext context, Listing listing) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _BuyRequestSheet(listing: listing),
  );
}

class _BuyRequestSheet extends StatelessWidget {
  final Listing listing;
  const _BuyRequestSheet({required this.listing});

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    final me = context.read<AuthProvider>().user;
    final isOwn = me != null && me.id == listing.sellerId;
    final already = op.buyerHasActiveOrderFor(listing.id);

    String? blocked;
    if (isOwn) blocked = 'This is your own listing.';
    if (already) blocked = 'You already have a request for this phone. Find it in My Orders.';

    Future<void> send() async {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final ok = await context.read<OrderProvider>().createOrder(listing);
      if (ok) {
        navigator.pop();
        messenger.showSnackBar(const SnackBar(content: Text('Request sent. Track it in My Orders.')));
      }
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send buy request', style: AppTheme.heading(size: 22)),
            const SizedBox(height: 12),
            Text(listing.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            Text(formatRs(listing.askingPrice), style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Seller: ${listing.sellerName}, ${listing.sellerCity}', style: const TextStyle(color: AppColors.muted)),
            if (listing.paymentPreferences.isNotEmpty)
              Text('Accepts: ${listing.paymentPreferences.join(', ')}', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            const Text('How it works', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              '1. The seller accepts your request.\n'
              '2. Meet in a public place and inspect the phone.\n'
              '3. Pay the seller directly and upload your receipt.\n'
              '4. The seller checks their account and confirms.\n'
              '5. You confirm you received the phone.\n\n'
              'LocalLoot never handles the money.',
              style: TextStyle(height: 1.4),
            ),
            const SizedBox(height: 16),
            if (blocked != null) InlineMessage(text: blocked, isError: false),
            if (op.actionError != null) InlineMessage(text: op.actionError!),
            AppButton(
              label: 'Send request',
              accent: true,
              loading: op.busy,
              onPressed: blocked == null ? send : null,
            ),
          ],
        ),
      ),
    );
  }
}
