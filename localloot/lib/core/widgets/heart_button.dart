import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/listing_provider.dart';
import '../app_colors.dart';

/// The save (favourite) heart. Used on phone cards, the product page and Saved.
/// onPhoto: white round button that sits on top of a photo or a light card.
/// Otherwise a plain icon for the dark green app bar.
class HeartButton extends StatelessWidget {
  final String listingId;
  final bool onPhoto;

  const HeartButton({super.key, required this.listingId, this.onPhoto = false});

  Future<void> _toggle(BuildContext context) async {
    final lp = context.read<ListingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await lp.toggleSaved(listingId);
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(lp.actionError ?? 'Could not update Saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.select<ListingProvider, bool>((p) => p.isSaved(listingId));
    final icon = Icon(
      saved ? Icons.favorite : Icons.favorite_border,
      size: 22,
      color: onPhoto
          ? (saved ? AppColors.danger : AppColors.forest)
          : (saved ? AppColors.orange : AppColors.cream),
    );

    if (onPhoto) {
      return Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _toggle(context),
          child: Padding(padding: const EdgeInsets.all(7), child: icon),
        ),
      );
    }
    return IconButton(onPressed: () => _toggle(context), icon: icon, tooltip: saved ? 'Remove from Saved' : 'Save');
  }
}
