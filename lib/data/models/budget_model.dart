import 'package:decimal/decimal.dart';
import '../../core/math/money_math.dart';

class BudgetModel {
  final int? id;
  final int categoryId;
  final String monthKey; // yyyy-MM
  final Decimal limitAmount;
  final int warningPercent;

  const BudgetModel({
    this.id,
    required this.categoryId,
    required this.monthKey,
    required this.limitAmount,
    this.warningPercent = 80,
  });

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    return BudgetModel(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      monthKey: map['month_key'] as String,
      limitAmount: MoneyMath.parseOrZero(map['limit_amount_text'] as String?),
      warningPercent: map['warning_percent'] as int? ?? 80,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'month_key': monthKey,
      'limit_amount_text': limitAmount.toString(),
      'warning_percent': warningPercent,
    };
  }
}

class BudgetStatusItem {
  final BudgetModel budget;
  final String categoryName;
  final int categoryIconCode;
  final int categoryColorValue;
  final Decimal spentAmount;

  const BudgetStatusItem({
    required this.budget,
    required this.categoryName,
    required this.categoryIconCode,
    required this.categoryColorValue,
    required this.spentAmount,
  });

  Decimal get remaining => budget.limitAmount - spentAmount;

  double get progressRatio {
    if (budget.limitAmount <= Decimal.zero) return 0;
    final ratio = MoneyMath.divide(
      spentAmount,
      budget.limitAmount,
      scaleOnInfinitePrecision: 4,
    );
    return ratio.toDouble();
  }

  bool get isExceeded => spentAmount > budget.limitAmount;

  bool get isNearLimit {
    if (budget.limitAmount <= Decimal.zero) return false;
    final threshold = MoneyMath.percentOf(
      budget.limitAmount,
      Decimal.fromInt(budget.warningPercent),
    );
    return !isExceeded && spentAmount >= threshold;
  }
}
