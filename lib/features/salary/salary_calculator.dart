import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

import '../../core/math/money_math.dart';

class TaxBracket {
  final Decimal upperLimit; // 0 nếu vô cực (bậc cuối)
  final Decimal ratePercent; // vd: 5, 10, 15...

  const TaxBracket(this.upperLimit, this.ratePercent);
}

class SalaryBreakdown {
  final Decimal regularPay;
  final Decimal otPay;
  final Decimal otTaxExemptPart;
  final Decimal allowance;
  final Decimal bonus;
  final Decimal penalty;
  final Decimal grossIncome;
  final Decimal bhxhAmount;
  final Decimal bhytAmount;
  final Decimal bhtnAmount;
  final Decimal insuranceTotal;
  final Decimal personalDeduction;
  final Decimal dependentDeductionTotal;
  final Decimal taxableIncome; // Thu nhập tính thuế
  final Decimal taxAmount;
  final Decimal advanceAmount;
  final Decimal netIncome; // Sau bảo hiểm & thuế (chưa trừ tạm ứng)
  final Decimal finalTakeHome; // Thực nhận về ví (đã trừ tạm ứng)

  const SalaryBreakdown({
    required this.regularPay,
    required this.otPay,
    required this.otTaxExemptPart,
    required this.allowance,
    required this.bonus,
    required this.penalty,
    required this.grossIncome,
    required this.bhxhAmount,
    required this.bhytAmount,
    required this.bhtnAmount,
    required this.insuranceTotal,
    required this.personalDeduction,
    required this.dependentDeductionTotal,
    required this.taxableIncome,
    required this.taxAmount,
    required this.advanceAmount,
    required this.netIncome,
    required this.finalTakeHome,
  });
}

class SalaryCalculator {
  SalaryCalculator._();

  /// Biểu thuế TNCN lũy tiến 7 bậc (Việt Nam).
  static final List<TaxBracket> vnTaxBrackets = [
    TaxBracket(Decimal.fromInt(5000000), Decimal.fromInt(5)),
    TaxBracket(Decimal.fromInt(10000000), Decimal.fromInt(10)),
    TaxBracket(Decimal.fromInt(18000000), Decimal.fromInt(15)),
    TaxBracket(Decimal.fromInt(32000000), Decimal.fromInt(20)),
    TaxBracket(Decimal.fromInt(52000000), Decimal.fromInt(25)),
    TaxBracket(Decimal.fromInt(80000000), Decimal.fromInt(30)),
    TaxBracket(Decimal.zero, Decimal.fromInt(35)), // > 80 triệu
  ];

  /// Tính thuế TNCN lũy tiến từ thu nhập tính thuế (đã trừ giảm trừ & bảo hiểm).
  static Decimal calculateProgressiveTax(Decimal taxableIncome) {
    if (taxableIncome <= Decimal.zero) return Decimal.zero;

    var tax = Decimal.zero;
    var previousLimit = Decimal.zero;

    for (final bracket in vnTaxBrackets) {
      if (bracket.upperLimit == Decimal.zero) {
        final slice = taxableIncome - previousLimit;
        if (slice > Decimal.zero) {
          tax += MoneyMath.percentOf(slice, bracket.ratePercent);
        }
        break;
      }

      if (taxableIncome > previousLimit) {
        final upper = taxableIncome < bracket.upperLimit
            ? taxableIncome
            : bracket.upperLimit;
        final slice = upper - previousLimit;
        if (slice > Decimal.zero) {
          tax += MoneyMath.percentOf(slice, bracket.ratePercent);
        }
        previousLimit = bracket.upperLimit;
      } else {
        break;
      }
    }
    return tax;
  }

  /// Chế độ 1: Lương tháng theo ngày công + OT + phụ cấp + thưởng/phạt + bảo hiểm + thuế TNCN.
  static SalaryBreakdown calculateMonthly({
    required Decimal baseSalary,
    required Decimal standardDays,
    required Decimal actualDays,
    required Decimal hoursPerDay,
    required Decimal otNormalHours,
    required Decimal otWeekendHours,
    required Decimal otHolidayHours,
    required Decimal otNormalRate,
    required Decimal otWeekendRate,
    required Decimal otHolidayRate,
    required Decimal allowance,
    required Decimal bonus,
    required Decimal penalty,
    required Decimal advance,
    required bool applyInsurance,
    required Decimal insuranceBaseSalary,
    required Decimal bhxhPercent,
    required Decimal bhytPercent,
    required Decimal bhtnPercent,
    required bool applyTax,
    required bool exemptOvertimeTax,
    required Decimal personalDeduction,
    required Decimal dependentDeduction,
    required int dependentsCount,
  }) {
    final Rational dailyRational = standardDays > Decimal.zero
        ? baseSalary.toRational() / standardDays.toRational()
        : Rational.zero;
    final Rational hourlyRational = hoursPerDay > Decimal.zero
        ? dailyRational / hoursPerDay.toRational()
        : Rational.zero;

    final Decimal regularPay = (dailyRational * actualDays.toRational())
        .toDecimal(scaleOnInfinitePrecision: MoneyMath.defaultDivisionScale);

    // OT: tính phần 1.0x (tính thuế) và phần chênh lệch (miễn thuế theo luật VN nếu bật)
    final Rational otBaseHoursRational = otNormalHours.toRational() +
        otWeekendHours.toRational() +
        otHolidayHours.toRational();

    final Rational otWeightedHoursRational =
        (otNormalHours.toRational() * otNormalRate.toRational()) +
            (otWeekendHours.toRational() * otWeekendRate.toRational()) +
            (otHolidayHours.toRational() * otHolidayRate.toRational());

    final Decimal otPay = (hourlyRational * otWeightedHoursRational)
        .toDecimal(scaleOnInfinitePrecision: MoneyMath.defaultDivisionScale);

    final Decimal otBasePart = (hourlyRational * otBaseHoursRational)
        .toDecimal(scaleOnInfinitePrecision: MoneyMath.defaultDivisionScale);

    final Decimal otExempt =
        (otPay > otBasePart) ? (otPay - otBasePart) : Decimal.zero;

    final Decimal gross = regularPay + otPay + allowance + bonus - penalty;

    return _finalizeFromGross(
      regularPay: regularPay,
      otPay: otPay,
      otTaxExemptPart: exemptOvertimeTax ? otExempt : Decimal.zero,
      allowance: allowance,
      bonus: bonus,
      penalty: penalty,
      grossIncome: gross,
      advance: advance,
      applyInsurance: applyInsurance,
      insuranceBaseSalary:
          insuranceBaseSalary > Decimal.zero ? insuranceBaseSalary : baseSalary,
      bhxhPercent: bhxhPercent,
      bhytPercent: bhytPercent,
      bhtnPercent: bhtnPercent,
      applyTax: applyTax,
      personalDeduction: personalDeduction,
      dependentDeduction: dependentDeduction,
      dependentsCount: dependentsCount,
    );
  }

  /// Chế độ 2: Tính lương theo giờ / ca / đơn giá sản phẩm.
  static SalaryBreakdown calculateByUnit({
    required Decimal unitPrice,
    required Decimal quantity,
    required Decimal otQuantity,
    required Decimal otMultiplier,
    required Decimal allowance,
    required Decimal bonus,
    required Decimal penalty,
    required Decimal advance,
    required bool applyInsurance,
    required Decimal insuranceBaseSalary,
    required Decimal bhxhPercent,
    required Decimal bhytPercent,
    required Decimal bhtnPercent,
    required bool applyTax,
    required bool exemptOvertimeTax,
    required Decimal personalDeduction,
    required Decimal dependentDeduction,
    required int dependentsCount,
  }) {
    final Decimal regularPay = unitPrice * quantity;
    final Decimal otPay = unitPrice * otQuantity * otMultiplier;
    final Decimal otBasePart = unitPrice * otQuantity;
    final Decimal otExempt =
        (otPay > otBasePart) ? (otPay - otBasePart) : Decimal.zero;

    final Decimal gross = regularPay + otPay + allowance + bonus - penalty;

    return _finalizeFromGross(
      regularPay: regularPay,
      otPay: otPay,
      otTaxExemptPart: exemptOvertimeTax ? otExempt : Decimal.zero,
      allowance: allowance,
      bonus: bonus,
      penalty: penalty,
      grossIncome: gross,
      advance: advance,
      applyInsurance: applyInsurance,
      insuranceBaseSalary:
          insuranceBaseSalary > Decimal.zero ? insuranceBaseSalary : gross,
      bhxhPercent: bhxhPercent,
      bhytPercent: bhytPercent,
      bhtnPercent: bhtnPercent,
      applyTax: applyTax,
      personalDeduction: personalDeduction,
      dependentDeduction: dependentDeduction,
      dependentsCount: dependentsCount,
    );
  }

  /// Chế độ 3: Quy đổi Net -> Gross chính xác bằng tìm kiếm nhị phân trên miền Decimal.
  static SalaryBreakdown calculateNetToGross({
    required Decimal targetNet,
    required bool applyInsurance,
    required Decimal? customInsuranceBase,
    required Decimal bhxhPercent,
    required Decimal bhytPercent,
    required Decimal bhtnPercent,
    required bool applyTax,
    required Decimal personalDeduction,
    required Decimal dependentDeduction,
    required int dependentsCount,
  }) {
    if (targetNet <= Decimal.zero) {
      return _finalizeFromGross(
        regularPay: Decimal.zero,
        otPay: Decimal.zero,
        otTaxExemptPart: Decimal.zero,
        allowance: Decimal.zero,
        bonus: Decimal.zero,
        penalty: Decimal.zero,
        grossIncome: Decimal.zero,
        advance: Decimal.zero,
        applyInsurance: false,
        insuranceBaseSalary: Decimal.zero,
        bhxhPercent: bhxhPercent,
        bhytPercent: bhytPercent,
        bhtnPercent: bhtnPercent,
        applyTax: false,
        personalDeduction: personalDeduction,
        dependentDeduction: dependentDeduction,
        dependentsCount: dependentsCount,
      );
    }

    var low = targetNet;
    var high = targetNet * Decimal.fromInt(2) + Decimal.fromInt(1000000);

    // Mở rộng cận trên nếu cần
    while (_computeNetFromGross(
          gross: high,
          applyInsurance: applyInsurance,
          customInsuranceBase: customInsuranceBase,
          bhxhPercent: bhxhPercent,
          bhytPercent: bhytPercent,
          bhtnPercent: bhtnPercent,
          applyTax: applyTax,
          personalDeduction: personalDeduction,
          dependentDeduction: dependentDeduction,
          dependentsCount: dependentsCount,
        ).netIncome <
        targetNet) {
      high = high * Decimal.fromInt(2);
    }

    final tolerance = Decimal.parse('0.0001');
    final two = Rational.fromInt(2);
    SalaryBreakdown best = _computeNetFromGross(
      gross: low,
      applyInsurance: applyInsurance,
      customInsuranceBase: customInsuranceBase,
      bhxhPercent: bhxhPercent,
      bhytPercent: bhytPercent,
      bhtnPercent: bhtnPercent,
      applyTax: applyTax,
      personalDeduction: personalDeduction,
      dependentDeduction: dependentDeduction,
      dependentsCount: dependentsCount,
    );

    for (int i = 0; i < 80; i++) {
      final mid = ((low.toRational() + high.toRational()) / two)
          .toDecimal(scaleOnInfinitePrecision: 8);
      best = _computeNetFromGross(
        gross: mid,
        applyInsurance: applyInsurance,
        customInsuranceBase: customInsuranceBase,
        bhxhPercent: bhxhPercent,
        bhytPercent: bhytPercent,
        bhtnPercent: bhtnPercent,
        applyTax: applyTax,
        personalDeduction: personalDeduction,
        dependentDeduction: dependentDeduction,
        dependentsCount: dependentsCount,
      );

      final diff = best.netIncome - targetNet;
      if (diff.abs() <= tolerance) break;
      if (best.netIncome < targetNet) {
        low = mid;
      } else {
        high = mid;
      }
    }

    return best;
  }

  static SalaryBreakdown _computeNetFromGross({
    required Decimal gross,
    required bool applyInsurance,
    required Decimal? customInsuranceBase,
    required Decimal bhxhPercent,
    required Decimal bhytPercent,
    required Decimal bhtnPercent,
    required bool applyTax,
    required Decimal personalDeduction,
    required Decimal dependentDeduction,
    required int dependentsCount,
  }) {
    final insBase = (customInsuranceBase != null &&
            customInsuranceBase > Decimal.zero)
        ? customInsuranceBase
        : gross;

    return _finalizeFromGross(
      regularPay: gross,
      otPay: Decimal.zero,
      otTaxExemptPart: Decimal.zero,
      allowance: Decimal.zero,
      bonus: Decimal.zero,
      penalty: Decimal.zero,
      grossIncome: gross,
      advance: Decimal.zero,
      applyInsurance: applyInsurance,
      insuranceBaseSalary: insBase,
      bhxhPercent: bhxhPercent,
      bhytPercent: bhytPercent,
      bhtnPercent: bhtnPercent,
      applyTax: applyTax,
      personalDeduction: personalDeduction,
      dependentDeduction: dependentDeduction,
      dependentsCount: dependentsCount,
    );
  }

  static SalaryBreakdown _finalizeFromGross({
    required Decimal regularPay,
    required Decimal otPay,
    required Decimal otTaxExemptPart,
    required Decimal allowance,
    required Decimal bonus,
    required Decimal penalty,
    required Decimal grossIncome,
    required Decimal advance,
    required bool applyInsurance,
    required Decimal insuranceBaseSalary,
    required Decimal bhxhPercent,
    required Decimal bhytPercent,
    required Decimal bhtnPercent,
    required bool applyTax,
    required Decimal personalDeduction,
    required Decimal dependentDeduction,
    required int dependentsCount,
  }) {
    final bhxh = applyInsurance
        ? MoneyMath.percentOf(insuranceBaseSalary, bhxhPercent)
        : Decimal.zero;
    final bhyt = applyInsurance
        ? MoneyMath.percentOf(insuranceBaseSalary, bhytPercent)
        : Decimal.zero;
    final bhtn = applyInsurance
        ? MoneyMath.percentOf(insuranceBaseSalary, bhtnPercent)
        : Decimal.zero;
    final insuranceTotal = bhxh + bhyt + bhtn;

    final depTotal = dependentDeduction * Decimal.fromInt(dependentsCount);
    final assessable = grossIncome - otTaxExemptPart - insuranceTotal;
    final rawTaxable = assessable - personalDeduction - depTotal;
    final taxableIncome =
        rawTaxable > Decimal.zero ? rawTaxable : Decimal.zero;

    final taxAmount =
        applyTax ? calculateProgressiveTax(taxableIncome) : Decimal.zero;

    final netIncome = grossIncome - insuranceTotal - taxAmount;
    final finalTakeHome = netIncome - advance;

    return SalaryBreakdown(
      regularPay: regularPay,
      otPay: otPay,
      otTaxExemptPart: otTaxExemptPart,
      allowance: allowance,
      bonus: bonus,
      penalty: penalty,
      grossIncome: grossIncome,
      bhxhAmount: bhxh,
      bhytAmount: bhyt,
      bhtnAmount: bhtn,
      insuranceTotal: insuranceTotal,
      personalDeduction: personalDeduction,
      dependentDeductionTotal: depTotal,
      taxableIncome: taxableIncome,
      taxAmount: taxAmount,
      advanceAmount: advance,
      netIncome: netIncome,
      finalTakeHome: finalTakeHome,
    );
  }
}
