import 'package:decimal/decimal.dart';
import '../../core/math/money_math.dart';

enum SalaryMode {
  monthly('monthly', 'Lương tháng + Công + OT'),
  hourly('hourly', 'Theo giờ / Ca / Sản phẩm'),
  netToGross('net_to_gross', 'Quy đổi Net → Gross');

  final String value;
  final String label;
  const SalaryMode(this.value, this.label);

  static SalaryMode fromValue(String val) {
    return SalaryMode.values.firstWhere(
      (e) => e.value == val,
      orElse: () => SalaryMode.monthly,
    );
  }
}

class SalaryRecordModel {
  final int? id;
  final String title;
  final SalaryMode mode;
  final String periodKey; // yyyy-MM
  final Decimal grossAmount;
  final Decimal insuranceTotal;
  final Decimal taxAmount;
  final Decimal netAmount;
  final String detailsJson;
  final int? linkedTxId;
  final DateTime createdAt;

  const SalaryRecordModel({
    this.id,
    required this.title,
    required this.mode,
    required this.periodKey,
    required this.grossAmount,
    required this.insuranceTotal,
    required this.taxAmount,
    required this.netAmount,
    required this.detailsJson,
    this.linkedTxId,
    required this.createdAt,
  });

  factory SalaryRecordModel.fromMap(Map<String, Object?> map) {
    return SalaryRecordModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      mode: SalaryMode.fromValue(map['mode'] as String),
      periodKey: map['period_key'] as String,
      grossAmount: MoneyMath.parseOrZero(map['gross_amount_text'] as String?),
      insuranceTotal:
          MoneyMath.parseOrZero(map['insurance_total_text'] as String?),
      taxAmount: MoneyMath.parseOrZero(map['tax_amount_text'] as String?),
      netAmount: MoneyMath.parseOrZero(map['net_amount_text'] as String?),
      detailsJson: map['details_json'] as String,
      linkedTxId: map['linked_tx_id'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'mode': mode.value,
      'period_key': periodKey,
      'gross_amount_text': grossAmount.toString(),
      'insurance_total_text': insuranceTotal.toString(),
      'tax_amount_text': taxAmount.toString(),
      'net_amount_text': netAmount.toString(),
      'details_json': detailsJson,
      'linked_tx_id': linkedTxId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}
