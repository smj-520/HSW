import 'package:flutter/material.dart';

class HomeTutorialStatus {
  static const completed = 'completed';
  static const skipped = 'skipped';
}

bool homeTutorialShouldShow({
  required String? status,
  required DateTime? createdAt,
  required DateTime now,
}) {
  if (status == HomeTutorialStatus.completed ||
      status == HomeTutorialStatus.skipped) {
    return false;
  }
  if (createdAt == null) return false;
  final age = now.toUtc().difference(createdAt.toUtc());
  if (age > const Duration(hours: 24)) return false;
  return true;
}

Rect placeTutorialCard({
  required Size screen,
  required Size cardSize,
  required Rect hole,
  required EdgeInsets safe,
}) {
  const gap = 36.0;
  const side = 16.0;
  final width = cardSize.width.clamp(0.0, screen.width - side * 2).toDouble();
  final height = cardSize.height;
  final minLeft = side;
  final maxLeft =
      (screen.width - width - side).clamp(minLeft, screen.width).toDouble();
  final left =
      ((screen.width - width) / 2).clamp(minLeft, maxLeft).toDouble();

  final minTop = safe.top + 8;
  final maxTop = (screen.height - safe.bottom - height - 8)
      .clamp(minTop, screen.height)
      .toDouble();

  double top;
  if (hole.center.dy >= screen.height * 0.5) {
    top = hole.top - gap - height;
  } else {
    top = hole.bottom + gap;
  }
  top = top.clamp(minTop, maxTop).toDouble();
  var rect = Rect.fromLTWH(left, top, width, height);

  if (rect.inflate(10).overlaps(hole)) {
    final above = hole.top - minTop;
    final below = screen.height - safe.bottom - hole.bottom;
    if (below >= above) {
      top = (hole.bottom + gap).clamp(minTop, maxTop).toDouble();
    } else {
      top = (hole.top - gap - height).clamp(minTop, maxTop).toDouble();
    }
    rect = Rect.fromLTWH(left, top, width, height);
  }
  return rect;
}
