import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/heart_button.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/listing.dart';
import '../../providers/listing_provider.dart';
import '../listing/product_screen.dart' hide StatusChip;
import '../orders/buy_request_sheet.dart';
import 'compare_screen.dart';

/// Saved tab: phones the user hearted. "Compare" lets them tick 2 or 3
/// phones and see them side by side.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  bool _selecting = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ListingProvider>().loadSaved();
    });
  }

  void _toggleSelecting() {
    setState(() {
      _selecting = !_selecting;
      _selected.clear();
    });
  }

  void _tap(Listing l) {
    if (!_selecting) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(listing: l)));
      return;
    }
    setState(() {
      if (_selected.contains(l.id)) {
        _selected.remove(l.id);
      } else if (_selected.length >= 3) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You can compare up to 3 phones.')));
      } else {
        _selected.add(l.id);
      }
    });
  }

  void _compare(List<Listing> saved) {
    final picked = saved.where((l) => _selected.contains(l.id)).toList();
    Navigator.push(context, MaterialPageRoute(builder: (_) => CompareScreen(listings: picked)));
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final saved = lp.saved;

    Widget body;
    if (lp.savedLoading && saved.isEmpty) {
      body = const ListShimmer();
    } else if (lp.savedError != null && saved.isEmpty) {
      body = ErrorState(message: lp.savedError!, onRetry: lp.loadSaved);
    } else {
      body = RefreshIndicator(
        onRefresh: lp.loadSaved,
        child: saved.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(icon: Icons.favorite_border, message: 'Tap the heart on any phone to save it here.'),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: saved.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _SavedCard(
                  listing: saved[i],
                  selecting: _selecting,
                  selected: _selected.contains(saved[i].id),
                  onTap: () => _tap(saved[i]),
                ),
              ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_selecting ? 'Pick 2 or 3 phones' : 'Saved'),
        actions: [
          if (saved.length >= 2)
            TextButton(
              onPressed: _toggleSelecting,
              child: Text(
                _selecting ? 'Cancel' : 'Compare',
                style: const TextStyle(color: AppColors.cream, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: body,
      bottomNavigationBar: _selecting
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: AppButton(
                  label: 'Compare ${_selected.length} phones',
                  accent: true,
                  onPressed: _selected.length >= 2 ? () => _compare(saved) : null,
                ),
              ),
            )
          : null,
    );
  }
}

class _SavedCard extends StatelessWidget {
  final Listing listing;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;

  const _SavedCard({
    required this.listing,
    required this.selecting,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gone = listing.status == ListingStatus.sold;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Opacity(
        opacity: gone ? 0.6 : 1,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.emerald : AppColors.line, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              if (selecting)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    selected ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: selected ? AppColors.emerald : AppColors.muted,
                  ),
                ),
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
                          errorBuilder: (_, _, _) => Container(color: AppColors.forestSoft),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(formatRs(listing.askingPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.forest)),
                    const SizedBox(height: 4),
                    if (gone)
                      const StatusChip(label: 'No longer available', background: Color(0x225B6B63), foreground: AppColors.muted)
                    else if (kOrdersEnabled && !selecting)
                      TextButton(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        onPressed: () => showBuyRequestSheet(context, listing),
                        child: const Text('Buy request', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              if (!selecting) HeartButton(listingId: listing.id, onPhoto: true),
            ],
          ),
        ),
      ),
    );
  }
}
