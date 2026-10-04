import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:animations/animations.dart';

/// Holds the source rect and color for the card-expand transition.
/// Set this before navigating so the route knows where to animate FROM.
class CardExpandTransitionData {
  static Rect? sourceRect;
  static Color? sourceColor;
}

CustomTransitionPage buildCardExpandTransitionPage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 500),
    reverseTransitionDuration: const Duration(milliseconds: 400),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final sourceRect = CardExpandTransitionData.sourceRect;
      final sourceColor = CardExpandTransitionData.sourceColor;

      // Fallback for direct browser URL navigation / web page reload
      if (sourceRect == null) {
        return SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: SharedAxisTransitionType.scaled,
          child: child,
        );
      }

      final isForward = animation.status == AnimationStatus.forward ||
          animation.status == AnimationStatus.completed;

      final curve = isForward
          ? const Cubic(0.05, 0.7, 0.1, 1.0)
          : Curves.easeInOutCubic;

      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: curve,
        reverseCurve: Curves.easeInOutCubic,
      );

      final size = MediaQuery.of(context).size;
      final fullScreenRect = Offset.zero & size;

      return AnimatedBuilder(
        animation: Listenable.merge([curvedAnimation, secondaryAnimation]),
        builder: (context, _) {
          final t = curvedAnimation.value;
          final secT = secondaryAnimation.value;

          // When primary animation is complete and no secondary animation is running,
          // render child cleanly without any clipping, stack or offsets
          if (t >= 0.999 && secT <= 0.001) {
            return child;
          }

          // If secondary animation is active (e.g. Settings screen opening on top),
          // apply subtle horizontal slide-and-fade matching Settings slide-in
          if (t >= 0.999 && secT > 0.001) {
            return Transform.translate(
              offset: Offset(-secT * size.width * 0.25, 0),
              child: Opacity(
                opacity: (1.0 - (secT * 0.4)).clamp(0.0, 1.0),
                child: child,
              ),
            );
          }

          // Card expand / contract animation:
          // Interpolate bounding box from card to full screen
          final currentRect = Rect.lerp(sourceRect, fullScreenRect, t)!;
          final radius = Tween<double>(begin: 16.0, end: 0.0).transform(t);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Subtle background dimming of the underlying list
              Positioned.fill(
                child: Opacity(
                  opacity: (t * 0.25).clamp(0.0, 0.25),
                  child: const ColoredBox(color: Colors.black),
                ),
              ),

              // Expanding container
              Positioned(
                left: currentRect.left,
                top: currentRect.top,
                width: currentRect.width,
                height: currentRect.height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Solid background matching theme so no transparent void
                      Positioned.fill(
                        child: ColoredBox(
                          color: Theme.of(context).scaffoldBackgroundColor,
                        ),
                      ),

                      // 2. Subtle card color wash during early expansion
                      if (sourceColor != null)
                        Positioned.fill(
                          child: Opacity(
                            opacity: ((1.0 - t) * 1.2).clamp(0.0, 1.0),
                            child: ColoredBox(
                              color: sourceColor.withValues(alpha: 0.06),
                            ),
                          ),
                        ),

                      // 3. Destination screen fixed at FULL SCREEN size
                      // Pinned to the screen coordinates (-currentRect.left, -currentRect.top)
                      // so the layout NEVER changes dimensions, giving 60 FPS buttery smoothness!
                      Positioned(
                        left: -currentRect.left,
                        top: -currentRect.top,
                        width: size.width,
                        height: size.height,
                        child: Opacity(
                          opacity: (t * 1.8).clamp(0.0, 1.0),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
