import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/heart_button.dart';
import '../../../models/listing.dart';
import '../../listing/product_screen.dart';

/// One phone in the Home grid: photo, heart, "Newest" ribbon, price, name
/// and the round arrow that opens the product page.
class ListingCard extends StatelessWidget {
  final Listing listing;
  const ListingCard({super.key, required this.listing});

  bool get _isNew => DateTime.now().difference(listing.createdAt).inDays < 3;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductScreen(listing: listing)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  listing.photoUrls.isEmpty
                      ? Container(color: AppColors.forestSoft, child: const Icon(Icons.phone_android, size: 48, color: AppColors.forest))
                      : Image.network(
                          listing.photoUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.forestSoft,
                            child: const Icon(Icons.broken_image_outlined, color: AppColors.forest),
                          ),
                        ),
                  if (_isNew)
                    Positioned(
                      left: 0,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(8)),
                        ),
                        child: const Text('Newest', style: TextStyle(color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  Positioned(top: 8, right: 8, child: HeartButton(listingId: listing.id, onPhoto: true)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatRs(listing.askingPrice), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        Text('${listing.condition} - ${listing.sellerCity}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.forest),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
