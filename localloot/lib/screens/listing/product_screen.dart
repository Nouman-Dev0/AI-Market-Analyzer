
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/heart_button.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../services/service_registry.dart';
import '../orders/buy_request_sheet.dart';
import '../report/report_screen.dart';

/// Product details screen shown after tapping a listing.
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Product details',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: HeartButton(listingId: listing.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          _Gallery(photos: listing.photoUrls),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        formatRs(listing.askingPrice),
                        style: AppTheme.heading(size: 29).copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (sold)
                      const StatusChip(
                        label: 'Sold',
                        background: AppColors.mutedSoft,
                        foreground: AppColors.textMuted,
                      )
                    else if (isNew)
                      const StatusChip(
                        label: 'NEW',
                        background: AppColors.accent,
                        foreground: AppColors.onAccent,
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  listing.title,
                  style: const TextStyle(
                    fontSize: 21,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusChip(
                      label: listing.ptaStatus,
                      background: AppColors.raised,
                      foreground: AppColors.text,
                    ),
                    StatusChip(
                      label: listing.condition,
                      background: AppColors.primarySoft,
                      foreground: AppColors.text,
                    ),
                    StatusChip(
                      label: listing.ageRange,
                      background: AppColors.accentSoft,
                      foreground: AppColors.text,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _DefectsBox(defects: listing.knownDefects),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Description',
                  subtitle: 'About this phone',
                  icon: Icons.description_outlined,
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  child: Text(
                    listing.description.trim().isEmpty
                        ? 'No description provided by the seller.'
                        : listing.description,
                    style: const TextStyle(
                      color: AppColors.text,
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Phone specifications',
                  subtitle: 'Important product information',
                  icon: Icons.phone_android,
                ),
                const SizedBox(height: 10),
                _DetailsCard(listing: listing),
                const SizedBox(height: 22),
                const _SectionHeading(
                  title: 'Seller information',
                  subtitle: 'Get in touch with the seller',
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 10),
                _SellerCard(
                  listing: listing,
                  showContact: !isOwn && !sold,
                ),
                const SizedBox(height: 22),
                const _SafetyCard(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border(
            top: BorderSide(
              color: AppColors.line.withValues(alpha: 0.8),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sold)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'This phone has been sold.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      if (kOrdersEnabled && !isOwn) ...[
                        Expanded(
                          child: AppButton(
                            label: 'Buy request',
                            outlined: true,
                            onPressed: () =>
                                showBuyRequestSheet(context, listing),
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
                            MaterialPageRoute(
                              builder: (_) => ReportScreen(listing: listing),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                const Text(
                  'AI estimates only. Always inspect the phone in person.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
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
        height: 280,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.raised,
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Center(
          child: Icon(
            Icons.phone_android,
            size: 80,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 300,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          PageView.builder(
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _FullScreenGallery(
                      photos: widget.photos,
                      start: i,
                    ),
                  ),
                ),
                child: Image.network(
                  widget.photos[i],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                '${_page + 1} / ${widget.photos.length}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (widget.photos.length > 1)
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swipe,
                      color: AppColors.text,
                      size: 14,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Swipe photos',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 11,
                      ),
                    ),
                  ],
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

  const _FullScreenGallery({
    required this.photos,
    required this.start,
  });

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
          child: Center(
            child: Image.network(
              photos[i],
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _DefectsBox extends StatelessWidget {
  final String defects;

  const _DefectsBox({required this.defects});

  @override
  Widget build(BuildContext context) {
    final none =
        defects.trim().isEmpty || defects.trim().toLowerCase() == 'none';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: none ? AppColors.primarySoft : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: none
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              none
                  ? Icons.verified_outlined
                  : Icons.warning_amber_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  none ? 'No known defects' : 'Known defects',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  none
                      ? 'The seller says there are no known defects.'
                      : defects,
                  style: const TextStyle(
                    height: 1.4,
                    fontSize: 13,
                    color: AppColors.text,
                  ),
                ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: AppColors.line),
          ),
          _DetailRow('RAM', l.ram),
          _DetailRow(
            'Original price',
            l.originalPrice == null ? null : formatRs(l.originalPrice!),
          ),
          _DetailRow(
            'Battery health',
            l.batteryHealth == null ? null : '${l.batteryHealth}%',
          ),
          _DetailRow(
            'In the box',
            l.accessories.isEmpty ? null : l.accessories.join(', '),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              missing ? 'Not provided' : value!,
              style: TextStyle(
                color: missing ? AppColors.textMuted : AppColors.text,
                fontSize: 13,
                fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                fontWeight: missing ? FontWeight.w400 : FontWeight.w600,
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
  // The seller's number is fetched only when the buyer taps a contact button.
  String? _phone;
  bool _loading = false;

  Future<void> _contact(Uri Function(String phone) uri) async {
    final messenger = ScaffoldMessenger.of(context);

    void show(String text) {
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }

    setState(() => _loading = true);

    try {
      final phone = _phone ??=
          await ServiceRegistry.contacts.sellerPhone(widget.listing.id);

      if (!mounted) return;

      final opened = await launchUrl(
        uri(phone),
        mode: LaunchMode.externalApplication,
      ).catchError((Object _) => false);

      if (!opened) {
        show('Could not open that app on this phone.');
      }
    } catch (e) {
      if (mounted) {
        show(errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _call() {
    _contact((phone) => Uri(scheme: 'tel', path: phone));
  }

  void _whatsapp() {
    _contact((phone) {
      final international = phone.startsWith('0')
          ? '92${phone.substring(1)}'
          : phone.replaceFirst('+', '');

      final text =
          'Hi, is your ${widget.listing.title} still available on LocalLoot?';

      return Uri.https('wa.me', '/$international', {'text': text});
    });
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final name = listing.sellerName.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Center(
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'LocalLoot seller' : name,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.textMuted,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            listing.sellerCity,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.primary,
                size: 21,
              ),
            ],
          ),
          if (widget.showContact) ...[
            const SizedBox(height: 12),
            const Divider(color: AppColors.line),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Call',
                    outlined: true,
                    icon: Icons.call_outlined,
                    onPressed: _loading ? null : _call,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: 'WhatsApp',
                    outlined: true,
                    icon: Icons.chat_outlined,
                    onPressed: _loading ? null : _whatsapp,
                  ),
                ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.line,
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: AppColors.primary,
            size: 25,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stay safe while buying',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Meet in a public place, inspect the phone in person, check the IMEI, and pay only after you are happy with it. LocalLoot supports your decision but cannot guarantee a safe deal.',
                  style: TextStyle(
                    color: AppColors.text,
                    height: 1.5,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const StatusChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
