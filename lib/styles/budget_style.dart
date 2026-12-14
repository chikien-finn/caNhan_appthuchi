import 'package:flutter/material.dart';
import 'theme.dart';

class BudgetStyle {
  BudgetStyle._();

  static Color statusColor({
    required bool isExceeded,
    required bool isNearLimit,
  }) {
    if (isExceeded) return AppColors.expense;
    if (isNearLimit) return AppColors.warning;
    return AppColors.income;
  }

  static const TextStyle percentBadgeText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );

  static BoxDecoration statusBadgeDecoration(Color color) {
    return BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
    );
  }
}
