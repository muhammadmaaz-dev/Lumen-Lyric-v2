import 'package:flutter/material.dart';

/// Single-stage, overshoot-free gallery modal transition.
/// Smoothly fades and scales directly from the tapped tile's alignment
/// into the exact final full-screen viewport, and symmetrically reverses on close.
class GalleryMediaRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  final Alignment originAlignment;

  GalleryMediaRoute({
    required this.page,
    this.originAlignment = Alignment.center,
  }) : super(
         opaque: false,
         barrierDismissible: false,
         barrierColor: Colors.transparent,
         transitionDuration: const Duration(milliseconds: 240),
         reverseTransitionDuration: const Duration(milliseconds: 210),
         pageBuilder: (context, animation, secondaryAnimation) => page,
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final reducedMotion = MediaQuery.disableAnimationsOf(context);
           if (reducedMotion) return child;

           final curve = CurvedAnimation(
             parent: animation,
             curve: Curves.easeOutCubic,
             reverseCurve: Curves.easeInCubic,
           );

           return FadeTransition(
             opacity: curve,
             child: ScaleTransition(
               alignment: originAlignment,
               scale: Tween<double>(begin: 0.88, end: 1.0).animate(curve),
               child: child,
             ),
           );
         },
       );
}
