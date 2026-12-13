import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/pages/home_screen.dart';
import 'package:musicapp/pages/LibraryScreen/library_screen.dart';
import 'package:musicapp/pages/SettingScreen/setting_screen.dart';
import 'package:musicapp/widgets/floating_mini_player.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  double get _dockHeight => 62.h;

  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    LibraryScreen(),
    SettingScreen(),
  ];

  static const _navItems = [
    (
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    (
      icon: Icons.library_music_outlined,
      activeIcon: Icons.library_music_rounded,
      label: 'Media',
    ),
    (
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final dockAreaHeight = _dockHeight + 18.h + bottomInset;

    final overlayStyle = isDarkTheme
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.black,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Color(0xFFF3F4F6),
            systemNavigationBarIconBrightness: Brightness.dark,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope(
        canPop: _selectedIndex == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          setState(() => _selectedIndex = 0);
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: isDarkTheme
              ? const Color(0xFF000000)
              : const Color(0xFFF3F4F6),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Main 3-tab screens gliding smoothly beneath floating glass chrome
              IndexedStack(
                index: _selectedIndex,
                children: _screens,
              ),

              // Floating Glass Audio Mini-Player -> expands smoothly into FullPlayer
              Positioned(
                left: 0,
                right: 0,
                bottom: dockAreaHeight + 6.h,
                child: const FloatingMiniPlayer(),
              ),

              // Floating Glassmorphic 3-Tab Pill Navigation Dock
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildFloatingGlassDock(isDarkTheme, bottomInset),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingGlassDock(bool isDarkTheme, double bottomInset) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final dockRadius = BorderRadius.circular(32.r);
    final activePillColor = isDarkTheme ? Colors.white : Colors.black;
    final activeFgColor = isDarkTheme ? Colors.black : Colors.white;
    final inactiveFgColor = isDarkTheme
        ? Colors.white.withValues(alpha: 0.52)
        : Colors.black.withValues(alpha: 0.48);

    return Padding(
      padding: EdgeInsets.fromLTRB(26.w, 0, 26.w, bottomInset + 12.h),
      child: Container(
        height: _dockHeight,
        decoration: BoxDecoration(
          borderRadius: dockRadius,
          boxShadow: [
            BoxShadow(
              color: isDarkTheme
                  ? Colors.black.withValues(alpha: 0.75)
                  : Colors.black.withValues(alpha: 0.14),
              blurRadius: 30,
              spreadRadius: -4,
              offset: const Offset(0, 14),
            ),
            if (isDarkTheme)
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.045),
                blurRadius: 16,
                offset: const Offset(0, -1),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: dockRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              padding: EdgeInsets.all(6.r),
              decoration: BoxDecoration(
                borderRadius: dockRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDarkTheme
                      ? [
                          const Color(0xFF1E1E1E).withValues(alpha: 0.84),
                          const Color(0xFF0A0A0A).withValues(alpha: 0.90),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.88),
                          Colors.white.withValues(alpha: 0.74),
                        ],
                ),
                border: Border.all(
                  color: isDarkTheme
                      ? Colors.white.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.08),
                  width: 1.0,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tabWidth = constraints.maxWidth / _navItems.length;
                  return Stack(
                    children: [
                      // Sliding Luminous Active Capsule
                      AnimatedPositioned(
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        left: tabWidth * _selectedIndex,
                        top: 0,
                        bottom: 0,
                        width: tabWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            color: activePillColor,
                            borderRadius: BorderRadius.circular(26.r),
                            boxShadow: [
                              BoxShadow(
                                color: isDarkTheme
                                    ? Colors.white.withValues(alpha: 0.18)
                                    : Colors.black.withValues(alpha: 0.18),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 3 Evenly Spaced Navigation Tabs
                      Row(
                        children: List.generate(_navItems.length, (i) {
                          final item = _navItems[i];
                          final isSelected = _selectedIndex == i;
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (_selectedIndex != i) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedIndex = i);
                                }
                              },
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isSelected ? item.activeIcon : item.icon,
                                      size: 21.sp,
                                      color: isSelected
                                          ? activeFgColor
                                          : inactiveFgColor,
                                    ),
                                    AnimatedSize(
                                      duration: reducedMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                      curve: Curves.easeOutCubic,
                                      child: isSelected
                                          ? Padding(
                                              padding: EdgeInsets.only(
                                                left: 6.w,
                                              ),
                                              child: Text(
                                                item.label,
                                                style: TextStyle(
                                                  color: activeFgColor,
                                                  fontSize: 12.sp,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.1,
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
