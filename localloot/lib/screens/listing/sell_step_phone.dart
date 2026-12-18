import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../models/listing.dart'; // Imports the listing data model

/// Step 1 of 3: which phone is it.
class SellStepPhone extends StatelessWidget { // The sell step phone widget; it holds no changing state
  final ListingDraft draft; // Holds the unsaved form values
  final VoidCallback onChanged; // Holds the action when the value changes (action)

  const SellStepPhone({super.key, required this.draft, required this.onChanged}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Column( // Returns the widget: places the items below one another
      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
      children: [ // The items inside, in order
        Text('Phone details', style: AppTheme.heading(size: 22)), // Shows the text "Phone details"
        const SizedBox(height: 4), // Empty space, 4 high
        const Text('Fields marked * are required.', style: TextStyle(color: AppColors.textMuted)), // Shows the text "Fields marked * are required."
        const SizedBox(height: 16), // Empty space, 16 high
        AppDropdown( // The app's standard dropdown
          label: 'Brand *', // The label: 'Brand *'
          value: draft.brand.isEmpty ? null : draft.brand, // The current value
          items: kBrands, // The choices
          validator: (v) => Validators.required(v, 'Brand'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.brand = v ?? ''; // Saves the new value: brand
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Model * (e.g. iPhone 11, A52)', // The label: 'Model * (e.g. iPhone 11, A52)'
          initialValue: draft.model, // The starting value
          validator: (v) => Validators.required(v, 'Model'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.model = v; // Saves the new value: model
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppDropdown( // The app's standard dropdown
          label: 'Storage *', // The label: 'Storage *'
          value: draft.storage.isEmpty ? null : draft.storage, // The current value
          items: kStorageOptions, // The choices
          validator: (v) => Validators.required(v, 'Storage'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.storage = v ?? ''; // Saves the new value: storage
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppDropdown( // The app's standard dropdown
          label: 'PTA status *', // The label: 'PTA status *'
          value: draft.ptaStatus.isEmpty ? null : draft.ptaStatus, // The current value
          items: kPtaOptions, // The choices
          validator: (v) => Validators.required(v, 'PTA status'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.ptaStatus = v ?? ''; // Saves the new value: PTA status
            onChanged(); // Tells the form that a value changed
          },
        ),
        const SizedBox(height: 8), // Empty space, 8 high
        Text('Optional details', style: AppTheme.heading(size: 18)), // Shows the text "Optional details"
        const SizedBox(height: 4), // Empty space, 4 high
        const Text( // Shows a piece of text
          'More detail helps buyers trust your listing and gives the AI more to check.', // The text to show
          style: TextStyle(color: AppColors.textMuted, fontSize: 13), // Size, weight and colour of the text
        ),
        const SizedBox(height: 14), // Empty space, 14 high
        AppDropdown( // The app's standard dropdown
          label: 'RAM (optional)', // The label: 'RAM (optional)'
          value: draft.ram.isEmpty ? null : draft.ram, // The current value
          items: const ['Not sure', ...kRamOptions], // The choices
          onChanged: (v) { // What happens when the value changes
            draft.ram = (v == null || v == 'Not sure') ? '' : v; // Stores nothing when the seller is not sure
            onChanged(); // Tells the form that a value changed
          },
        ),
        const Text("What's in the box? (optional)", style: TextStyle(fontWeight: FontWeight.w600)), // Shows a piece of text
        const SizedBox(height: 8), // Empty space, 8 high
        MultiChips( // Chips where more than one can be chosen
          options: kAccessories, // The items that can be in the box
          selected: draft.accessories, // Whether it is selected
          onToggle: (a) { // Runs when a chip is tapped
            if (draft.accessories.contains(a)) { // If it was chosen already
              draft.accessories.remove(a); // Removes it
            } else { // Otherwise
              draft.accessories.add(a); // Adds it
            }
            onChanged(); // Tells the form that a value changed
          },
        ),
      ],
    );
  }
}
