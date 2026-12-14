import 'package:decimal/decimal.dart';
import '../../core/math/money_math.dart';
import 'category_model.dart';

class TransactionModel {
  final int? id;
  final TransactionType type;
  final int categoryId;
  final String? categoryName;
  final int? categoryIconCode;
  final int? categoryColorValue;
  final Decimal amount;
  final String currencyCode;
  final Decimal exchangeRate;
  final Decimal baseAmount;
  final String note;
  final DateTime txDate;
  final DateTime createdAt;

  const TransactionModel({
    this.id,
    required this.type,
    required this.categoryId,
    this.categoryName,
    this.categoryIconCode,
    this.categoryColorValue,
    required this.amount,
    required this.currencyCode,
    required this.exchangeRate,
    required this.baseAmount,
    required this.note,
    required this.txDate,
    required this.createdAt,
  });

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: map['id'] as int?,
      type: TransactionType.fromValue(map['type'] as String),
      categoryId: map['category_id'] as int,
      categoryName: map['category_name'] as String?,
      categoryIconCode: map['category_icon_code'] as int?,
      categoryColorValue: map['category_color_value'] as int?,
      amount: MoneyMath.parseOrZero(map['amount_text'] as String?),
      currencyCode: map['currency_code'] as String,
      exchangeRate: MoneyMath.parseOrZero(map['exchange_rate_text'] as String?),
      baseAmount: MoneyMath.parseOrZero(map['base_amount_text'] as String?),
      note: (map['note'] as String?) ?? '',
      txDate: DateTime.fromMillisecondsSinceEpoch(map['tx_date'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      if (id != null) 'id': id,
      'type': type.value,
      'category_id': categoryId,
      'amount_text': amount.toString(),
      'currency_code': currencyCode,
      'exchange_rate_text': exchangeRate.toString(),
      'base_amount_text': baseAmount.toString(),
      'base_amount_scaled': MoneyMath.toScaledInt(baseAmount),
      'note': note,
      'tx_date': txDate.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}

class TransactionFilter {
  final String? keyword;
  final TransactionType? type;
  final int? categoryId;
  final String? currencyCode;
  final DateTime? fromDate;
  final DateTime? toDate;
  final Decimal? minBaseAmount;
  final Decimal? maxBaseAmount;

  const TransactionFilter({
    this.keyword,
    this.type,
    this.categoryId,
    this.currencyCode,
    this.fromDate,
    this.toDate,
    this.minBaseAmount,
    this.maxBaseAmount,
  });

  bool get isEmpty =>
      (keyword == null || keyword!.trim().isEmpty) &&
      type == null &&
      categoryId == null &&
      currencyCode == null &&
      fromDate == null &&
      toDate == null &&
      minBaseAmount == null &&
      maxBaseAmount == null;

  TransactionFilter copyWith({
    String? keyword,
    TransactionType? type,
    int? categoryId,
    String? currencyCode,
    DateTime? fromDate,
    DateTime? toDate,
    Decimal? minBaseAmount,
    Decimal? maxBaseAmount,
    bool clearType = false,
    bool clearCategory = false,
    bool clearCurrency = false,
    bool clearDates = false,
    bool clearAmountRange = false,
  }) {
    return TransactionFilter(
      keyword: keyword ?? this.keyword,
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      currencyCode:
          clearCurrency ? null : (currencyCode ?? this.currencyCode),
      fromDate: clearDates ? null : (fromDate ?? this.fromDate),
      toDate: clearDates ? null : (toDate ?? this.toDate),
      minBaseAmount:
          clearAmountRange ? null : (minBaseAmount ?? this.minBaseAmount),
      maxBaseAmount:
          clearAmountRange ? null : (maxBaseAmount ?? this.maxBaseAmount),
    );
  }
}

class TransactionSummary {
  final Decimal totalIncome;
  final Decimal totalExpense;
  final int totalCount;

  const TransactionSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.totalCount,
  });

  Decimal get netBalance => totalIncome - totalExpense;
}
