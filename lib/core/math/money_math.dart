import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:rational/rational.dart';

/// Công cụ tính toán tiền tệ & số học chính xác tuyệt đối (không dùng double).
class MoneyMath {
  MoneyMath._();

  static const int defaultDivisionScale = 10;
  static const int scaledFactorInt = 10000;
  static final Decimal scaledFactor = Decimal.fromInt(scaledFactorInt);

  /// Parse chuỗi số bất kỳ (hỗ trợ dấu phẩy ngăn cách phần nghìn hoặc dấu chấm thập phân).
  /// Trả về null nếu không hợp lệ.
  static Decimal? tryParse(String raw) {
    final trimmed = raw.trim().replaceAll(' ', '');
    if (trimmed.isEmpty) return null;

    // Nếu người dùng nhập kiểu 1,500,000 hoặc 1,500,000.25 -> bỏ dấu phẩy.
    // Nếu chỉ có 1 dấu phẩy và không có dấu chấm, ví dụ "12,5" -> coi là dấu thập phân nếu sau dấu phẩy không phải đúng 3 chữ số,
    // hoặc chuẩn hóa an toàn: bỏ dấu phẩy phân nghìn nếu có nhiều dấu phẩy hoặc có cả dấu chấm.
    String normalized = trimmed;
    if (normalized.contains(',') && normalized.contains('.')) {
      normalized = normalized.replaceAll(',', '');
    } else if (normalized.contains(',')) {
      final parts = normalized.split(',');
      if (parts.length == 2 && parts[1].length != 3) {
        normalized = normalized.replaceAll(',', '.');
      } else {
        normalized = normalized.replaceAll(',', '');
      }
    }

    return Decimal.tryParse(normalized);
  }

  static Decimal parseOrZero(String? raw) {
    if (raw == null || raw.isEmpty) return Decimal.zero;
    return tryParse(raw) ?? Decimal.zero;
  }

  /// Chia hai Decimal bằng Rational để giữ chính xác tối đa, không mất phần lẻ trung gian.
  static Decimal divide(
    Decimal numerator,
    Decimal denominator, {
    int scaleOnInfinitePrecision = defaultDivisionScale,
  }) {
    if (denominator == Decimal.zero) {
      throw ArgumentError('Không thể chia cho 0');
    }
    final Rational ratio = numerator.toRational() / denominator.toRational();
    return ratio.toDecimal(scaleOnInfinitePrecision: scaleOnInfinitePrecision);
  }

  /// Tính biểu thức (a * b) / c bằng Rational trước khi chuyển về Decimal,
  /// tránh sai số làm tròn ở bước trung gian.
  static Decimal mulDiv(
    Decimal a,
    Decimal b,
    Decimal c, {
    int scaleOnInfinitePrecision = defaultDivisionScale,
  }) {
    if (c == Decimal.zero) {
      throw ArgumentError('Không thể chia cho 0');
    }
    final Rational result =
        (a.toRational() * b.toRational()) / c.toRational();
    return result.toDecimal(scaleOnInfinitePrecision: scaleOnInfinitePrecision);
  }

  /// Tính phần trăm: value * (percent / 100) chính xác tuyệt đối.
  static Decimal percentOf(Decimal value, Decimal percent) {
    final Rational result =
        value.toRational() * (percent.toRational() / Rational.fromInt(100));
    return result.toDecimal(scaleOnInfinitePrecision: defaultDivisionScale);
  }

  /// Cộng một danh sách chuỗi Decimal chính xác tuyệt đối.
  static Decimal sumStrings(Iterable<String> values) {
    var total = Decimal.zero;
    for (final v in values) {
      total += parseOrZero(v);
    }
    return total;
  }

  /// Chuyển Decimal sang int scaled (x 10,000) để lưu vào cột index SQLite phục vụ filter/sort nhanh.
  static int toScaledInt(Decimal value) {
    final scaled = (value * scaledFactor).round();
    final big = scaled.toBigInt();
    final maxSafe = BigInt.parse(
      kIsWeb ? '9007199254740991' : '9223372036854775807',
    );
    final minSafe = BigInt.parse(
      kIsWeb ? '-9007199254740991' : '-9223372036854775808',
    );
    if (big > maxSafe) return maxSafe.toInt();
    if (big < minSafe) return minSafe.toInt();
    return big.toInt();
  }

  /// Format Decimal giữ nguyên toàn bộ số lẻ (cắt số 0 thừa ở cuối phần thập phân),
  /// thêm dấu phân cách phần nghìn ở phần nguyên.
  static String formatDecimal(
    Decimal value, {
    int? maxDecimals,
    String symbol = '',
  }) {
    final Decimal target =
        maxDecimals != null ? value.round(scale: maxDecimals) : value;
    final raw = target.toString();
    final isNegative = raw.startsWith('-');
    final unsigned = isNegative ? raw.substring(1) : raw;

    final parts = unsigned.split('.');
    final intPart = parts[0];
    String fracPart = parts.length > 1 ? parts[1] : '';

    // Cắt số 0 thừa ở cuối phần thập phân
    if (fracPart.isNotEmpty) {
      fracPart = fracPart.replaceFirst(RegExp(r'0+$'), '');
    }

    final intFormatted = _formatIntegerPart(intPart);
    final sign = isNegative ? '-' : '';
    final numberText =
        fracPart.isEmpty ? '$sign$intFormatted' : '$sign$intFormatted.$fracPart';

    if (symbol.isEmpty) return numberText;
    return '$numberText $symbol';
  }

  static String _formatIntegerPart(String digits) {
    if (digits.length <= 3) return digits;
    final formatter = NumberFormat('#,###', 'en_US');
    final big = BigInt.tryParse(digits);
    if (big == null) return digits;
    // Nếu vượt quá giới hạn int 64-bit, format thủ công từng nhóm 3 số
    if (big.bitLength > 62) {
      final buffer = StringBuffer();
      int count = 0;
      for (int i = digits.length - 1; i >= 0; i--) {
        buffer.write(digits[i]);
        count++;
        if (count % 3 == 0 && i != 0) {
          buffer.write(',');
        }
      }
      return buffer.toString().split('').reversed.join();
    }
    return formatter.format(big.toInt());
  }
}
