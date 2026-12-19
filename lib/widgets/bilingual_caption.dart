import 'package:flutter/material.dart';

class BilingualCaption extends StatelessWidget {
  const BilingualCaption({
    super.key,
    required this.english,
    required this.arabic,
    this.englishStyle,
    this.arabicStyle,
    this.align = TextAlign.center,
    this.gap = 4,
  });

  final String english;
  final String arabic;
  final TextStyle? englishStyle;
  final TextStyle? arabicStyle;
  final TextAlign align;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          english,
          textAlign: align,
          textDirection: TextDirection.ltr,
          style: englishStyle,
        ),
        SizedBox(height: gap),
        Text(
          arabic,
          textAlign: align,
          textDirection: TextDirection.rtl,
          style: arabicStyle ?? englishStyle,
        ),
      ],
    );
  }
}
