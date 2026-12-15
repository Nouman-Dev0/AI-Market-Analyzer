
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../models/listing.dart';

/// Step 3 of 3: photos, a preview of the card, and the AI notice.
class SellStepPhotos extends StatelessWidget {
  final ListingDraft draft;
  final VoidCallback onChanged;

  const SellStepPhotos({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  Future<void> _addPhotos(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picker = ImagePicker();
    final room = kMaxPhotos - draft.photoCount;

    if (room <= 0) return;

    if (source == ImageSource.camera) {
      final x = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (x != null) {
        draft.newPhotos.add(x);
      }
    } else {
      final picked = await picker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1600,
      );

      for (final x in picked.take(room)) {
        draft.newPhotos.add(x);
      }
    }

    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (var i = 0; i < draft.existingPhotoUrls.length; i++)
        _PhotoTile(
          image: Image.network(
            draft.existingPhotoUrls[i],
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.broken_image_outlined);
            },
          ),
          onRemove: () {
            draft.existingPhotoUrls.removeAt(i);
            onChanged();
          },
        ),

      for (var i = 0; i < draft.newPhotos.length; i++)
        _PhotoTile(
          image: Image.file(
            File(draft.newPhotos[i].path),
            fit: BoxFit.cover,
          ),
          onRemove: () {
            draft.newPhotos.removeAt(i);
            onChanged();
          },
        ),

      if (draft.photoCount < kMaxPhotos)
        InkWell(
          onTap: () => _addPhotos(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.emerald,
                width: 1.5,
              ),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  color: AppColors.emerald,
                ),
                SizedBox(height: 4),
                Text(
                  'Add',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Photos',
          style: AppTheme.heading(size: 22),
        ),
        const SizedBox(height: 4),
        Text(
          'Add $kMinPhotos to $kMaxPhotos photos '
          '(${draft.photoCount} added): front, back, screen turned on, '
          'and any damage.',
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: tiles,
        ),
        const SizedBox(height: 22),
        Text(
          'Preview',
          style: AppTheme.heading(size: 18),
        ),
        const SizedBox(height: 8),
        _PreviewCard(draft: draft),
        const SizedBox(height: 16),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.emerald,
          value: draft.aiConsent,
          onChanged: (v) {
            draft.aiConsent = v ?? false;
            onChanged();
          },
          title: const Text(
            'I confirm the photos and details are accurate. '
            'They may be analysed by an AI service to create a Deal Report.',
            style: TextStyle(fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final Widget image;
  final VoidCallback onRemove;

  const _PhotoTile({
    required this.image,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: image,
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: AppColors.forest,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                size: 16,
                color: AppColors.cream,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// How the listing will look in the Home grid.
class _PreviewCard extends StatelessWidget {
  final ListingDraft draft;

  const _PreviewCard({required this.draft});

  @override
  Widget build(BuildContext context) {
    Widget photo = Container(
      height: 150,
      color: AppColors.forestSoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.phone_android,
        size: 48,
        color: AppColors.forest,
      ),
    );

    if (draft.newPhotos.isNotEmpty) {
      photo = SizedBox(
        height: 150,
        width: double.infinity,
        child: Image.file(
          File(draft.newPhotos.first.path),
          fit: BoxFit.cover,
        ),
      );
    } else if (draft.existingPhotoUrls.isNotEmpty) {
      photo = SizedBox(
        height: 150,
        width: double.infinity,
        child: Image.network(
          draft.existingPhotoUrls.first,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.broken_image_outlined);
          },
        ),
      );
    }

    final name = '${draft.brand} ${draft.model} ${draft.storage}'.trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          photo,
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.askingPrice == null
                      ? 'Rs. -'
                      : formatRs(draft.askingPrice!),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(name.isEmpty ? 'Your phone' : name),
                const SizedBox(height: 2),
                Text(
                  [
                    draft.condition,
                    draft.ageRange,
                  ].where((s) => s.isNotEmpty).join(' - '),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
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
