import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_shimmer.dart';
import '../../models/listing.dart';
import '../../providers/listing_provider.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/home_header.dart';
import 'widgets/listing_card.dart';

/// Home tab: header with search, brand row, price row, AI banner, phone grid.
/// The header slides away when scrolling down and returns when scrolling up.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.7,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lp = context.read<ListingProvider>();
      lp.loadFeed();
      lp.loadSaved(); // so the hearts show the right state
    });
  }

  void _change(void Function(ListingFilter f) edit) {
    final lp = context.read<ListingProvider>();
    final f = lp.filter.copy();
    edit(f);
    lp.loadFeed(newFilter: f);
  }

  Future<void> _refresh() async {
    final lp = context.read<ListingProvider>();
    await Future.wait([lp.loadFeed(), lp.loadSaved()]);
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.emerald,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.ink,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      onSelected: (_) => onTap(),
    );
  }

  Widget _chipRow(int count, Widget Function(int i) chipAt) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chipAt(i),
      ),
    );
  }

  List<Widget> _gridSlivers(ListingProvider lp) {
    final f = lp.filter;

    if (lp.feedLoading && lp.feed.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: _gridDelegate,
            delegate: SliverChildBuilderDelegate(
              (_, _) => const ShimmerBox(height: 240, radius: 16),
              childCount: 6,
            ),
          ),
        ),
      ];
    }

    if (lp.feedError != null && lp.feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(message: lp.feedError!, onRetry: lp.loadFeed),
        ),
      ];
    }

    if (lp.feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.search_off,
            message: f.hasActiveFilters
                ? 'No phones match these filters. Try widening the price or brand.'
                : 'No phones listed yet. Be the first to sell one!',
            actionLabel: f.hasActiveFilters ? 'Reset filters' : null,
            onAction: f.hasActiveFilters ? () => lp.loadFeed(newFilter: ListingFilter()) : null,
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: _gridDelegate,
          delegate: SliverChildBuilderDelegate(
            (_, i) => ListingCard(listing: lp.feed[i]),
            childCount: lp.feed.length,
          ),
        ),
      ),
      // room so the Sell button never covers the last row
      const SliverToBoxAdapter(child: SizedBox(height: 90)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final f = lp.filter;
    final topPadding = MediaQuery.of(context).padding.top;

    // Two lines of text above the search bar, so the height follows the font size.
    final textScaler = MediaQuery.textScalerOf(context);
    final headerText = textScaler.scale(19) * 1.4 + 2 + textScaler.scale(12.5) * 1.6;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              automaticallyImplyLeading: false,
              backgroundColor: AppColors.forest,
              toolbarHeight: 10 + headerText + 12 + 48 + 10,
              flexibleSpace: Padding(
                padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 10),
                child: const HomeHeader(),
              ),
            ),
            // Brand row
            SliverToBoxAdapter(
              child: _chipRow(kBrands.length + 1, (i) {
                if (i == 0) {
                  return _chip('All brands', f.brand == null, () => _change((x) => x.brand = null));
                }
                final b = kBrands[i - 1];
                return _chip(b, f.brand == b, () => _change((x) => x.brand = b));
              }),
            ),
            // Price row
            SliverToBoxAdapter(
              child: _chipRow(kPriceRanges.length, (i) {
                final r = kPriceRanges[i];
                final selected = f.minPrice == r.min && f.maxPrice == r.max;
                return _chip(r.label, selected, () {
                  _change((x) {
                    x.minPrice = r.min;
                    x.maxPrice = r.max;
                  });
                });
              }),
            ),
            const SliverToBoxAdapter(child: ActiveFilterChips()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        lp.feedLoading
                            ? 'Looking for phones...'
                            : '${lp.feed.length} ${lp.feed.length == 1 ? 'phone' : 'phones'} found',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    if (f.hasActiveFilters)
                      TextButton(
                        onPressed: () => lp.loadFeed(newFilter: ListingFilter()),
                        child: const Text('Clear', style: TextStyle(color: AppColors.forest, fontWeight: FontWeight.w600)),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => showFilterSheet(context),
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Filter'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.forest,
                        side: const BorderSide(color: AppColors.forest),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: _AiBanner()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Text('Fresh listings', style: AppTheme.heading(size: 22)),
              ),
            ),
            ..._gridSlivers(lp),
          ],
        ),
      ),
    );
  }
}

/// The one banner that sells the signature feature.
class _AiBanner extends StatelessWidget {
  const _AiBanner();

  void _explain(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI Deal Report'),
        content: const Text(
          'Open any phone and tap AI Deal Report. You will see whether the price looks fair, '
          'what to check before paying, and what is still unverified.\n\n'
          'It is a second opinion, not a guarantee. Always inspect the phone in person.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _explain(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.emerald, borderRadius: BorderRadius.circular(18)),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: -20,
                top: -20,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.analytics_outlined, color: Colors.white, size: 34),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Not sure if the price is fair?', style: AppTheme.heading(size: 17, color: Colors.white)),
                        const SizedBox(height: 3),
                        const Text(
                          'Get an AI Deal Report on any phone.',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
