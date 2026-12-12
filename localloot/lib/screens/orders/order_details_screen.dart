import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import 'receipt_upload_screen.dart';

/// One order: the status steps, the receipt, and the buttons that fit
/// whose turn it is (buyer or seller).
class OrderDetailsScreen extends StatelessWidget {
  final String orderId;
  const OrderDetailsScreen({super.key, required this.orderId});

  static const _steps = [
    'Request sent',
    'Seller accepted',
    'Receipt uploaded',
    'Payment confirmed by seller',
    'Phone received',
  ];

  /// How many steps are finished (0 to 5).
  int _doneSteps(OrderStatus s) {
    switch (s) {
      case OrderStatus.requested:
        return 1;
      case OrderStatus.accepted:
      case OrderStatus.paymentRejected:
        return 2;
      case OrderStatus.receiptUploaded:
        return 3;
      case OrderStatus.paymentApproved:
        return 4;
      case OrderStatus.completed:
        return 5;
      case OrderStatus.rejected:
      case OrderStatus.cancelled:
        return 0;
    }
  }

  Future<void> _run(BuildContext context, Future<bool> Function() action, String okMessage) async {
    final op = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await action();
    messenger.showSnackBar(SnackBar(content: Text(ok ? okMessage : (op.actionError ?? 'Something went wrong.'))));
  }

  Future<bool> _confirm(BuildContext context, String title, String body, String yes) async {
    final r = await showDialog<bool>(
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
    return r == true;
  }

  Future<String?> _askReason(BuildContext context, String title, String hint) async {
    final controller = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, maxLines: 2, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    controller.dispose();
    return (r == null || r.isEmpty) ? null : r;
  }

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    final me = context.watch<AuthProvider>().user;
    final order = op.byId(orderId);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: const EmptyState(icon: Icons.search_off, message: 'This order could not be found.'),
      );
    }

    final isBuyer = me != null && me.id == order.buyerId;
    final done = _doneSteps(order.status);
    final closed = order.status == OrderStatus.rejected || order.status == OrderStatus.cancelled;

    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(order.listingTitle, style: AppTheme.heading(size: 22)),
            const SizedBox(height: 4),
            Text(formatRs(order.listingPrice), style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w700, fontSize: 17)),
            const SizedBox(height: 4),
            Text(
              isBuyer ? 'Seller: ${order.sellerName}' : 'Buyer: ${order.buyerName}',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            if (closed)
              InlineMessage(
                text: order.status == OrderStatus.rejected
                    ? 'The seller rejected this request.'
                    : 'This request was cancelled.',
                isError: false,
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              i < done
                                  ? Icons.check_circle
                                  : (i == done ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                              color: i < done
                                  ? AppColors.emerald
                                  : (i == done ? AppColors.orange : AppColors.muted),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _steps[i],
                                style: TextStyle(
                                  fontWeight: i == done ? FontWeight.w700 : FontWeight.w400,
                                  color: i <= done ? AppColors.ink : AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (order.receiptUrl != null) ...[
              const SizedBox(height: 18),
              const Text('Receipt', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  order.receiptUrl!,
                  height: 260,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 80,
                    child: Center(child: Text('Receipt could not be loaded.')),
                  ),
                ),
              ),
            ],
            if (order.status == OrderStatus.paymentRejected && order.rejectReason != null) ...[
              const SizedBox(height: 14),
              InlineMessage(text: 'The seller rejected the receipt: ${order.rejectReason}'),
            ],
            const SizedBox(height: 20),
            if (op.actionError != null) InlineMessage(text: op.actionError!),
            ..._actions(context, op, order, isBuyer),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, OrderProvider op, Order order, bool isBuyer) {
    const gap = SizedBox(height: 12);
    Widget note(String text) =>
        Text(text, style: const TextStyle(color: AppColors.muted, height: 1.4));

    if (isBuyer) {
      switch (order.status) {
        case OrderStatus.requested:
          return [
            note('Waiting for the seller to accept your request.'),
            gap,
            AppButton(
              label: 'Cancel request',
              outlined: true,
              onPressed: op.busy
                  ? null
                  : () async {
                      final yes = await _confirm(context, 'Cancel request?', 'The seller will no longer see it.', 'Cancel request');
                      if (!yes || !context.mounted) return;
                      await _run(context, () => op.cancel(order.id), 'Request cancelled.');
                    },
            ),
          ];
        case OrderStatus.accepted:
        case OrderStatus.paymentRejected:
          return [
            note('Meet the seller, inspect the phone, then pay them directly and upload your receipt.'),
            gap,
            AppButton(
              label: order.status == OrderStatus.paymentRejected ? 'Upload a new receipt' : 'Upload receipt',
              accent: true,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ReceiptUploadScreen(orderId: order.id)),
              ),
            ),
          ];
        case OrderStatus.receiptUploaded:
          return [note('Waiting for the seller to check their account and confirm your payment.')];
        case OrderStatus.paymentApproved:
          return [
            note('The seller confirmed your payment. Tap below once you have the phone in your hands.'),
            gap,
            AppButton(
              label: 'I received the phone',
              accent: true,
              loading: op.busy,
              onPressed: () async {
                final yes = await _confirm(context, 'Received the phone?', 'This completes the order.', 'Yes, received');
                if (!yes || !context.mounted) return;
                await _run(context, () => op.confirmReceived(order.id), 'Order completed.');
              },
            ),
          ];
        case OrderStatus.completed:
          return [note('This order is complete. Enjoy your phone!')];
        case OrderStatus.rejected:
        case OrderStatus.cancelled:
          return [];
      }
    }

    // Seller
    switch (order.status) {
      case OrderStatus.requested:
        return [
          note('A buyer wants this phone. Accept to arrange a meeting.'),
          gap,
          AppButton(
            label: 'Accept request',
            accent: true,
            loading: op.busy,
            onPressed: () => _run(context, () => op.respond(order.id, accept: true), 'Request accepted.'),
          ),
          gap,
          AppButton(
            label: 'Reject request',
            outlined: true,
            onPressed: op.busy
                ? null
                : () async {
                    final yes = await _confirm(context, 'Reject request?', 'The buyer will be told.', 'Reject');
                    if (!yes || !context.mounted) return;
                    await _run(context, () => op.respond(order.id, accept: false), 'Request rejected.');
                  },
          ),
        ];
      case OrderStatus.accepted:
        return [note('Waiting for the buyer to inspect the phone, pay and upload the receipt.')];
      case OrderStatus.receiptUploaded:
        return [
          note('Check your Easypaisa, JazzCash or bank account. Only approve if the money has really arrived.'),
          gap,
          AppButton(
            label: 'Approve payment',
            accent: true,
            loading: op.busy,
            onPressed: () => _run(context, () => op.reviewReceipt(order.id, approve: true), 'Payment confirmed.'),
          ),
          gap,
          AppButton(
            label: 'Reject receipt',
            outlined: true,
            onPressed: op.busy
                ? null
                : () async {
                    final reason = await _askReason(context, 'Why reject the receipt?', 'e.g. money has not arrived');
                    if (reason == null || !context.mounted) return;
                    await _run(context, () => op.reviewReceipt(order.id, approve: false, reason: reason), 'Receipt rejected.');
                  },
          ),
        ];
      case OrderStatus.paymentRejected:
        return [note('You rejected the receipt. Waiting for the buyer to upload a new one.')];
      case OrderStatus.paymentApproved:
        return [note('Hand the phone over. The order completes when the buyer confirms they received it.')];
      case OrderStatus.completed:
        return [note('This order is complete. The listing is marked as sold.')];
      case OrderStatus.rejected:
      case OrderStatus.cancelled:
        return [];
    }
  }
}
