import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/categories.dart';
import '../constants/category_icons.dart';
import '../constants/category_style.dart';
import 'category_status.dart';

class CategoryShapeBadge extends StatelessWidget {
  const CategoryShapeBadge({
    super.key,
    required this.category,
    required this.size,
    this.selected = false,
    this.percent,
    this.badgeColor,
  });

  final ExpenseCategory category;
  final double size;
  final bool selected;
  final int? percent;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final kind = categoryShapeKind(category.resolvedShapeIndex);
    final svg = categoryIconSvg(category.resolvedIconKey).replaceAll(
      '{{C}}',
      '#ffffff',
    );
    final glyph = size * 0.60;
    final shape = CustomPaint(
      painter: _ShapeShadowPainter(kind: kind, elevation: selected ? 4 : 2),
      child: ClipPath(
        clipper: _ShapeClipper(kind),
        child: ColoredBox(
          color: category.color,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: SizedBox(
                width: glyph,
                height: glyph,
                child: SvgPicture.string(svg, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );

    Widget body = AnimatedScale(
      scale: selected ? 1.12 : 1,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: shape,
    );

    if (percent != null) {
      body = Stack(
        clipBehavior: Clip.none,
        children: [
          body,
          Positioned(
            top: -6,
            right: -8,
            child: Container(
              constraints: const BoxConstraints(minWidth: 22, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: badgeColor ?? category.color,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 1,
                ),
              ),
              child: Text(
                '$percent%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return fadeIfCategoryUnavailable(category.id, body);
  }
}

class _ShapeClipper extends CustomClipper<Path> {
  const _ShapeClipper(this.kind);

  final CategoryShapeKind kind;

  @override
  Path getClip(Size size) {
    return categoryShapePath(kind, Offset.zero & size);
  }

  @override
  bool shouldReclip(covariant _ShapeClipper oldClipper) => oldClipper.kind != kind;
}

class _ShapeShadowPainter extends CustomPainter {
  const _ShapeShadowPainter({required this.kind, required this.elevation});

  final CategoryShapeKind kind;
  final double elevation;

  @override
  void paint(Canvas canvas, Size size) {
    final path = categoryShapePath(kind, Offset.zero & size);
    canvas.drawShadow(path, const Color(0x8A000000), elevation, false);
  }

  @override
  bool shouldRepaint(covariant _ShapeShadowPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.elevation != elevation;
  }
}

class CategoryShapeTile extends StatelessWidget {
  const CategoryShapeTile({
    super.key,
    required this.category,
    required this.size,
    this.percent,
    this.badgeColor,
    this.selected = false,
    this.showLabel = true,
    this.maxLabelLines = 2,
    this.onTap,
    this.onLongPress,
  });

  final ExpenseCategory category;
  final double size;
  final int? percent;
  final Color? badgeColor;
  final bool selected;
  final bool showLabel;
  final int maxLabelLines;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final off = isCategoryUnavailable(category.id);
    return Semantics(
      button: true,
      label: category.label(context),
      child: GestureDetector(
        onTap: off
            ? () => showCategoryUnavailableMessage(context)
            : onTap,
        onLongPress: off
            ? () => showCategoryUnavailableMessage(context)
            : onLongPress,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size < 52 ? 52 : size,
              height: size < 52 ? 52 : size,
              child: Center(
                child: CategoryShapeBadge(
                  category: category,
                  size: size,
                  selected: selected,
                  percent: percent,
                  badgeColor: badgeColor,
                ),
              ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 4),
              SizedBox(
                width: size + 36,
                child: CategoryNameLine(
                  name: category.shortLabel(context),
                  categoryId: category.id,
                  maxLines: maxLabelLines,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: muted,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
