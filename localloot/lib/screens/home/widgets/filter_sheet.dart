<<<<<<< Updated upstream

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
=======
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens
>>>>>>> Stashed changes

import '../../../core/constants.dart'; // Imports the constants
import '../../../core/app_colors.dart'; // Imports the app colors
import '../../../core/app_theme.dart'; // Imports the app theme
import '../../../core/widgets/app_button.dart'; // Imports the app button
import '../../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../../models/listing.dart'; // Imports the listing data model
import '../../../providers/listing_provider.dart'; // Imports the listing provider

<<<<<<< Updated upstream
/// A price band for the quick price row.
class PriceRange {
  final String label;
  final int? min;
  final int? max;

  const PriceRange(this.label, this.min, this.max);
=======
/// A price band for the quick price row. min and max are inclusive.
class PriceRange { // Defines the type "price range"
  final String label; // Holds the label (text)
  final int? min; // Holds the min (whole number, may be empty)
  final int? max; // Holds the max (whole number, may be empty)
  const PriceRange(this.label, this.min, this.max); // Constructor with the values it needs
>>>>>>> Stashed changes
}

const List<PriceRange> kPriceRanges = [ // The price bands on the home screen
  PriceRange('Any price', null, null), // Price choice: Any price
  PriceRange('Under 20k', null, 20000), // Price choice: Under 20k
  PriceRange('20k to 30k', 20000, 30000), // Price choice: 20k to 30k
  PriceRange('30k to 40k', 30000, 40000), // Price choice: 30k to 40k
  PriceRange('40k to 50k', 40000, 50000), // Price choice: 40k to 50k
  PriceRange('50k and above', 50000, null), // Price choice: 50k and above
];

<<<<<<< Updated upstream
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.splash,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(28),
      ),
=======
/// Opens the "Filter" bottom sheet: city, storage, PTA, condition, age,
/// box and charger, and sort order.
Future<void> showFilterSheet(BuildContext context) { // Opens the filter sheet
  return showModalBottomSheet<void>( // Opens a sheet from the bottom
    context: context, // Where it is shown
    isScrollControlled: true, // Lets the sheet grow taller than half the screen: yes
    backgroundColor: AppColors.card, // Background colour: dark green
    shape: const RoundedRectangleBorder( // A shape with rounded corners
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)), // Rounds the corners
>>>>>>> Stashed changes
    ),
    builder: (_) => const _FilterSheet(), // Builds the widget
  );
}

class _FilterSheet extends StatefulWidget { // The filter sheet widget; it can change while open
  const _FilterSheet(); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  State<_FilterSheet> createState() => _FilterSheetState(); // Creates the state object for this widget
}

<<<<<<< Updated upstream
class _FilterSheetState extends State<_FilterSheet> {
  static const _any = 'Any';

  late ListingFilter _f;
=======
class _FilterSheetState extends State<_FilterSheet> { // The changing state of the filter sheet
  static const _any = 'Any'; // The choice that means "no filter"
  late ListingFilter _f; // The filters chosen in this sheet
>>>>>>> Stashed changes

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    _f = context.read<ListingProvider>().filter.copy(); // Works on a copy of the current filter
  }

<<<<<<< Updated upstream
  Widget _drop(
    String label,
    String? value,
    List<String> items,
    void Function(String?) set,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: AppDropdown(
        label: label,
        value: value ?? _any,
        items: [_any, ...items],
        onChanged: (v) {
          setState(() {
            set(v == _any ? null : v);
          });
        },
      ),
=======
  Widget _drop(String label, String? value, List<String> items, void Function(String?) set) { // Builds one dropdown of the sheet
    return AppDropdown( // Returns the widget: the app's standard dropdown
      label: label, // The label
      value: value ?? _any, // The current value
      items: [_any, ...items], // The choices
      onChanged: (v) => setState(() => set(v == _any ? null : v)), // What happens when the value changes
>>>>>>> Stashed changes
    );
  }

  String _sortLabel(ListingSort s) { // The readable name of a sort order
    switch (s) { // Checks which sort order it is
      case ListingSort.newest: // When it is "newest"
        return 'Newest'; // Name of the newest first order
      case ListingSort.priceLow: // When it is "price low"
        return 'Price: low to high'; // Name of the cheapest first order
      case ListingSort.priceHigh: // When it is "price high"
        return 'Price: high to low'; // Name of the most expensive first order
    }
  }

<<<<<<< Updated upstream
  void _reset() {
    final q = _f.query;

    setState(() {
      _f.reset();
      _f.query = q;
=======
  void _reset() { // Clears the filter in the sheet
    final q = _f.query; // the search box keeps its text
    setState(() { // Changes the values and redraws the screen
      _f.reset(); // Removes all filter values
      _f.query = q; // Keeps the search text
>>>>>>> Stashed changes
    });
  }

  void _apply() { // Uses the chosen filter
    context.read<ListingProvider>().loadFeed(newFilter: _f); // Loads the phones with this filter
    Navigator.pop(context); // Closes the screen or sheet
  }

<<<<<<< Updated upstream
  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.heading(size: 16),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.forest,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filters',
                          style: AppTheme.heading(size: 22),
                        ),
                        const Text(
                          'Find the right phone for you',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text(
                      'Reset all',
                      style: TextStyle(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              _sectionTitle(
                'Location and specifications',
                'Choose the features you are looking for.',
              ),

              _drop(
                'City',
                _f.city,
                kCities,
                (v) => _f.city = v,
              ),

              _drop(
                'Storage',
                _f.storage,
                kStorageOptions,
                (v) => _f.storage = v,
              ),

              _drop(
                'PTA status',
                _f.ptaStatus,
                kPtaOptions,
                (v) => _f.ptaStatus = v,
              ),

              _drop(
                'Condition',
                _f.condition,
                kConditions,
                (v) => _f.condition = v,
              ),

              _drop(
                'Age of the phone',
                _f.ageRange,
                kAgeRanges,
                (v) => _f.ageRange = v,
              ),

              const SizedBox(height: 5),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppColors.line.withValues(alpha: 0.7),
                  ),
                ),
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                  ),
                  activeThumbColor: AppColors.emerald,
                  title: const Text(
                    'Box and charger included',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Show phones with original accessories',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  value: _f.hasBoxAndCharger,
                  onChanged: (v) {
                    setState(() {
                      _f.hasBoxAndCharger = v;
                    });
                  },
                ),
              ),

              const SizedBox(height: 25),

              _sectionTitle(
                'Sort results',
                'Choose how listings should appear.',
              ),

              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: ListingSort.values.map((s) {
                  final selected = _f.sort == s;

                  return ChoiceChip(
                    label: Text(_sortLabel(s)),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.forest,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? AppColors.forest
                          : AppColors.line,
                    ),
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _f.sort = s;
                      });
                    },
=======
  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom), // Space inside, around the content
      child: SafeArea( // Keeps content away from the notch and system bars
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), // Space inside, around the content
          child: Column( // Places the items below one another
            crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
            children: [ // The items inside, in order
              Row( // Places the items side by side
                children: [ // The items inside, in order
                  Text('Filters', style: AppTheme.heading(size: 22)), // Shows the text "Filters"
                  const Spacer(), // Pushes the next item to the far side
                  TextButton( // A button that looks like plain text
                    onPressed: _reset, // What happens when the button is pressed
                    child: const Text('Reset', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)), // Shows the text "Reset"
                  ),
                ],
              ),
              const SizedBox(height: 8), // Empty space, 8 high
              _drop('City', _f.city, kCities, (v) => _f.city = v), // Dropdown to filter by: City
              _drop('Storage', _f.storage, kStorageOptions, (v) => _f.storage = v), // Dropdown to filter by: Storage
              _drop('PTA status', _f.ptaStatus, kPtaOptions, (v) => _f.ptaStatus = v), // Dropdown to filter by: PTA status
              _drop('Condition', _f.condition, kConditions, (v) => _f.condition = v), // Dropdown to filter by: Condition
              _drop('Age of the phone', _f.ageRange, kAgeRanges, (v) => _f.ageRange = v), // Dropdown to filter by: Age of the phone
              SwitchListTile( // A row with an on/off switch
                contentPadding: EdgeInsets.zero, // Space inside the field: none
                activeThumbColor: AppColors.primary, // Active thumb color: bright green
                title: const Text('Comes with box and charger'), // Shows the text "Comes with box and charger"
                value: _f.hasBoxAndCharger, // The current value
                onChanged: (v) => setState(() => _f.hasBoxAndCharger = v), // What happens when the value changes
              ),
              const SizedBox(height: 8), // Empty space, 8 high
              const Text('Sort by', style: TextStyle(fontWeight: FontWeight.w700)), // Shows the text "Sort by"
              const SizedBox(height: 8), // Empty space, 8 high
              Wrap( // Places items in a row and wraps to the next line
                spacing: 8, // Space between items in a row: 8
                runSpacing: 8, // Space between rows: 8
                children: ListingSort.values.map((s) { // The items inside, in order
                  final selected = _f.sort == s; // Whether this sort order is chosen
                  return ChoiceChip( // Returns the widget: a chip that can be selected
                    label: Text(_sortLabel(s)), // Shows a piece of text
                    selected: selected, // Whether it is selected
                    showCheckmark: false, // Show checkmark: no
                    selectedColor: AppColors.primary, // Selected color: bright green
                    backgroundColor: AppColors.card, // Background colour: dark green
                    side: const BorderSide(color: AppColors.line), // The line around the shape
                    labelStyle: TextStyle(color: selected ? AppColors.onPrimary : AppColors.text), // Size, weight and colour of the text
                    onSelected: (_) => setState(() => _f.sort = s), // What happens when it is selected
>>>>>>> Stashed changes
                  );
                }).toList(), // Turns the chips into a list
              ),
<<<<<<< Updated upstream

              const SizedBox(height: 25),

              AppButton(
                label: 'Apply filters',
                accent: true,
                onPressed: _apply,
              ),

              const SizedBox(height: 5),
=======
              const SizedBox(height: 20), // Empty space, 20 high
              AppButton(label: 'Apply filters', accent: true, onPressed: _apply), // The app's standard button
>>>>>>> Stashed changes
            ],
          ),
        ),
      ),
    );
  }
}

<<<<<<< Updated upstream
/// Removable chips for currently active filters.
class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({super.key});

  String _priceLabel(ListingFilter f) {
    for (final r in kPriceRanges) {
      if (r.min == f.minPrice && r.max == f.maxPrice) {
        return r.label;
      }
    }

    if (f.minPrice != null && f.maxPrice != null) {
      return '${formatRs(f.minPrice!)} to ${formatRs(f.maxPrice!)}';
    }

    if (f.maxPrice != null) {
      return 'Under ${formatRs(f.maxPrice!)}';
    }

    return 'From ${formatRs(f.minPrice!)}';
=======
/// Small removable chips under the quick rows, one per active filter.
class ActiveFilterChips extends StatelessWidget { // The active filter chips widget; it holds no changing state
  const ActiveFilterChips({super.key}); // Constructor

  String _priceLabel(ListingFilter f) { // The readable name of the price filter
    for (final r in kPriceRanges) { // Looks through the price bands
      if (r.min == f.minPrice && r.max == f.maxPrice) return r.label; // Uses the band's name when it matches
    }
    if (f.minPrice != null && f.maxPrice != null) return '${formatRs(f.minPrice!)} to ${formatRs(f.maxPrice!)}'; // Text for a price between two values
    if (f.maxPrice != null) return 'Under ${formatRs(f.maxPrice!)}'; // Text for a highest price only
    return 'From ${formatRs(f.minPrice!)}'; // Text for a lowest price only
>>>>>>> Stashed changes
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final lp = context.watch<ListingProvider>(); // Gets the listing state and redraws when it changes
    final f = lp.filter; // The filter in use

    void change(void Function(ListingFilter) edit) { // Changes the filter and reloads the phones
      final copy = f.copy(); // Works on a copy of the filter
      edit(copy); // Makes the change
      lp.loadFeed(newFilter: copy); // Loads the phones with the new filter
    }

<<<<<<< Updated upstream
    final chips = <Widget>[];

    void add(String label, void Function(ListingFilter) clear) {
      chips.add(
        InputChip(
          label: Text(label),
          backgroundColor: AppColors.emeraldSoft,
          side: BorderSide.none,
          labelStyle: const TextStyle(
            color: AppColors.forest,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          deleteIconColor: AppColors.forest,
          onDeleted: () => change(clear),
        ),
      );
    }

    if (f.brand != null) {
      add(f.brand!, (x) => x.brand = null);
    }

    if (f.minPrice != null || f.maxPrice != null) {
      add(_priceLabel(f), (x) {
        x.minPrice = null;
        x.maxPrice = null;
      });
    }

    if (f.city != null) {
      add(f.city!, (x) => x.city = null);
    }

    if (f.storage != null) {
      add(f.storage!, (x) => x.storage = null);
    }

    if (f.ptaStatus != null) {
      add(f.ptaStatus!, (x) => x.ptaStatus = null);
    }

    if (f.condition != null) {
      add(f.condition!, (x) => x.condition = null);
    }

    if (f.ageRange != null) {
      add(f.ageRange!, (x) => x.ageRange = null);
    }

    if (f.hasBoxAndCharger) {
      add('Box and charger', (x) => x.hasBoxAndCharger = false);
    }

    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: chips,
      ),
=======
    final chips = <Widget>[]; // The chips to show
    void add(String label, void Function(ListingFilter) clear) { // Adds one chip
      chips.add(InputChip( // A chip with a delete button
        label: Text(label), // Shows a piece of text
        backgroundColor: AppColors.card, // Background colour: dark green
        side: const BorderSide(color: AppColors.line), // The line around the shape
        labelStyle: const TextStyle(color: AppColors.text, fontSize: 12.5), // Size, weight and colour of the text
        deleteIconColor: AppColors.textMuted, // Delete icon color: muted cream
        onDeleted: () => change(clear), // Removes this filter
      ));
    }

    if (f.brand != null) add(f.brand!, (x) => x.brand = null); // Adds a chip that can remove this filter: brand
    if (f.minPrice != null || f.maxPrice != null) { // When there is a price filter
      add(_priceLabel(f), (x) { // Adds a chip that can remove the price filter
        x.minPrice = null; // Clears the min price filter
        x.maxPrice = null; // Clears the max price filter
      });
    }
    if (f.city != null) add(f.city!, (x) => x.city = null); // Adds a chip that can remove this filter: city
    if (f.storage != null) add(f.storage!, (x) => x.storage = null); // Adds a chip that can remove this filter: storage
    if (f.ptaStatus != null) add(f.ptaStatus!, (x) => x.ptaStatus = null); // Adds a chip that can remove this filter: PTA status
    if (f.condition != null) add(f.condition!, (x) => x.condition = null); // Adds a chip that can remove this filter: condition
    if (f.ageRange != null) add(f.ageRange!, (x) => x.ageRange = null); // Adds a chip that can remove this filter: age range
    if (f.hasBoxAndCharger) add('Box and charger', (x) => x.hasBoxAndCharger = false); // Adds a chip that can remove this filter: has box and charger

    if (chips.isEmpty) return const SizedBox.shrink(); // Shows nothing when no filter is in use
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), // Space inside, around the content
      child: Wrap(spacing: 8, runSpacing: 4, children: chips), // Places items in a row and wraps to the next line
>>>>>>> Stashed changes
    );
  }
}
