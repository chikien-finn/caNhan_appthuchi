import 'package:flutter/services.dart';

/// Tự động thêm dấu phẩy phân cách phần nghìn khi gõ số tiền,
/// giữ nguyên phần thập phân đang nhập (vd: 200000.05 -> 200,000.05).
class ThousandSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) {
      return newValue;
    }

    // Đếm số ký tự có nghĩa (0-9 hoặc '.') đứng trước vị trí con trỏ
    final cursorOffset = newValue.selection.baseOffset.clamp(0, raw.length);
    int meaningfulBeforeCursor = 0;
    for (int i = 0; i < cursorOffset; i++) {
      final ch = raw[i];
      if (_isDigitOrDot(ch)) {
        meaningfulBeforeCursor++;
      }
    }

    // Lọc chỉ giữ chữ số 0-9 và tối đa 1 dấu '.'
    final cleaned = StringBuffer();
    bool hasDot = false;
    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (_isDigit(ch)) {
        cleaned.write(ch);
      } else if (ch == '.' && !hasDot) {
        if (cleaned.isEmpty) {
          cleaned.write('0');
        }
        cleaned.write('.');
        hasDot = true;
      }
    }

    final cleanStr = cleaned.toString();
    if (cleanStr.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = formatRawString(cleanStr);

    // Map lại vị trí con trỏ tương ứng với số ký tự có nghĩa trước con trỏ
    int newCursor = 0;
    int seen = 0;
    while (newCursor < formatted.length && seen < meaningfulBeforeCursor) {
      if (_isDigitOrDot(formatted[newCursor])) {
        seen++;
      }
      newCursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursor),
    );
  }

  static String formatRawString(String cleanStr) {
    final dotIdx = cleanStr.indexOf('.');
    final intPartRaw = dotIdx == -1 ? cleanStr : cleanStr.substring(0, dotIdx);
    final fracPart = dotIdx == -1 ? '' : cleanStr.substring(dotIdx);

    // Bỏ số 0 thừa ở đầu phần nguyên (trừ trường hợp chỉ có "0")
    String intPart = intPartRaw.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intPart.isEmpty) intPart = '0';

    final buffer = StringBuffer();
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      buffer.write(intPart[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }
    final formattedInt = buffer.toString().split('').reversed.join();
    return '$formattedInt$fracPart';
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  static bool _isDigitOrDot(String ch) => _isDigit(ch) || ch == '.';
}
