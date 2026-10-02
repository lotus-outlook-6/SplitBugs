import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';

class CategoryIconWidget extends StatelessWidget {
  final ExpenseItem? item;
  final double size;
  final bool showBackground;

  const CategoryIconWidget({
    Key? key,
    this.item,
    this.size = 24.0,
    this.showBackground = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (item == null) {
      return Container(
        width: size * 1.8,
        height: size * 1.8,
        decoration: showBackground ? BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ) : null,
        child: Center(
          child: Icon(
            Icons.receipt_long,
            color: Colors.grey.shade600,
            size: size,
          ),
        ),
      );
    }

    final category = ExpenseCategory.getCategoryForItem(item!);
    final color = category?.color ?? AppTheme.brandColor;

    final iconWidget = SvgPicture.asset(
      item!.svgPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        showBackground ? color : Colors.white,
        BlendMode.srcIn,
      ),
    );

    if (!showBackground) {
      return iconWidget;
    }

    return Container(
      width: size * 1.8,
      height: size * 1.8,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Center(child: iconWidget),
    );
  }
}
