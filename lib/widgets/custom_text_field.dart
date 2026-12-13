import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';

class CustomTextField extends StatelessWidget {
  final String hintText;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixTap;
  final VoidCallback? onPrefixTap;
  final bool isDarkTheme;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const CustomTextField({
    super.key,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixTap,
    this.onPrefixTap,
    required this.isDarkTheme,
    this.controller,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final secondaryTextColor = isDarkTheme ? Colors.white54 : Colors.black45;

    return GlassSurface(
      height: 50.h,
      borderRadius: 26.r,
      enableBlur: true,
      blurSigma: 14,
      elevated: true,
      child: Center(
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: TextStyle(color: textColor, fontSize: 14.sp),
          cursorColor: textColor,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: secondaryTextColor, fontSize: 13.sp),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 18.w,
              vertical: 14.h,
            ),
            prefixIcon: prefixIcon != null
                ? IconButton(
                    onPressed: onPrefixTap,
                    icon: Icon(prefixIcon, size: 20.sp, color: textColor),
                  )
                : null,
            suffixIcon: suffixIcon != null
                ? IconButton(
                    onPressed: onSuffixTap,
                    icon: Icon(suffixIcon, size: 19.sp, color: textColor),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
