import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/listing.dart';

/// Step 2 of 3: condition, price and the written details.
class SellStepCondition extends StatelessWidget {
  final ListingDraft draft;
  final VoidCallback onChanged;

  const SellStepCondition({super.key, required this.draft, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Condition and price', style: AppTheme.heading(size: 22)),
        const SizedBox(height: 4),
        const Text('Fields marked * are required.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        AppDropdown(
          label: 'Age of the phone *',
          value: draft.ageRange.isEmpty ? null : draft.ageRange,
          items: kAgeRanges,
          validator: (v) => Validators.required(v, 'Age'),
          onChanged: (v) {
            draft.ageRange = v ?? '';
            onChanged();
          },
        ),
        AppDropdown(
          label: 'Overall condition *',
          value: draft.condition.isEmpty ? null : draft.condition,
          items: kConditions,
          validator: (v) => Validators.required(v, 'Condition'),
          onChanged: (v) {
            draft.condition = v ?? '';
            onChanged();
          },
        ),
        AppTextField(
          label: 'Asking price (Rs.) *',
          initialValue: draft.askingPrice?.toString(),
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          maxLength: 8,
          validator: (v) => Validators.price(v, 'Asking price'),
          onChanged: (v) {
            draft.askingPrice = int.tryParse(v.trim());
            onChanged();
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.emerald,
          title: const Text('No known defects'),
          value: draft.noDefects,
          onChanged: (v) {
            draft.noDefects = v ?? false;
            onChanged();
          },
        ),
        AppTextField(
          // A new key drops the old error when the box above is ticked.
          key: ValueKey(draft.noDefects),
          label: 'Known defects *',
          hint: 'Scratches, cracks, dead pixels, speaker issue...',
          initialValue: draft.defects,
          maxLines: 2,
          enabled: !draft.noDefects,
          validator: (v) => draft.noDefects ? null : Validators.required(v, 'Known defects'),
          onChanged: (v) {
            draft.defects = v;
            onChanged();
          },
        ),
        AppTextField(
          label: 'Description *',
          initialValue: draft.description,
          maxLines: 4,
          validator: (v) => Validators.required(v, 'Description'),
          onChanged: (v) {
            draft.description = v;
            onChanged();
          },
        ),
        const Text('How will you accept payment? *', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        FormField<List<String>>(
          initialValue: draft.paymentPreferences,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          validator: (_) => draft.paymentPreferences.isEmpty ? 'Pick at least one option' : null,
          builder: (state) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MultiChips(
                options: kPaymentPreferences,
                selected: draft.paymentPreferences,
                onToggle: (p) {
                  if (draft.paymentPreferences.contains(p)) {
                    draft.paymentPreferences.remove(p);
                  } else {
                    draft.paymentPreferences.add(p);
                  }
                  state.didChange(draft.paymentPreferences);
                  onChanged();
                },
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(state.errorText!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Optional details', style: AppTheme.heading(size: 18)),
        const SizedBox(height: 4),
        const Text(
          'More detail helps buyers trust your listing and gives the AI more to check.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Original purchase price (Rs.)',
          initialValue: draft.originalPrice?.toString(),
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          maxLength: 8,
          validator: Validators.priceOptional,
          onChanged: (v) {
            draft.originalPrice = int.tryParse(v.trim());
            onChanged();
          },
        ),
        AppTextField(
          label: 'Battery health (%)',
          initialValue: draft.batteryHealth?.toString(),
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          maxLength: 3,
          validator: Validators.batteryOptional,
          onChanged: (v) {
            draft.batteryHealth = int.tryParse(v.trim());
            onChanged();
          },
        ),
        AppTextField(
          label: 'Warranty left',
          hint: 'e.g. 4 months of shop warranty',
          initialValue: draft.warranty,
          onChanged: (v) {
            draft.warranty = v;
            onChanged();
          },
        ),
        AppTextField(
          label: 'Repair history',
          hint: 'e.g. screen replaced in 2025, or never repaired',
          initialValue: draft.repairHistory,
          onChanged: (v) {
            draft.repairHistory = v;
            onChanged();
          },
        ),
        AppTextField(
          label: 'Reason for selling',
          initialValue: draft.reasonForSelling,
          onChanged: (v) {
            draft.reasonForSelling = v;
            onChanged();
          },
        ),
      ],
    );
  }
}
