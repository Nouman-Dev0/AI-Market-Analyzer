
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _gridDelegate =
      SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 14,
    crossAxisSpacing: 12,
    childAspectRatio: 0.70,
  );

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final lp = context.read<ListingProvider>();
      lp.loadFeed();
      lp.loadSaved();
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

    await Future.wait([
      lp.loadFeed(),
      lp.loadSaved(),
    ]);
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.heading(
              size: 19,
              color: AppColors.text,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chipRow(
    int count,
    Widget Function(int index) chipAt,
  ) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        itemCount: count,
        separatorBuilder: (_, _) =>
            const SizedBox(width: 9),
        itemBuilder: (_, index) => chipAt(index),
      ),
    );
  }

  Widget _brandChip(
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.card,
      side: BorderSide(
        color: selected
            ? AppColors.primary
            : AppColors.line,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      labelStyle: TextStyle(
        color: selected
            ? AppColors.onPrimary
            : AppColors.text,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      onSelected: (_) => onTap(),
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
              (_, _) => const ShimmerBox(
                height: 240,
                radius: 18,
              ),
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
          child: ErrorState(
            message: lp.feedError!,
            onRetry: lp.loadFeed,
          ),
        ),
      ];
    }

    if (lp.feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.search_off_rounded,
            message: f.hasActiveFilters
                ? 'No phones match these filters. Try changing your search.'
                : 'No phones listed yet. Be the first to sell one!',
            actionLabel:
                f.hasActiveFilters ? 'Reset filters' : null,
            onAction: f.hasActiveFilters
                ? () => lp.loadFeed(
                      newFilter: ListingFilter(),
                    )
                : null,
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
            (_, index) => ListingCard(
              listing: lp.feed[index],
            ),
            childCount: lp.feed.length,
          ),
        ),
      ),
      const SliverToBoxAdapter(
        child: SizedBox(height: 100),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final f = lp.filter;
    final topPadding = MediaQuery.of(context).padding.top;

    final textScaler = MediaQuery.textScalerOf(context);
    final headerText =
        textScaler.scale(19) * 1.4 +
        2 +
        textScaler.scale(12.5) * 1.6;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              automaticallyImplyLeading: false,
              elevation: 0,
              backgroundColor: AppColors.card,
              toolbarHeight:
                  10 + headerText + 12 + 48 + 10,
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.card,
                      AppColors.raised,
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    topPadding + 10,
                    16,
                    10,
                  ),
                  child: const HomeHeader(),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionTitle(
                'Explore brands',
                subtitle: 'Find your favourite phone brand',
              ),
            ),

            SliverToBoxAdapter(
              child: _chipRow(
                kBrands.length + 1,
                (i) {
                  if (i == 0) {
                    return _brandChip(
                      'All brands',
                      f.brand == null,
                      () => _change(
                        (x) => x.brand = null,
                      ),
                    );
                  }

                  final brand = kBrands[i - 1];

                  return _brandChip(
                    brand,
                    f.brand == brand,
                    () => _change(
                      (x) => x.brand = brand,
                    ),
                  );
                },
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionTitle(
                'Shop by budget',
                subtitle: 'Choose a price range',
              ),
            ),

            SliverToBoxAdapter(
              child: _chipRow(
                kPriceRanges.length,
                (i) {
                  final range = kPriceRanges[i];

                  final selected =
                      f.minPrice == range.min &&
                      f.maxPrice == range.max;

                  return _brandChip(
                    range.label,
                    selected,
                    () => _change((x) {
                      x.minPrice = range.min;
                      x.maxPrice = range.max;
                    }),
                  );
                },
              ),
            ),

            const SliverToBoxAdapter(
              child: ActiveFilterChips(),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  8,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: AppColors.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.phone_iphone_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                lp.feedLoading
                                    ? 'Finding phones...'
                                    : '${lp.feed.length} phones found',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (f.hasActiveFilters)
                        TextButton(
                          onPressed: () => lp.loadFeed(
                            newFilter: ListingFilter(),
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                      OutlinedButton.icon(
                        onPressed: () =>
                            showFilterSheet(context),
                        icon: const Icon(
                          Icons.tune_rounded,
                          size: 17,
                        ),
                        label: const Text('Filter'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                            color: AppColors.primary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(11),
                          ),
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: _AiBanner(),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Fresh listings',
                        style: AppTheme.heading(
                          size: 21,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.accent,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),

            ..._gridSlivers(lp),
          ],
        ),
      ),
    );
  }
}

class _AiBanner extends StatelessWidget {
  const _AiBanner();

  void _explain(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('AI Deal Report'),
        content: const Text(
          'Open any phone and tap AI Deal Report. '
          'You will see whether the price looks fair, '
          'what to check before paying, and what is still unverified.\n\n'
          'It is a second opinion, not a guarantee. '
          'Always inspect the phone in person.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        8,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _explain(context),
          child: Ink(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.raised,
                  AppColors.card,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: 0.16,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(
                      alpha: 0.16,
                    ),
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.accent,
                    size: 27,
                  ),
                ),

                const SizedBox(width: 13),

                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buy smarter with AI',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Check phone prices and discover possible issues.',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.text,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
