import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/listing.dart';

/// Step 1 of 3: which phone is it.
class SellStepPhone extends StatelessWidget {
  final ListingDraft draft;
  final VoidCallback onChanged;

  const SellStepPhone({super.key, required this.draft, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Phone details', style: AppTheme.heading(size: 22)),
        const SizedBox(height: 4),
        const Text('Fields marked * are required.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        AppDropdown(
          label: 'Brand *',
          value: draft.brand.isEmpty ? null : draft.brand,
          items: kBrands,
          validator: (v) => Validators.required(v, 'Brand'),
          onChanged: (v) {
            draft.brand = v ?? '';
            onChanged();
          },
        ),
        AppTextField(
          label: 'Model * (e.g. iPhone 11, A52)',
          initialValue: draft.model,
          validator: (v) => Validators.required(v, 'Model'),
          onChanged: (v) {
            draft.model = v;
            onChanged();
          },
        ),
        AppDropdown(
          label: 'Storage *',
          value: draft.storage.isEmpty ? null : draft.storage,
          items: kStorageOptions,
          validator: (v) => Validators.required(v, 'Storage'),
          onChanged: (v) {
            draft.storage = v ?? '';
            onChanged();
          },
        ),
        AppDropdown(
          label: 'PTA status *',
          value: draft.ptaStatus.isEmpty ? null : draft.ptaStatus,
          items: kPtaOptions,
          validator: (v) => Validators.required(v, 'PTA status'),
          onChanged: (v) {
            draft.ptaStatus = v ?? '';
            onChanged();
          },
        ),
        const SizedBox(height: 8),
        Text('Optional details', style: AppTheme.heading(size: 18)),
        const SizedBox(height: 4),
        const Text(
          'More detail helps buyers trust your listing and gives the AI more to check.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        AppDropdown(
          label: 'RAM (optional)',
          value: draft.ram.isEmpty ? null : draft.ram,
          items: const ['Not sure', ...kRamOptions],
          onChanged: (v) {
            draft.ram = (v == null || v == 'Not sure') ? '' : v;
            onChanged();
          },
        ),
        const Text("What's in the box? (optional)", style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        MultiChips(
          options: kAccessories,
          selected: draft.accessories,
          onToggle: (a) {
            if (draft.accessories.contains(a)) {
              draft.accessories.remove(a);
            } else {
              draft.accessories.add(a);
            }
            onChanged();
          },
        ),
      ],
    );
  }
}
