import 'package:flutter/material.dart';

/// Smooth vertical slide-up modal sheet route for expanding the Mini Player
/// into the Full Player and collapsing it back without layout jumps.
class PlayerSheetRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  PlayerSheetRoute({required this.page})
    : super(
        opaque: false,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MediaQuery.disableAnimationsOf(context)) {
            return child;
          }

          final slideCurve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          final fadeCurve = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
            reverseCurve: const Interval(0.35, 1.0, curve: Curves.easeIn),
          );

          final scrimOpacity = Tween<double>(
            begin: 0.0,
            end: 0.28,
          ).animate(slideCurve);

          final slideOffset = Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(slideCurve);

          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: FadeTransition(
                  opacity: scrimOpacity,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
              SlideTransition(
                position: slideOffset,
                child: FadeTransition(opacity: fadeCurve, child: child),
              ),
            ],
          );
        },
      );
}
