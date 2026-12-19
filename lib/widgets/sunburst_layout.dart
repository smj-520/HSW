import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/categories.dart';
import '../constants/category_icons.dart';
import '../constants/category_style.dart';
import 'category_status.dart';

class SunburstSlots {
  const SunburstSlots({
    required this.center,
    required this.donutRadius,
    required this.donutStroke,
    required this.donutOuter,
    required this.iconSize,
    required this.showLabels,
    required this.points,
    this.orbitRadii = const [],
  });

  final Offset center;
  final double donutRadius;
  final double donutStroke;
  final double donutOuter;
  final double iconSize;
  final bool showLabels;
  final List<Offset> points;
  final List<double> orbitRadii;
}

SunburstSlots computeSunburstSlots({
  required Size size,
  required int count,
}) {
  final center = Offset(size.width / 2, size.height / 2);
  final half = math.min(size.width, size.height) / 2;
  var iconSize = count > 20 ? 40.0 : 46.0;

  int innerCountFor(int n) {
    if (n <= 8) return 0;
    if (n <= 14) return (n * 0.4).round().clamp(4, n - 5);
    return (n * 0.38).round().clamp(6, n ~/ 2);
  }

  List<Offset> pointsFor(double icon, int innerN) {
    final maxR = half - icon / 2 - 6;
    final donutOuter = maxR * 0.38;
    final innerR = innerN == 0
        ? maxR
        : (donutOuter + icon * 0.85).clamp(donutOuter + icon * 0.7, maxR - icon - 8);
    final outerR = maxR;
    final outerN = count - innerN;
    final pts = <Offset>[];
    if (innerN > 0) {
      for (var i = 0; i < innerN; i++) {
        final a = sunburstAngleRad(i, innerN);
        pts.add(sunburstOffset(center: center, radius: innerR, angleRad: a));
      }
    }
    final outerOffset = outerN == 0 ? 0.0 : math.pi / outerN;
    for (var i = 0; i < outerN; i++) {
      final a = sunburstAngleRad(i, outerN) + outerOffset;
      pts.add(sunburstOffset(center: center, radius: outerR, angleRad: a));
    }
    return pts;
  }

  bool fits(List<Offset> pts, double icon) {
    if (count < 2) return true;
    final need = icon + 6;
    for (var i = 0; i < pts.length; i++) {
      for (var j = i + 1; j < pts.length; j++) {
        if ((pts[i] - pts[j]).distance < need) return false;
      }
    }
    return true;
  }

  var innerN = innerCountFor(count);
  var points = pointsFor(iconSize, innerN);
  for (var step = 0; step < 40 && !fits(points, iconSize); step++) {
    if (iconSize > 36) {
      iconSize -= 2;
    } else if (innerN > 3 && count - innerN > 5) {
      innerN -= 1;
    } else {
      break;
    }
    points = pointsFor(iconSize, innerN);
  }

  final maxR = half - iconSize / 2 - 6;
  final donutOuter = maxR * 0.38;
  final donutStroke = (donutOuter * 0.22).clamp(10.0, 18.0);
  final donutRadius = donutOuter - donutStroke / 2;
  final innerR = innerN == 0
      ? maxR
      : (donutOuter + iconSize * 0.85).clamp(donutOuter + iconSize * 0.7, maxR - iconSize - 8);
  final orbits = innerN == 0 ? [maxR] : [innerR, maxR];

  return SunburstSlots(
    center: center,
    donutRadius: donutRadius,
    donutStroke: donutStroke,
    donutOuter: donutOuter,
    iconSize: iconSize,
    showLabels: false,
    points: points,
    orbitRadii: orbits,
  );
}

class SunburstRayPainter extends CustomPainter {
  const SunburstRayPainter({
    required this.slots,
    required this.categories,
    required this.progress,
    required this.guideColor,
  });

  final SunburstSlots slots;
  final List<ExpenseCategory> categories;
  final List<double> progress;
  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = true
      ..color = guideColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final r in slots.orbitRadii) {
      canvas.drawCircle(slots.center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SunburstRayPainter oldDelegate) {
    return oldDelegate.slots != slots || oldDelegate.guideColor != guideColor;
  }
}

class CategoryOrbitIcon extends StatelessWidget {
  const CategoryOrbitIcon({
    super.key,
    required this.category,
    required this.size,
    this.selected = false,
    this.usage,
    this.onTap,
    this.onLongPress,
  });

  final ExpenseCategory category;
  final double size;
  final bool selected;
  final double? usage;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final svg = categoryIconSvg(category.resolvedIconKey).replaceAll(
      '{{C}}',
      '#ffffff',
    );
    final glyph = size * 0.46;
    final hit = size < 48 ? 48.0 : size;
    return Semantics(
      button: true,
      label: isCategoryUnavailable(category.id)
          ? '${category.label(context)}. Unavailable'
          : category.label(context),
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        behavior: HitTestBehavior.opaque,
        child: fadeIfCategoryUnavailable(
          category.id,
          SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: CustomPaint(
                painter: _OrbitIconPainter(
                  color: category.color,
                  selected: selected,
                  usage: usage,
                  ring: Theme.of(context).colorScheme.surface,
                ),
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
          ),
          ),
        ),
      ),
    );
  }
}

class _OrbitIconPainter extends CustomPainter {
  const _OrbitIconPainter({
    required this.color,
    required this.selected,
    required this.usage,
    required this.ring,
  });

  final Color color;
  final bool selected;
  final double? usage;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(c, r - 1, Paint()..color = ring);
    canvas.drawCircle(c, r - 3.5, Paint()..color = color);

    final trackR = r - 1.6;
    canvas.drawCircle(
      c,
      trackR,
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    final t = (usage ?? 0).clamp(0.0, 1.0);
    if (t > 0.02) {
      final arcColor = t >= 1
          ? const Color(0xFFE24B4A)
          : t >= 0.8
              ? const Color(0xFFE0A100)
              : const Color(0xFF3DDC84);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: trackR),
        -math.pi / 2,
        math.pi * 2 * t,
        false,
        Paint()
          ..isAntiAlias = true
          ..color = arcColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
    if (selected) {
      canvas.drawCircle(
        c,
        r - 0.8,
        Paint()
          ..isAntiAlias = true
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitIconPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.selected != selected ||
        oldDelegate.usage != usage ||
        oldDelegate.ring != ring;
  }
}

class SunburstCategoryLayer extends StatelessWidget {
  const SunburstCategoryLayer({
    super.key,
    required this.categories,
    required this.slots,
    required this.progress,
    required this.selectedId,
    required this.percents,
    required this.badgeColors,
    required this.onTap,
    required this.onLongPress,
  });

  final List<ExpenseCategory> categories;
  final SunburstSlots slots;
  final List<double> progress;
  final String? selectedId;
  final Map<String, int?> percents;
  final Map<String, Color?> badgeColors;
  final ValueChanged<ExpenseCategory> onTap;
  final ValueChanged<ExpenseCategory>? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < categories.length && i < slots.points.length; i++)
          _placed(context, i),
      ],
    );
  }

  Widget _placed(BuildContext context, int i) {
    final cat = categories[i];
    final t = i < progress.length ? progress[i].clamp(0.0, 1.0) : 1.0;
    final pos = Offset.lerp(slots.center, slots.points[i], t)!;
    final scale = 0.2 + 0.8 * t;
    final hit = slots.iconSize < 48 ? 48.0 : slots.iconSize;
    final pct = percents[cat.id];
    return Positioned(
      left: pos.dx - hit / 2,
      top: pos.dy - hit / 2,
      width: hit,
      height: hit,
      child: IgnorePointer(
        ignoring: t < 0.4,
        child: Opacity(
          opacity: t,
          child: Transform.scale(
            scale: scale,
            child: CategoryOrbitIcon(
              category: cat,
              size: slots.iconSize,
              selected: selectedId == cat.id,
              usage: pct == null ? null : (pct / 100).clamp(0.0, 1.0),
              onTap: () {
                if (isCategoryUnavailable(cat.id)) {
                  showCategoryUnavailableMessage(context);
                  return;
                }
                onTap(cat);
              },
              onLongPress: () {
                if (isCategoryUnavailable(cat.id)) {
                  showCategoryUnavailableMessage(context);
                  return;
                }
                onLongPress?.call(cat);
              },
            ),
          ),
        ),
      ),
    );
  }
}
