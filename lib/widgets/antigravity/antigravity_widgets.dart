import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable Antigravity glassmorphic container with subtle translucency,
/// hairline specular border, diffused weightless shadow, and optional backdrop blur.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool enableBlur;
  final double blurSigma;
  final bool elevated;
  final Color? tintColor;
  final Color? borderColor;
  final double? width;
  final double? height;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 18,
    this.padding,
    this.margin,
    this.enableBlur = false,
    this.blurSigma = 18,
    this.elevated = true,
    this.tintColor,
    this.borderColor,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final effectiveBorder =
        borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08));

    final gradientColors = tintColor != null
        ? [tintColor!, tintColor!.withValues(alpha: tintColor!.a * 0.85)]
        : isDark
        ? [
            Colors.white.withValues(alpha: enableBlur ? 0.10 : 0.075),
            Colors.white.withValues(alpha: enableBlur ? 0.04 : 0.03),
          ]
        : [
            Colors.white.withValues(alpha: enableBlur ? 0.86 : 0.96),
            Colors.white.withValues(alpha: enableBlur ? 0.68 : 0.88),
          ];

    final boxShadow = elevated
        ? [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.55)
                  : Colors.black.withValues(alpha: 0.07),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
          ]
        : null;

    Widget surface = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        border: Border.all(color: effectiveBorder, width: 1.0),
      ),
      child: child,
    );

    if (enableBlur) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: surface,
        ),
      );
    }

    if (boxShadow != null || margin != null) {
      surface = Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow,
        ),
        child: surface,
      );
    }

    return surface;
  }
}

/// Deep spatial AMOLED backdrop with subtle monochromatic atmospheric depth glows.
/// Moves gently with scroll when [scrollOffset] is provided (disabled on reduced motion).
class AntigravityBackdrop extends StatelessWidget {
  final Widget child;
  final ValueNotifier<double>? scrollOffset;

  const AntigravityBackdrop({
    super.key,
    required this.child,
    this.scrollOffset,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final baseColor = isDark
        ? const Color(0xFF000000)
        : const Color(0xFFF3F4F6);

    Widget buildOrbs(double offset) {
      final parallaxY = reducedMotion ? 0.0 : -(offset * 0.18).clamp(-120.0, 220.0);
      final glowColor = isDark
          ? Colors.white.withValues(alpha: 0.055)
          : Colors.black.withValues(alpha: 0.04);
      final secondaryGlow = isDark
          ? Colors.white.withValues(alpha: 0.032)
          : Colors.black.withValues(alpha: 0.025);

      return IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -90 + parallaxY,
              left: -70,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [glowColor, Colors.transparent],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 220 + parallaxY * 0.6,
              right: -110,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [secondaryGlow, Colors.transparent],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ColoredBox(
      color: baseColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (scrollOffset != null)
            ValueListenableBuilder<double>(
              valueListenable: scrollOffset!,
              builder: (_, offset, __) => buildOrbs(offset),
            )
          else
            buildOrbs(0),
          child,
        ],
      ),
    );
  }
}

/// Tactile 3D perspective press wrapper with subtle scale & tilt feedback.
/// Automatically falls back to instant response when reduced motion is enabled.
class AntigravityPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptics;

  const AntigravityPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.965,
    this.enableHaptics = false,
  });

  @override
  State<AntigravityPressable> createState() => _AntigravityPressableState();
}

class _AntigravityPressableState extends State<AntigravityPressable> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value && mounted) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final Matrix4 transform = Matrix4.identity()..setEntry(3, 2, 0.0012);
    if (_isPressed && !reducedMotion) {
      transform
        ..scaleByDouble(widget.pressedScale, widget.pressedScale, 1.0, 1.0)
        ..rotateX(0.035);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: () {
        if (widget.enableHaptics) {
          HapticFeedback.selectionClick();
        }
        widget.onTap?.call();
      },
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        transform: transform,
        transformAlignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

/// Staggered domino entrance animation (Y-float + subtle 3D perspective settle).
/// Skips animation beyond [maxStaggerIndex] or when reduced motion is enabled.
class StaggeredEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final int maxStaggerIndex;
  final Duration stepDelay;
  final Duration duration;

  const StaggeredEntrance({
    super.key,
    required this.child,
    required this.index,
    this.maxStaggerIndex = 12,
    this.stepDelay = const Duration(milliseconds: 45),
    this.duration = const Duration(milliseconds: 360),
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _curve;
  bool _animate = false;

  @override
  void initState() {
    super.initState();
    if (widget.index <= widget.maxStaggerIndex) {
      _animate = true;
      _controller = AnimationController(vsync: this, duration: widget.duration);
      _curve = CurvedAnimation(
        parent: _controller!,
        curve: Curves.easeOutCubic,
      );

      final delay = widget.stepDelay * widget.index;
      if (delay == Duration.zero) {
        _controller!.forward();
      } else {
        Future.delayed(delay, () {
          if (mounted) _controller?.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (!_animate || reducedMotion || _curve == null) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _curve!,
      child: widget.child,
      builder: (context, child) {
        final t = _curve!.value;
        final dy = (1.0 - t) * 18.0;
        final tilt = (1.0 - t) * 0.08;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..translateByDouble(0.0, dy, 0.0, 1.0)
          ..rotateX(tilt);

        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: child,
          ),
        );
      },
    );
  }
}
