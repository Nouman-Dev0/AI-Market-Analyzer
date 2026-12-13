import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// "Listing strength" bar at the top of the Sell form. It goes up as the
/// seller fills in optional details.
class ListingStrengthBar extends StatelessWidget {
  final double strength; // 0 to 100
  final String tip;

  const ListingStrengthBar({super.key, required this.strength, required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Listing strength', style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('${strength.round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: strength / 100,
              minHeight: 8,
              backgroundColor: AppColors.cream,
              color: strength >= 80 ? AppColors.emerald : AppColors.orange,
            ),
          ),
          const SizedBox(height: 8),
          Text(tip, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}
