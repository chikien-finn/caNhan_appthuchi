import 'package:flutter/material.dart';
import 'theme.dart';

class HomeStyle {
  HomeStyle._();

  static BoxDecoration summaryCardDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        colors: isDark
            ? const [Color(0xFF0F3D39), Color(0xFF132A2E)]
            : const [Color(0xFF0F766E), Color(0xFF115E59)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
    );
  }

  static const TextStyle summaryLabel = TextStyle(
    color: Colors.white70,
    fontSize: 13,
  );

  static const TextStyle summaryBalance = TextStyle(
    color: Colors.white,
    fontSize: 24,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle summarySubAmount = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static TextStyle txAmountStyle(bool isIncome) {
    return TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: isIncome ? AppColors.income : AppColors.expense,
    );
  }

  static BoxDecoration categoryIconDecoration(int colorValue) {
    return BoxDecoration(
      color: Color(colorValue).withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(12),
    );
  }

  static BoxDecoration scanDropzoneDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.primary.withValues(alpha: 0.45),
        width: 1.5,
      ),
    );
  }
}
