import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/features/salary/salary_calculator.dart';

void main() {
  group('SalaryCalculator tests', () {
    test('Monthly salary with fractional days, OT, insurance and progressive tax', () {
      final res = SalaryCalculator.calculateMonthly(
        baseSalary: Decimal.fromInt(26000000),
        standardDays: Decimal.fromInt(26),
        actualDays: Decimal.parse('24.5'),
        hoursPerDay: Decimal.fromInt(8),
        otNormalHours: Decimal.fromInt(4),
        otWeekendHours: Decimal.fromInt(0),
        otHolidayHours: Decimal.fromInt(0),
        otNormalRate: Decimal.parse('1.5'),
        otWeekendRate: Decimal.fromInt(2),
        otHolidayRate: Decimal.fromInt(3),
        allowance: Decimal.fromInt(1000000),
        bonus: Decimal.zero,
        penalty: Decimal.zero,
        advance: Decimal.fromInt(2000000),
        applyInsurance: true,
        insuranceBaseSalary: Decimal.fromInt(26000000),
        bhxhPercent: Decimal.fromInt(8),
        bhytPercent: Decimal.parse('1.5'),
        bhtnPercent: Decimal.fromInt(1),
        applyTax: true,
        exemptOvertimeTax: true,
        personalDeduction: Decimal.fromInt(11000000),
        dependentDeduction: Decimal.fromInt(4400000),
        dependentsCount: 0,
      );

      // 26,000,000 / 26 * 24.5 = 24,500,000
      expect(res.regularPay, Decimal.fromInt(24500000));
      // Hourly = 1,000,000 / 8 = 125,000; 4h * 1.5 * 125,000 = 750,000
      expect(res.otPay, Decimal.fromInt(750000));
      // OT exempt = 4h * 0.5 * 125,000 = 250,000
      expect(res.otTaxExemptPart, Decimal.fromInt(250000));
      // Gross = 24,500,000 + 750,000 + 1,000,000 = 26,250,000
      expect(res.grossIncome, Decimal.fromInt(26250000));
      // Insurance 10.5% of 26,000,000 = 2,730,000
      expect(res.insuranceTotal, Decimal.fromInt(2730000));
      expect(res.finalTakeHome, res.netIncome - Decimal.fromInt(2000000));
    });

    test('Net to Gross conversion matches forward calculation accurately', () {
      final targetNet = Decimal.fromInt(25000000);
      final res = SalaryCalculator.calculateNetToGross(
        targetNet: targetNet,
        applyInsurance: true,
        customInsuranceBase: null,
        bhxhPercent: Decimal.fromInt(8),
        bhytPercent: Decimal.parse('1.5'),
        bhtnPercent: Decimal.fromInt(1),
        applyTax: true,
        personalDeduction: Decimal.fromInt(11000000),
        dependentDeduction: Decimal.fromInt(4400000),
        dependentsCount: 1,
      );

      final diff = (res.netIncome - targetNet).abs();
      expect(diff <= Decimal.parse('0.01'), isTrue);
      expect(res.grossIncome > targetNet, isTrue);
    });
  });
}
