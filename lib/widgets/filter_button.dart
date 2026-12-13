import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';

class FilterButton extends StatelessWidget {
  final String text;
  final bool isActive;
  final VoidCallback onTap;
  final bool isDarkTheme;

  const FilterButton({
    super.key,
    required this.text,
    required this.isActive,
    required this.onTap,
    required this.isDarkTheme,
  });

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final activeBtnColor = isDarkTheme ? Colors.white : Colors.black;
    final activeBtnText = isDarkTheme ? Colors.black : Colors.white;
    final inactiveBtnColor = isDarkTheme
        ? Colors.white.withValues(alpha: 0.065)
        : Colors.white.withValues(alpha: 0.92);
    final inactiveBtnText = isDarkTheme ? Colors.white60 : Colors.black54;
    final borderColor = isActive
        ? Colors.transparent
        : (isDarkTheme
              ? Colors.white.withValues(alpha: 0.13)
              : Colors.black.withValues(alpha: 0.08));

    return AntigravityPressable(
      enableHaptics: true,
      pressedScale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isActive ? activeBtnColor : inactiveBtnColor,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: activeBtnColor.withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? activeBtnText : inactiveBtnText,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12.sp,
          ),
        ),
      ),
    );
  }
}
