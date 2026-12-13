import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

/// Compact 4-column shimmer grid rendered inside the Home shell viewport
/// while local media metadata loads asynchronously in the background.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final baseColor = isDark ? const Color(0xFF141414) : Colors.grey[300]!;
    final highlightColor = isDark ? const Color(0xFF262626) : Colors.grey[100]!;

    final grid = GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(2.w, 8.h, 2.w, 140.h),
      itemCount: 28,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 2.0,
        mainAxisSpacing: 2.0,
        childAspectRatio: 1.0,
      ),
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(3.r),
        ),
      ),
    );

    if (reducedMotion) return grid;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: grid,
    );
  }
}
