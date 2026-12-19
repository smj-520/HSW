import 'package:flutter/material.dart';

import '../constants/categories.dart';
import 'category_shape.dart';

class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.category,
    required this.size,
    this.percent,
    this.badgeColor,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final ExpenseCategory category;
  final double size;
  final int? percent;
  final Color? badgeColor;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return CategoryShapeTile(
      category: category,
      size: size,
      percent: percent,
      badgeColor: badgeColor,
      selected: selected,
      showLabel: true,
      maxLabelLines: 1,
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
