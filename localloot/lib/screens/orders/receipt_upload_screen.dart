import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../providers/order_provider.dart';

/// Buyer uploads a screenshot or photo of the payment receipt.
class ReceiptUploadScreen extends StatefulWidget {
  final String orderId;
  const ReceiptUploadScreen({super.key, required this.orderId});

  @override
  State<ReceiptUploadScreen> createState() => _ReceiptUploadScreenState();
}

class _ReceiptUploadScreenState extends State<ReceiptUploadScreen> {
  File? _receipt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().actionError = null;
    });
  }

  Future<void> _pick(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, imageQuality: 85, maxWidth: 1800);
    if (x != null && mounted) setState(() => _receipt = File(x.path));
  }

  Future<void> _upload() async {
    final file = _receipt;
    if (file == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await context.read<OrderProvider>().uploadReceipt(widget.orderId, file);
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Receipt sent. The seller will check their account.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Upload receipt')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Payment receipt', style: AppTheme.heading(size: 22)),
              const SizedBox(height: 8),
              const Text(
                'Pay the seller directly (Easypaisa, JazzCash or bank transfer) after you have inspected the phone, then upload the receipt. '
                'Only you and the seller can see it. The seller checks their own account before confirming.',
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 18),
              Container(
                height: 260,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: _receipt == null
                    ? const Center(child: Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.muted))
                    : Image.file(_receipt!, fit: BoxFit.contain),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Gallery',
                      outlined: true,
                      icon: Icons.photo_library_outlined,
                      onPressed: () => _pick(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Camera',
                      outlined: true,
                      icon: Icons.photo_camera_outlined,
                      onPressed: () => _pick(ImageSource.camera),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (op.actionError != null) InlineMessage(text: op.actionError!),
              AppButton(
                label: 'Send receipt',
                accent: true,
                loading: op.busy,
                onPressed: _receipt == null ? null : _upload,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
