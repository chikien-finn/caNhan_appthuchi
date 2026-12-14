import 'package:flutter/material.dart';

class CommonStyle {
  CommonStyle._();

  static const double pagePadding = 16.0;
  static const double cardPadding = 14.0;
  static const double gapXs = 6.0;
  static const double gapSm = 10.0;
  static const double gapMd = 14.0;
  static const double gapLg = 20.0;

  static const EdgeInsets screenPadding = EdgeInsets.all(pagePadding);
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(16, 8, 16, 96);

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle subtleCaption = TextStyle(
    fontSize: 12,
    color: Colors.grey,
  );

  static ButtonStyle primaryButtonStyle(BuildContext context) {
    return FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
