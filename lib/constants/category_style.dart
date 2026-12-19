import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

enum CategoryShapeKind {
  circle,
  roundedSquare,
  squircle,
  hexagon,
  diamond,
  teardrop,
  star8,
  shield,
  octagon,
  pentagon,
}

const List<String> kCustomCategoryIconKeys = [
  'star',
  'bolt',
  'leaf',
  'flame',
  'moon',
  'cloud',
  'gem',
  'heart',
  'music',
  'compass',
  'paw',
  'umbrella',
];

Color goldenAngleColor(int index) {
  final hue = (index * 137.5 + 10) % 360;
  return hslToColor(hue, 0.62, 0.48);
}

Color hslToColor(double hue, double sat, double light) {
  final h = hue % 360 / 360;
  final s = sat.clamp(0.0, 1.0);
  final l = light.clamp(0.0, 1.0);
  double f(double n) {
    final k = (n + h * 12) % 12;
    final a = s * math.min(l, 1 - l);
    return l - a * math.max(-1, math.min(k - 3, math.min(9 - k, 1)));
  }

  return Color.fromARGB(
    255,
    (f(0) * 255).round().clamp(0, 255),
    (f(8) * 255).round().clamp(0, 255),
    (f(4) * 255).round().clamp(0, 255),
  );
}

CategoryShapeKind categoryShapeKind(int index) {
  const kinds = CategoryShapeKind.values;
  final i = index < 0 ? 0 : index;
  return kinds[i % kinds.length];
}

int stableStyleIndex(String id) {
  var hash = 0;
  for (final code in id.codeUnits) {
    hash = 0x1fffffff & (hash * 31 + code);
  }
  return hash.abs();
}

String customIconKeyForIndex(int index) {
  return kCustomCategoryIconKeys[index.abs() % kCustomCategoryIconKeys.length];
}

Path categoryShapePath(CategoryShapeKind kind, Rect rect) {
  switch (kind) {
    case CategoryShapeKind.circle:
      return Path()..addOval(rect);
    case CategoryShapeKind.roundedSquare:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.28)));
    case CategoryShapeKind.squircle:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.46)));
    case CategoryShapeKind.hexagon:
      return _regularPolygon(rect, 6, math.pi / 6);
    case CategoryShapeKind.diamond:
      return _roundedDiamond(rect);
    case CategoryShapeKind.teardrop:
      return _teardrop(rect);
    case CategoryShapeKind.star8:
      return _star(rect, 8);
    case CategoryShapeKind.shield:
      return _shield(rect);
    case CategoryShapeKind.octagon:
      return _regularPolygon(rect, 8, math.pi / 8);
    case CategoryShapeKind.pentagon:
      return _regularPolygon(rect, 5, -math.pi / 2);
  }
}

Path _regularPolygon(Rect rect, int sides, double start) {
  final c = rect.center;
  final r = math.min(rect.width, rect.height) / 2;
  final path = Path();
  for (var i = 0; i < sides; i++) {
    final a = start + i * (math.pi * 2 / sides);
    final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  return path;
}

Path _roundedDiamond(Rect rect) {
  final c = rect.center;
  final r = math.min(rect.width, rect.height) / 2;
  final cut = r * 0.22;
  final path = Path();
  path.moveTo(c.dx, c.dy - r + cut);
  path.quadraticBezierTo(c.dx, c.dy - r, c.dx + cut, c.dy - r + cut);
  path.lineTo(c.dx + r - cut, c.dy - cut);
  path.quadraticBezierTo(c.dx + r, c.dy, c.dx + r - cut, c.dy + cut);
  path.lineTo(c.dx + cut, c.dy + r - cut);
  path.quadraticBezierTo(c.dx, c.dy + r, c.dx - cut, c.dy + r - cut);
  path.lineTo(c.dx - r + cut, c.dy + cut);
  path.quadraticBezierTo(c.dx - r, c.dy, c.dx - r + cut, c.dy - cut);
  path.close();
  return path;
}

Path _teardrop(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  final path = Path();
  path.moveTo(rect.left + w / 2, rect.top);
  path.cubicTo(
    rect.right,
    rect.top,
    rect.right,
    rect.top + h * 0.55,
    rect.left + w / 2,
    rect.bottom,
  );
  path.cubicTo(
    rect.left,
    rect.top + h * 0.55,
    rect.left,
    rect.top,
    rect.left + w / 2,
    rect.top,
  );
  path.close();
  return path;
}

Path _star(Rect rect, int points) {
  final c = rect.center;
  final outer = math.min(rect.width, rect.height) / 2;
  final inner = outer * 0.48;
  final path = Path();
  final step = math.pi / points;
  var a = -math.pi / 2;
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
    a += step;
  }
  path.close();
  return path;
}

Path _shield(Rect rect) {
  final path = Path();
  final w = rect.width;
  final h = rect.height;
  path.moveTo(rect.left + w * 0.12, rect.top + h * 0.12);
  path.lineTo(rect.left + w * 0.88, rect.top + h * 0.12);
  path.lineTo(rect.left + w * 0.88, rect.top + h * 0.52);
  path.quadraticBezierTo(
    rect.left + w * 0.88,
    rect.top + h * 0.82,
    rect.left + w / 2,
    rect.bottom,
  );
  path.quadraticBezierTo(
    rect.left + w * 0.12,
    rect.top + h * 0.82,
    rect.left + w * 0.12,
    rect.top + h * 0.52,
  );
  path.close();
  return path;
}

List<double> sunburstRadiusFactors(int count) {
  if (count <= 14) return const [0.68, 1.0];
  return const [0.68, 0.84, 1.0];
}

Offset sunburstOffset({
  required Offset center,
  required double radius,
  required double angleRad,
}) {
  return Offset(
    center.dx + radius * math.cos(angleRad),
    center.dy + radius * math.sin(angleRad),
  );
}

double sunburstAngleRad(int index, int count) {
  if (count <= 0) return -math.pi / 2;
  return -math.pi / 2 + index * (2 * math.pi / count);
}
