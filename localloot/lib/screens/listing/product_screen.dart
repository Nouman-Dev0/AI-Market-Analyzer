import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/heart_button.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_registry.dart';
import '../orders/buy_request_sheet.dart';
import '../report/report_screen.dart';

/// What a buyer sees after tapping a phone card.
class ProductScreen extends StatelessWidget {
  final Listing listing;
  const ProductScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user;
    final isOwn = me != null && me.id == listing.sellerId;
    final sold = listing.status == ListingStatus.sold;
    final isNew = DateTime.now().difference(listing.createdAt).inDays < 3;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone details'),
        actions: [HeartButton(listingId: listing.id)],
      ),
      body: ListView(
        children: [
          _Gallery(photos: listing.photoUrls),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatRs(listing.askingPrice), style: AppTheme.heading(size: 28)),
                const SizedBox(height: 4),
                Text(listing.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (sold) const StatusChip(label: 'Sold', background: Color(0x225B6B63), foreground: AppColors.muted),
                    if (isNew && !sold) const StatusChip(label: 'Newest', background: AppColors.orange, foreground: AppColors.forest),
                    StatusChip(label: listing.ptaStatus),
                    StatusChip(label: listing.condition),
                    StatusChip(label: listing.ageRange),
                  ],
                ),
                const SizedBox(height: 16),
                _DefectsBox(defects: listing.knownDefects),
                const SizedBox(height: 16),
                const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(listing.description, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 16),
                _DetailsCard(listing: listing),
                const SizedBox(height: 16),
                _SellerCard(
                  listing: listing,
                  showContact: !isOwn && !sold,
                ),
                const SizedBox(height: 16),
                const _SafetyCard(),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sold)
                  const Text('This phone has been sold.', style: TextStyle(color: AppColors.muted))
                else
                  Row(
                    children: [
                      if (kOrdersEnabled && !isOwn) ...[
                        Expanded(
                          child: AppButton(
                            label: 'Buy request',
                            outlined: true,
                            onPressed: () => showBuyRequestSheet(context, listing),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: 'AI Deal Report',
                          accent: true,
                          icon: Icons.analytics_outlined,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ReportScreen(listing: listing)),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                const Text(
                  'AI estimates only. Always inspect the phone in person.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatefulWidget {
  final List<String> photos;
  const _Gallery({required this.photos});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) {
      return Container(
        height: 260,
        color: AppColors.forestSoft,
        child: const Center(child: Icon(Icons.phone_android, size: 72, color: AppColors.forest)),
      );
    }
    return SizedBox(
      height: 300,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => _FullScreenGallery(photos: widget.photos, start: i)),
              ),
              child: Image.network(
                widget.photos[i],
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.forestSoft,
                  child: const Icon(Icons.broken_image_outlined, size: 48, color: AppColors.forest),
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.forest, borderRadius: BorderRadius.circular(20)),
              child: Text(
                '${_page + 1}/${widget.photos.length}',
                style: const TextStyle(color: AppColors.cream, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenGallery extends StatelessWidget {
  final List<String> photos;
  final int start;
  const _FullScreenGallery({required this.photos, required this.start});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: start),
        itemCount: photos.length,
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(child: Image.network(photos[i], fit: BoxFit.contain)),
        ),
      ),
    );
  }
}

class _DefectsBox extends StatelessWidget {
  final String defects;
  const _DefectsBox({required this.defects});

  @override
  Widget build(BuildContext context) {
    final none = defects.trim().isEmpty || defects == 'None';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: none ? AppColors.emeraldSoft : AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(none ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: AppColors.forest),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Known defects', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(none ? 'The seller says there are no known defects.' : defects),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final Listing listing;
  const _DetailsCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          _DetailRow('Brand', l.brand),
          _DetailRow('Model', l.model),
          _DetailRow('Storage', l.storage),
          _DetailRow('PTA status', l.ptaStatus),
          _DetailRow('Age', l.ageRange),
          _DetailRow('Condition', l.condition),
          _DetailRow('Payment accepted', l.paymentPreferences.join(', ')),
          const Divider(height: 24),
          _DetailRow('RAM', l.ram),
          _DetailRow('Original price', l.originalPrice == null ? null : formatRs(l.originalPrice!)),
          _DetailRow('Battery health', l.batteryHealth == null ? null : '${l.batteryHealth}%'),
          _DetailRow('In the box', l.accessories.isEmpty ? null : l.accessories.join(', ')),
          _DetailRow('Warranty', l.warranty),
          _DetailRow('Repair history', l.repairHistory),
          _DetailRow('Reason for selling', l.reasonForSelling),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String? value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final missing = value == null || value!.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 130, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(
            child: Text(
              missing ? 'Not provided' : value!,
              style: TextStyle(
                color: missing ? AppColors.muted : AppColors.ink,
                fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                fontWeight: missing ? FontWeight.w400 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerCard extends StatefulWidget {
  final Listing listing;
  final bool showContact;

  const _SellerCard({
    required this.listing,
    required this.showContact,
  });

  @override
  State<_SellerCard> createState() => _SellerCardState();
}

class _SellerCardState extends State<_SellerCard> {
  // The seller's number is never shown on screen. It is only fetched when the
  // buyer taps a button, and goes straight to the dialer or WhatsApp.
  String? _phone;
  bool _loading = false;

  Future<void> _contact(Uri Function(String phone) uri) async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String text) => messenger.showSnackBar(SnackBar(content: Text(text)));

    setState(() => _loading = true);
    try {
      final phone = _phone ??= await ServiceRegistry.contacts.sellerPhone(widget.listing.id);
      if (!mounted) return; // the buyer left while it was loading
      final opened = await launchUrl(uri(phone), mode: LaunchMode.externalApplication)
          .catchError((Object _) => false);
      if (!opened) show('Could not open that app on this phone.');
    } catch (e) {
      if (mounted) show(errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _call() => _contact((phone) => Uri(scheme: 'tel', path: phone));

  void _whatsapp() => _contact((phone) {
        final international =
            phone.startsWith('0') ? '92${phone.substring(1)}' : phone.replaceFirst('+', '');
        final text = 'Hi, is your ${widget.listing.title} still available on LocalLoot?';
        return Uri.https('wa.me', '/$international', {'text': text});
      });

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final name = listing.sellerName.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.emerald,
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(listing.sellerCity, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          if (widget.showContact) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: AppButton(label: 'Call', outlined: true, icon: Icons.call_outlined, onPressed: _loading ? null : _call)),
                const SizedBox(width: 12),
                Expanded(child: AppButton(label: 'WhatsApp', outlined: true, icon: Icons.chat_outlined, onPressed: _loading ? null : _whatsapp)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SafetyCard extends StatelessWidget {
  const _SafetyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.forestSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: AppColors.forest),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Stay safe: meet in a public place, inspect the phone in person, check the IMEI, and pay only after you are happy with it. LocalLoot supports your decision but cannot guarantee a safe deal.',
              style: TextStyle(height: 1.4, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
