import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../models/listing.dart'; // Imports the listing data model

/// Step 2 of 3: condition, price and the written details.
class SellStepCondition extends StatelessWidget { // The sell step condition widget; it holds no changing state
  final ListingDraft draft; // Holds the unsaved form values
  final VoidCallback onChanged; // Holds the action when the value changes (action)

  const SellStepCondition({super.key, required this.draft, required this.onChanged}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final digits = [FilteringTextInputFormatter.digitsOnly]; // Lets the user type digits only

    return Column( // Returns the widget: places the items below one another
      crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
      children: [ // The items inside, in order
        Text('Condition and price', style: AppTheme.heading(size: 22)), // Shows the text "Condition and price"
        const SizedBox(height: 4), // Empty space, 4 high
        const Text('Fields marked * are required.', style: TextStyle(color: AppColors.textMuted)), // Shows the text "Fields marked * are required."
        const SizedBox(height: 16), // Empty space, 16 high
        AppDropdown( // The app's standard dropdown
          label: 'Age of the phone *', // The label: 'Age of the phone *'
          value: draft.ageRange.isEmpty ? null : draft.ageRange, // The current value
          items: kAgeRanges, // The choices
          validator: (v) => Validators.required(v, 'Age'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.ageRange = v ?? ''; // Saves the new value: age range
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppDropdown( // The app's standard dropdown
          label: 'Overall condition *', // The label: 'Overall condition *'
          value: draft.condition.isEmpty ? null : draft.condition, // The current value
          items: kConditions, // The choices
          validator: (v) => Validators.required(v, 'Condition'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.condition = v ?? ''; // Saves the new value: condition
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Asking price (Rs.) *', // The label: 'Asking price (Rs.) *'
          initialValue: draft.askingPrice?.toString(), // The starting value
          keyboardType: TextInputType.number, // Which keyboard opens: number
          inputFormatters: digits, // Limits which characters can be typed
          maxLength: 8, // Most characters allowed: 8
          validator: (v) => Validators.price(v, 'Asking price'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.askingPrice = int.tryParse(v.trim()); // Saves the new value: asking price
            onChanged(); // Tells the form that a value changed
          },
        ),
        CheckboxListTile( // A row with a tick box
          contentPadding: EdgeInsets.zero, // Space inside the field: none
          controlAffinity: ListTileControlAffinity.leading, // Puts the tick box on the left
          activeColor: AppColors.primary, // Active color: bright green
          title: const Text('No known defects'), // Shows the text "No known defects"
          value: draft.noDefects, // The current value
          onChanged: (v) { // What happens when the value changes
            draft.noDefects = v ?? false; // Saves the new value: no defects
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          // A new key drops the old error when the box above is ticked.
          key: ValueKey(draft.noDefects), // Identifies this item
          label: 'Known defects *', // The label: 'Known defects *'
          hint: 'Scratches, cracks, dead pixels, speaker issue...', // Example text shown while the field is empty: 'Scratches, cracks, dead pixels, speaker issue...'
          initialValue: draft.defects, // The starting value
          maxLines: 2, // Most lines to show: 2
          enabled: !draft.noDefects, // Whether it can be used
          validator: (v) => draft.noDefects ? null : Validators.required(v, 'Known defects'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.defects = v; // Saves the new value: defects
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Description *', // The label: 'Description *'
          initialValue: draft.description, // The starting value
          maxLines: 4, // Most lines to show: 4
          validator: (v) => Validators.required(v, 'Description'), // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.description = v; // Saves the new value: description
            onChanged(); // Tells the form that a value changed
          },
        ),
        const Text('How will you accept payment? *', style: TextStyle(fontWeight: FontWeight.w600)), // Shows the text "How will you accept payment? *"
        const SizedBox(height: 8), // Empty space, 8 high
        FormField<List<String>>( // A form field that holds a list of choices
          initialValue: draft.paymentPreferences, // The starting value
          autovalidateMode: AutovalidateMode.onUserInteractionIfError, // Checks again while the user corrects an error
          validator: (_) => draft.paymentPreferences.isEmpty ? 'Pick at least one option' : null, // Checks the value before the form is sent
          builder: (state) => Column( // Builds the widget
            crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
            children: [ // The items inside, in order
              MultiChips( // Chips where more than one can be chosen
                options: kPaymentPreferences, // The payment methods
                selected: draft.paymentPreferences, // Whether it is selected
                onToggle: (p) { // Runs when a chip is tapped
                  if (draft.paymentPreferences.contains(p)) { // If it was chosen already
                    draft.paymentPreferences.remove(p); // Removes it
                  } else { // Otherwise
                    draft.paymentPreferences.add(p); // Adds it
                  }
                  state.didChange(draft.paymentPreferences); // Tells the form field about the change
                  onChanged(); // Tells the form that a value changed
                },
              ),
              if (state.hasError) // Only when the field has an error
                Padding( // Adds empty space around its child
                  padding: const EdgeInsets.only(top: 6), // Space inside, around the content
                  child: Text(state.errorText!, style: const TextStyle(color: AppColors.danger, fontSize: 12)), // Shows a piece of text
                ),
            ],
          ),
        ),
        const SizedBox(height: 20), // Empty space, 20 high
        Text('Optional details', style: AppTheme.heading(size: 18)), // Shows the text "Optional details"
        const SizedBox(height: 4), // Empty space, 4 high
        const Text( // Shows a piece of text
          'More detail helps buyers trust your listing and gives the AI more to check.', // The text to show
          style: TextStyle(color: AppColors.textMuted, fontSize: 13), // Size, weight and colour of the text
        ),
        const SizedBox(height: 14), // Empty space, 14 high
        AppTextField( // The app's standard text field
          label: 'Original purchase price (Rs.)', // The label: 'Original purchase price (Rs.)'
          initialValue: draft.originalPrice?.toString(), // The starting value
          keyboardType: TextInputType.number, // Which keyboard opens: number
          inputFormatters: digits, // Limits which characters can be typed
          maxLength: 8, // Most characters allowed: 8
          validator: Validators.priceOptional, // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.originalPrice = int.tryParse(v.trim()); // Saves the new value: original price
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Battery health (%)', // The label: 'Battery health (%)'
          initialValue: draft.batteryHealth?.toString(), // The starting value
          keyboardType: TextInputType.number, // Which keyboard opens: number
          inputFormatters: digits, // Limits which characters can be typed
          maxLength: 3, // Most characters allowed: 3
          validator: Validators.batteryOptional, // Checks the value before the form is sent
          onChanged: (v) { // What happens when the value changes
            draft.batteryHealth = int.tryParse(v.trim()); // Saves the new value: battery health
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Warranty left', // The label: 'Warranty left'
          hint: 'e.g. 4 months of shop warranty', // Example text shown while the field is empty: 'e.g. 4 months of shop warranty'
          initialValue: draft.warranty, // The starting value
          onChanged: (v) { // What happens when the value changes
            draft.warranty = v; // Saves the new value: warranty
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Repair history', // The label: 'Repair history'
          hint: 'e.g. screen replaced in 2025, or never repaired', // Example text shown while the field is empty: 'e.g. screen replaced in 2025, or never repaired'
          initialValue: draft.repairHistory, // The starting value
          onChanged: (v) { // What happens when the value changes
            draft.repairHistory = v; // Saves the new value: repair history
            onChanged(); // Tells the form that a value changed
          },
        ),
        AppTextField( // The app's standard text field
          label: 'Reason for selling', // The label: 'Reason for selling'
          initialValue: draft.reasonForSelling, // The starting value
          onChanged: (v) { // What happens when the value changes
            draft.reasonForSelling = v; // Saves the new value: reason for selling
            onChanged(); // Tells the form that a value changed
          },
        ),
      ],
    );
  }
}
