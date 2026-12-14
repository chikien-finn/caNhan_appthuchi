import 'package:flutter/material.dart';
import 'theme.dart';

class SalaryStyle {
  SalaryStyle._();

  static const TextStyle resultBigAmount = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.income,
  );

  static const TextStyle breakdownLabel = TextStyle(
    fontSize: 13.5,
  );

  static const TextStyle breakdownValue = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle guideTermTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle guideBody = TextStyle(
    fontSize: 14,
    height: 1.5,
  );

  static BoxDecoration highlightBox(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark
          ? AppColors.primary.withValues(alpha: 0.18)
          : AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: AppColors.primary.withValues(alpha: 0.3),
      ),
    );
  }
}
