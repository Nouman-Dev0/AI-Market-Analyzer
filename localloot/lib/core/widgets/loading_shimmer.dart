import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

/// Grey animated placeholder used instead of a spinner on full screens.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const ShimmerBox({super.key, this.width, required this.height, this.radius = 8});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE6DDC6),
      highlightColor: const Color(0xFFF8F2E2),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// A list of placeholder rows shaped like listing / order cards.
class ListShimmer extends StatelessWidget {
  final int count;
  const ListShimmer({super.key, this.count = 5});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, _) => Row(
        children: [
          const ShimmerBox(width: 80, height: 80, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerBox(height: 14),
                SizedBox(height: 10),
                ShimmerBox(width: 110, height: 12),
                SizedBox(height: 10),
                ShimmerBox(width: 70, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
