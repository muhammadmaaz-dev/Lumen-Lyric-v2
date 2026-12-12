import 'package:flutter/material.dart';

/// Smooth gallery-style modal route (fade + subtle scale-up, transparent behind
/// for Hero flights and vertical drag-to-dismiss) without horizontal jumps.
class GalleryMediaRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  GalleryMediaRoute({required this.page})
    : super(
        opaque: false,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fadeCurve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          final scaleCurve = CurvedAnimation(
            parent: animation,
            curve: Curves.fastOutSlowIn,
            reverseCurve: Curves.easeInCubic,
          );

          return FadeTransition(
            opacity: fadeCurve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(scaleCurve),
              child: child,
            ),
          );
        },
      );
}
