import 'dart:async';
import 'package:flutter/material.dart';

/// Shared left-to-right striped shimmer skeleton primitives used during
/// the 1.6s pull-to-refresh skeleton pass on Groups and Activity lists.
class ShimmerStripeOverlay extends StatefulWidget {
  final Widget child;
  final BorderRadius borderRadius;

  const ShimmerStripeOverlay({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  State<ShimmerStripeOverlay> createState() => _ShimmerStripeOverlayState();
}

class _ShimmerStripeOverlayState extends State<ShimmerStripeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stripeColor = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.white.withValues(alpha: 0.65);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  // Smooth single diagonal shimmer beam sweeping strictly left -> right
                  final sweep = -1.6 + 3.2 * _controller.value;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(sweep - 0.75, -0.35),
                        end: Alignment(sweep + 0.75, 0.35),
                        colors: [
                          Colors.transparent,
                          stripeColor.withValues(alpha: isDark ? 0.045 : 0.28),
                          stripeColor,
                          stripeColor.withValues(alpha: isDark ? 0.045 : 0.28),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShimmerBone extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const ShimmerBone({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.075)
            : Colors.black.withValues(alpha: 0.065),
        borderRadius: borderRadius,
      ),
    );
  }
}

class GroupSkeletonCard extends StatelessWidget {
  const GroupSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      child: const ShimmerStripeOverlay(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShimmerBone(
                    width: 52,
                    height: 52,
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ShimmerBone(width: 140, height: 18),
                  ),
                  SizedBox(width: 12),
                  ShimmerBone(
                    width: 24,
                    height: 24,
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ],
              ),
              SizedBox(height: 20),
              ShimmerBone(width: 92, height: 14),
              SizedBox(height: 10),
              Row(
                children: [
                  ShimmerBone(
                    width: 30,
                    height: 30,
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                  ),
                  SizedBox(width: 6),
                  ShimmerBone(
                    width: 30,
                    height: 30,
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                  ),
                  SizedBox(width: 6),
                  ShimmerBone(
                    width: 30,
                    height: 30,
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivityTabSkeletonCard extends StatelessWidget {
  const ActivityTabSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: const ShimmerStripeOverlay(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBone(
                width: 48,
                height: 48,
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.55,
                            child: ShimmerBone(height: 16),
                          ),
                        ),
                        SizedBox(width: 12),
                        ShimmerBone(
                          width: 18,
                          height: 18,
                          borderRadius: BorderRadius.all(Radius.circular(5)),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.92,
                      child: ShimmerBone(height: 13),
                    ),
                    SizedBox(height: 7),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.58,
                      child: ShimmerBone(height: 13),
                    ),
                    SizedBox(height: 10),
                    ShimmerBone(width: 72, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivitySkeletonCard extends StatelessWidget {
  final bool isFirst;
  final bool isLast;

  const ActivitySkeletonCard({
    super.key,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(16) : Radius.zero,
      bottom: isLast ? const Radius.circular(16) : Radius.zero,
    );

    return ShimmerStripeOverlay(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: radius,
          border: Border(
            top: isFirst ? BorderSide(color: theme.dividerColor) : BorderSide.none,
            left: BorderSide(color: theme.dividerColor),
            right: BorderSide(color: theme.dividerColor),
            bottom: BorderSide(color: theme.dividerColor),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: const Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ShimmerBone(width: 24, height: 10),
                SizedBox(height: 5),
                ShimmerBone(width: 20, height: 16),
              ],
            ),
            SizedBox(width: 14),
            ShimmerBone(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBone(width: 145, height: 14),
                  SizedBox(height: 7),
                  ShimmerBone(width: 102, height: 11),
                ],
              ),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShimmerBone(width: 66, height: 11),
                SizedBox(height: 6),
                ShimmerBone(width: 52, height: 13),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradually reveals a card one-by-one over its skeleton slot using a staggered
/// delay (`index * 85ms` capped so long lists feel responsive).
class StaggeredRevealCard extends StatefulWidget {
  final int index;
  final Widget child;
  final Widget? skeletonPlaceholder;

  const StaggeredRevealCard({
    super.key,
    required this.index,
    required this.child,
    this.skeletonPlaceholder,
  });

  @override
  State<StaggeredRevealCard> createState() => _StaggeredRevealCardState();
}

class _StaggeredRevealCardState extends State<StaggeredRevealCard> {
  bool _revealed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, 10);
    final delayMs = (clampedIndex + 1) * 95;
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted) {
        setState(() => _revealed = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = widget.skeletonPlaceholder ?? const SizedBox.shrink();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOut,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      transitionBuilder: (child, anim) {
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: _revealed
          ? KeyedSubtree(key: const ValueKey('revealed'), child: widget.child)
          : KeyedSubtree(key: const ValueKey('skeleton'), child: placeholder),
    );
  }
}
