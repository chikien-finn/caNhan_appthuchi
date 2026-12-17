import 'dart:convert';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/math/money_math.dart';
import '../../data/models/category_model.dart';

class ScannedTransactionDraft {
  bool selected;
  TransactionType type;
  Decimal amount;
  String currencyCode;
  int categoryId;
  String note;
  DateTime txDate;

  ScannedTransactionDraft({
    this.selected = true,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.categoryId,
    required this.note,
    required this.txDate,
  });
}

class BankScanException implements Exception {
  final String message;
  const BankScanException(this.message);

  @override
  String toString() => message;
}

class BankScanService {
  static const String _prefGeminiApiKey = 'gemini_api_key';
  static const List<String> _models = [
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
  ];
  static const Duration _timeout = Duration(seconds: 25);

  Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_prefGeminiApiKey) ?? '').trim();
  }

  Future<void> setApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(_prefGeminiApiKey);
    } else {
      await prefs.setString(_prefGeminiApiKey, trimmed);
    }
  }

  Future<List<ScannedTransactionDraft>> scanBankStatementImage({
    required Uint8List imageBytes,
    required String mimeType,
    required List<CategoryModel> categories,
    String? overrideApiKey,
  }) async {
    final apiKey = (overrideApiKey ?? await getApiKey()).trim();
    if (apiKey.isEmpty) {
      throw const BankScanException(
        'Chưa có Gemini API Key. Hãy nhập API Key miễn phí từ Google AI Studio trong Cài đặt.',
      );
    }

    final expenseCats = categories
        .where((c) => c.type == TransactionType.expense)
        .map((c) => c.name)
        .toList();
    final incomeCats = categories
        .where((c) => c.type == TransactionType.income)
        .map((c) => c.name)
        .toList();

    final now = DateTime.now();
    final prompt = '''
Bạn là trợ lý trích xuất giao dịch tài chính từ ảnh chụp màn hình lịch sử chuyển khoản ngân hàng hoặc ví điện tử (Vietcombank, Techcombank, MB, BIDV, ACB, TPBank, Momo, ZaloPay, v.v.).

Hãy đọc ảnh và trích xuất TẤT CẢ các giao dịch có trong ảnh:
- Bỏ qua dòng "Số dư" / "Số dư cuối" — chỉ lấy số tiền của từng giao dịch.
- Giao dịch tiền ra (dấu -, chuyển đi, thanh toán, rút tiền) => type = "expense".
- Giao dịch tiền vào (dấu +, nhận tiền, chuyển đến, trả lương, hoàn tiền) => type = "income".
- Nếu nội dung có từ khóa lương / salary / payroll / trả lương => chọn categoryName là "Lương" (nếu có trong danh sách Thu nhập).
- amountText: chuỗi số dương thuần túy (ví dụ "150000" hoặc "25000000" hoặc "12.50"), KHÔNG chứa dấu +, -, ký tự tiền tệ, hay dấu phân cách hàng nghìn.
- currencyCode: mặc định "VND" nếu không ghi ngoại tệ khác.
- txDateIso: định dạng "YYYY-MM-DDTHH:mm:ss". Nếu thiếu giờ dùng "12:00:00". Nếu thiếu năm dùng năm ${now.year}. Nếu không có ngày dùng "${now.toIso8601String().substring(0, 19)}".
- note: tóm tắt ngắn gọn nội dung chuyển khoản / tên người gửi hoặc nhận.
- categoryName phải chọn 1 tên khớp nhất từ danh sách sau:
  + Danh mục Chi tiêu (expense): ${jsonEncode(expenseCats)}
  + Danh mục Thu nhập (income): ${jsonEncode(incomeCats)}
''';

    final body = {
      'contents': [
        {
          'parts': [
            {
              'inlineData': {
                'mimeType': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'thinkingConfig': {'thinkingLevel': 'low'},
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'ARRAY',
          'items': {
            'type': 'OBJECT',
            'properties': {
              'type': {
                'type': 'STRING',
                'enum': ['expense', 'income'],
              },
              'amountText': {'type': 'STRING'},
              'currencyCode': {'type': 'STRING'},
              'categoryName': {'type': 'STRING'},
              'note': {'type': 'STRING'},
              'txDateIso': {'type': 'STRING'},
            },
            'required': [
              'type',
              'amountText',
              'currencyCode',
              'categoryName',
              'note',
              'txDateIso',
            ],
          },
        },
      },
    };

    final encodedBody = jsonEncode(body);
    http.Response? successResponse;
    String? lastError;

    for (final model in _models) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );
      try {
        final response = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey,
              },
              body: encodedBody,
            )
            .timeout(_timeout);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          successResponse = response;
          break;
        }
        if (response.statusCode == 401 || response.statusCode == 403) {
          throw const BankScanException(
            'Gemini API Key không hợp lệ hoặc chưa được kích hoạt. Vui lòng kiểm tra lại trong Cài đặt.',
          );
        }
        if (response.statusCode == 400) {
          throw BankScanException(
            'Yêu cầu không hợp lệ (400): ${response.body}',
          );
        }
        if (response.statusCode == 429) {
          lastError =
              'Đã vượt giới hạn miễn phí tạm thời của Gemini API. Đợi 1 phút rồi thử lại nhé.';
          continue;
        }
        if (response.statusCode == 503 || response.statusCode == 404) {
          lastError =
              'Server Gemini đang quá tải (${response.statusCode}). Vui lòng thử lại sau vài giây.';
          continue;
        }
        lastError =
            'Gemini API trả về lỗi (${response.statusCode}). Vui lòng thử lại.';
      } on BankScanException {
        rethrow;
      } catch (e) {
        lastError = 'Lỗi kết nối tới Gemini API: $e';
      }
    }

    if (successResponse == null) {
      throw BankScanException(
        lastError ?? 'Không thể kết nối tới Gemini API. Vui lòng thử lại.',
      );
    }

    final decoded = jsonDecode(successResponse.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const BankScanException('AI không trả về kết quả nào từ ảnh này.');
    }

    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final rawText = parts
        ?.map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '')
        .join()
        .trim();

    if (rawText == null || rawText.isEmpty) {
      throw const BankScanException('Không đọc được nội dung giao dịch từ ảnh.');
    }

    return parseResponseJson(rawText, categories: categories, fallbackDate: now);
  }

  static List<ScannedTransactionDraft> parseResponseJson(
    String rawJson, {
    required List<CategoryModel> categories,
    DateTime? fallbackDate,
  }) {
    String cleaned = rawJson.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final dynamic parsed = jsonDecode(cleaned);
    if (parsed is! List) {
      throw const BankScanException('Định dạng dữ liệu AI trả về không hợp lệ.');
    }

    final now = fallbackDate ?? DateTime.now();
    final List<ScannedTransactionDraft> drafts = [];

    for (final item in parsed) {
      if (item is! Map<String, dynamic>) continue;

      final typeStr = (item['type'] as String? ?? 'expense').trim().toLowerCase();
      final type = typeStr == 'income'
          ? TransactionType.income
          : TransactionType.expense;

      final rawAmount = (item['amountText'] as String? ?? '')
          .replaceAll(RegExp(r'[^0-9.,]'), '');
      final amount = MoneyMath.tryParse(rawAmount);
      if (amount == null || amount <= Decimal.zero) continue;

      final currency = (item['currencyCode'] as String? ?? 'VND')
          .trim()
          .toUpperCase();
      final note = (item['note'] as String? ?? '').trim();
      final categoryName = (item['categoryName'] as String? ?? '').trim();
      final txDate =
          DateTime.tryParse((item['txDateIso'] as String? ?? '').trim()) ?? now;

      final categoryId = _resolveCategoryId(
        type: type,
        suggestedName: categoryName,
        categories: categories,
      );

      if (categoryId == null) continue;

      drafts.add(
        ScannedTransactionDraft(
          type: type,
          amount: amount,
          currencyCode: currency.isEmpty ? 'VND' : currency,
          categoryId: categoryId,
          note: note,
          txDate: txDate,
        ),
      );
    }

    if (drafts.isEmpty) {
      throw const BankScanException(
        'Không tìm thấy giao dịch hợp lệ nào trong ảnh.',
      );
    }

    return drafts;
  }

  static int? _resolveCategoryId({
    required TransactionType type,
    required String suggestedName,
    required List<CategoryModel> categories,
  }) {
    final matchingType =
        categories.where((c) => c.type == type && c.id != null).toList();
    if (matchingType.isEmpty) return null;

    final lower = suggestedName.toLowerCase();
    for (final c in matchingType) {
      if (c.name.toLowerCase() == lower) {
        return c.id;
      }
    }
    for (final c in matchingType) {
      if (c.name.toLowerCase().contains(lower) && lower.isNotEmpty) {
        return c.id;
      }
    }
    final fallbackName = type == TransactionType.income ? 'thu khác' : 'chi khác';
    for (final c in matchingType) {
      if (c.name.toLowerCase() == fallbackName) {
        return c.id;
      }
    }
    return matchingType.first.id;
  }
}
