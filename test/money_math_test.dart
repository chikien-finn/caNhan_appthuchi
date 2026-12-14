import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/core/math/money_math.dart';

void main() {
  group('MoneyMath precision tests', () {
    test('0.1 + 0.2 equals exact 0.3 without floating-point error', () {
      final a = MoneyMath.tryParse('0.1')!;
      final b = MoneyMath.tryParse('0.2')!;
      expect(a + b, Decimal.parse('0.3'));
    });

    test('mulDiv preserves exact rational value without intermediate rounding', () {
      // (10,000,000 / 26) * 26 must equal exactly 10,000,000
      final res = MoneyMath.mulDiv(
        Decimal.fromInt(10000000),
        Decimal.fromInt(26),
        Decimal.fromInt(26),
      );
      expect(res, Decimal.fromInt(10000000));
    });

    test('formatDecimal keeps decimal digits without forced rounding', () {
      final val = Decimal.parse('1234567.89125');
      expect(MoneyMath.formatDecimal(val, symbol: '₫'), '1,234,567.89125 ₫');
    });

    test('handles very large numbers accurately', () {
      final big1 = Decimal.parse('999999999999999.123456');
      final big2 = Decimal.parse('0.876544');
      expect(big1 + big2, Decimal.parse('1000000000000000'));
    });
  });
}
