import 'package:decimal/decimal.dart';
import '../../core/math/money_math.dart';

class CurrencyModel {
  final String code;
  final String name;
  final String symbol;
  final Decimal rateToBase;
  final bool isDefault;

  const CurrencyModel({
    required this.code,
    required this.name,
    required this.symbol,
    required this.rateToBase,
    required this.isDefault,
  });

  factory CurrencyModel.fromMap(Map<String, Object?> map) {
    return CurrencyModel(
      code: map['code'] as String,
      name: map['name'] as String,
      symbol: map['symbol'] as String,
      rateToBase: MoneyMath.parseOrZero(map['rate_to_base'] as String?),
      isDefault: (map['is_default'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'code': code,
      'name': name,
      'symbol': symbol,
      'rate_to_base': rateToBase.toString(),
      'is_default': isDefault ? 1 : 0,
    };
  }
}
