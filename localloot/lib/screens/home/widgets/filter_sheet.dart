import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/listing.dart';
import '../../../providers/listing_provider.dart';

/// A price band for the quick price row. min and max are inclusive.
class PriceRange {
  final String label;
  final int? min;
  final int? max;
  const PriceRange(this.label, this.min, this.max);
}

const List<PriceRange> kPriceRanges = [
  PriceRange('Any price', null, null),
  PriceRange('Under 20k', null, 20000),
  PriceRange('20k to 30k', 20000, 30000),
  PriceRange('30k to 40k', 30000, 40000),
  PriceRange('40k to 50k', 40000, 50000),
  PriceRange('50k and above', 50000, null),
];

/// Opens the "Filter" bottom sheet: city, storage, PTA, condition, age,
/// box and charger, and sort order.
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const _any = 'Any';
  late ListingFilter _f;

  @override
  void initState() {
    super.initState();
    _f = context.read<ListingProvider>().filter.copy();
  }

  Widget _drop(String label, String? value, List<String> items, void Function(String?) set) {
    return AppDropdown(
      label: label,
      value: value ?? _any,
      items: [_any, ...items],
      onChanged: (v) => setState(() => set(v == _any ? null : v)),
    );
  }

  String _sortLabel(ListingSort s) {
    switch (s) {
      case ListingSort.newest:
        return 'Newest';
      case ListingSort.priceLow:
        return 'Price: low to high';
      case ListingSort.priceHigh:
        return 'Price: high to low';
    }
  }

  void _reset() {
    final q = _f.query; // the search box keeps its text
    setState(() {
      _f.reset();
      _f.query = q;
    });
  }

  void _apply() {
    context.read<ListingProvider>().loadFeed(newFilter: _f);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Filters', style: AppTheme.heading(size: 22)),
                  const Spacer(),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Reset', style: TextStyle(color: AppColors.forest, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _drop('City', _f.city, kCities, (v) => _f.city = v),
              _drop('Storage', _f.storage, kStorageOptions, (v) => _f.storage = v),
              _drop('PTA status', _f.ptaStatus, kPtaOptions, (v) => _f.ptaStatus = v),
              _drop('Condition', _f.condition, kConditions, (v) => _f.condition = v),
              _drop('Age of the phone', _f.ageRange, kAgeRanges, (v) => _f.ageRange = v),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.emerald,
                title: const Text('Comes with box and charger'),
                value: _f.hasBoxAndCharger,
                onChanged: (v) => setState(() => _f.hasBoxAndCharger = v),
              ),
              const SizedBox(height: 8),
              const Text('Sort by', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ListingSort.values.map((s) {
                  final selected = _f.sort == s;
                  return ChoiceChip(
                    label: Text(_sortLabel(s)),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.emerald,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.line),
                    labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink),
                    onSelected: (_) => setState(() => _f.sort = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              AppButton(label: 'Apply filters', accent: true, onPressed: _apply),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small removable chips under the quick rows, one per active filter.
class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({super.key});

  String _priceLabel(ListingFilter f) {
    for (final r in kPriceRanges) {
      if (r.min == f.minPrice && r.max == f.maxPrice) return r.label;
    }
    if (f.minPrice != null && f.maxPrice != null) return '${formatRs(f.minPrice!)} to ${formatRs(f.maxPrice!)}';
    if (f.maxPrice != null) return 'Under ${formatRs(f.maxPrice!)}';
    return 'From ${formatRs(f.minPrice!)}';
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<ListingProvider>();
    final f = lp.filter;

    void change(void Function(ListingFilter) edit) {
      final copy = f.copy();
      edit(copy);
      lp.loadFeed(newFilter: copy);
    }

    final chips = <Widget>[];
    void add(String label, void Function(ListingFilter) clear) {
      chips.add(InputChip(
        label: Text(label),
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.line),
        labelStyle: const TextStyle(color: AppColors.ink, fontSize: 12.5),
        deleteIconColor: AppColors.forest,
        onDeleted: () => change(clear),
      ));
    }

    if (f.brand != null) add(f.brand!, (x) => x.brand = null);
    if (f.minPrice != null || f.maxPrice != null) {
      add(_priceLabel(f), (x) {
        x.minPrice = null;
        x.maxPrice = null;
      });
    }
    if (f.city != null) add(f.city!, (x) => x.city = null);
    if (f.storage != null) add(f.storage!, (x) => x.storage = null);
    if (f.ptaStatus != null) add(f.ptaStatus!, (x) => x.ptaStatus = null);
    if (f.condition != null) add(f.condition!, (x) => x.condition = null);
    if (f.ageRange != null) add(f.ageRange!, (x) => x.ageRange = null);
    if (f.hasBoxAndCharger) add('Box and charger', (x) => x.hasBoxAndCharger = false);

    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Wrap(spacing: 8, runSpacing: 4, children: chips),
    );
  }
}
