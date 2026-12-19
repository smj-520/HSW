import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../services/app_i18n.dart';

const double kUnavailableCategoryOpacity = 0.45;

class UnavailableTag extends StatelessWidget {
  const UnavailableTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      AppI18n.t(context, en: 'Unavailable', ar: 'غير متاح'),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Color(0xFF8A8F8A),
      ),
    );
  }
}

class CategoryNameLine extends StatelessWidget {
  const CategoryNameLine({
    super.key,
    required this.name,
    required this.categoryId,
    this.style,
    this.maxLines = 2,
    this.textAlign,
  });

  final String name;
  final String? categoryId;
  final TextStyle? style;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final off = isCategoryUnavailable(categoryId);
    final text = Text(
      name,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: off
          ? (style ?? const TextStyle()).copyWith(color: const Color(0xFF8A8F8A))
          : style,
    );
    if (!off) return text;
    final centered = textAlign == TextAlign.center;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Opacity(opacity: kUnavailableCategoryOpacity, child: text),
        const UnavailableTag(),
      ],
    );
  }
}

Widget fadeIfCategoryUnavailable(String? categoryId, Widget child) {
  if (!isCategoryUnavailable(categoryId)) return child;
  return Opacity(opacity: kUnavailableCategoryOpacity, child: child);
}

void showCategoryUnavailableMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        AppI18n.t(
          context,
          en: 'This category is no longer available.',
          ar: 'هذه الفئة لم تعد متاحة.',
        ),
      ),
    ),
  );
}
