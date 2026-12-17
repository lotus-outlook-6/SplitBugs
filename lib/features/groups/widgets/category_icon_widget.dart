import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';

class CategoryIconWidget extends StatelessWidget {
  final ExpenseItem? item;
  final double size;
  final bool showBackground;
  final Color? iconColor;
  final double? containerSize;
  final double borderRadius;
  final BoxBorder? border;
  final bool animate;
  final bool isPayment;

  const CategoryIconWidget({
    Key? key,
    this.item,
    this.size = 24.0,
    this.showBackground = true,
    this.iconColor,
    this.containerSize,
    this.borderRadius = 12.0,
    this.border,
    this.animate = false,
    this.isPayment = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final effectiveSize = containerSize ?? (size * 1.8);

    if (isPayment) {
      return Container(
        width: effectiveSize,
        height: effectiveSize,
        decoration: showBackground
            ? BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(borderRadius),
                border: border ?? Border.all(color: Colors.grey.shade300),
              )
            : null,
        child: Center(
          child: Icon(
            Icons.check_circle,
            color: const Color(0xFF10B981),
            size: size,
          ),
        ),
      );
    }

    if (!animate) {
      if (item == null) {
        return Container(
          width: effectiveSize,
          height: effectiveSize,
          decoration: showBackground
              ? BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: border ?? Border.all(color: Colors.grey.shade300),
                )
              : null,
          child: Center(
            child: Icon(
              Icons.description_outlined,
              color: const Color(0xFF5A67D8),
              size: size,
            ),
          ),
        );
      }

      final category = ExpenseCategory.getCategoryForItem(item!);
      final color = category?.color ?? AppTheme.brandColor;
      final effectiveIconColor = iconColor ?? color;

      final iconWidget = item!.iconData != null
          ? Icon(
              item!.iconData,
              size: size,
              color: effectiveIconColor,
            )
          : SvgPicture.asset(
              item!.svgPath,
              width: size,
              height: size,
              colorFilter: ColorFilter.mode(
                effectiveIconColor,
                BlendMode.srcIn,
              ),
            );

      if (!showBackground) {
        return iconWidget;
      }

      return Container(
        width: effectiveSize,
        height: effectiveSize,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(borderRadius),
          border: border ?? Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Center(child: iconWidget),
      );
    }

    final category = item != null ? ExpenseCategory.getCategoryForItem(item!) : null;
    final color = category?.color ?? AppTheme.brandColor;
    final effectiveIconColor = iconColor ?? color;

    final Widget innerIcon = item == null
        ? Icon(
            Icons.description_outlined,
            key: const ValueKey('__default_description_icon__'),
            color: const Color(0xFF5A67D8),
            size: size,
          )
        : (item!.iconData != null
            ? Icon(
                item!.iconData,
                key: ValueKey('${item!.svgPath}_${item!.name}'),
                color: effectiveIconColor,
                size: size,
              )
            : SvgPicture.asset(
                item!.svgPath,
                key: ValueKey('${item!.svgPath}_${item!.name}'),
                width: size,
                height: size,
                colorFilter: ColorFilter.mode(
                  effectiveIconColor,
                  BlendMode.srcIn,
                ),
              ));

    final Widget animatedIcon = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slideAnimation = Tween<Offset>(
          begin: const Offset(0.0, 0.65), // rises up from down
          end: Offset.zero,
        ).animate(animation);

        return SlideTransition(
          position: slideAnimation,
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
      child: Center(
        key: ValueKey(item == null ? '__default__' : '${item!.svgPath}_${item!.name}'),
        child: innerIcon,
      ),
    );

    if (!showBackground) {
      return animatedIcon;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      width: effectiveSize,
      height: effectiveSize,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: item == null ? Colors.grey.shade50 : color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ??
            Border.all(
              color: item == null ? Colors.grey.shade300 : color.withValues(alpha: 0.3),
            ),
      ),
      child: animatedIcon,
    );
  }
}
