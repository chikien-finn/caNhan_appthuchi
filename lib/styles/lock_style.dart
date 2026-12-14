import 'package:flutter/material.dart';

class LockStyle {
  LockStyle._();

  static const TextStyle title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 14,
    color: Colors.grey,
  );

  static const TextStyle errorText = TextStyle(
    fontSize: 13,
    color: Colors.redAccent,
    fontWeight: FontWeight.w500,
  );

  static BoxDecoration pinDotDecoration(BuildContext context, bool filled) {
    final primary = Theme.of(context).colorScheme.primary;
    return BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? primary : Colors.transparent,
      border: Border.all(color: primary, width: 1.8),
    );
  }
}
