import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/data/models/category_model.dart';
import 'package:so_thu_chi/features/transactions/bank_scan_service.dart';

void main() {
  final categories = [
    const CategoryModel(
      id: 1,
      name: 'Ăn uống',
      type: TransactionType.expense,
      iconCode: 0xe532,
      colorValue: 0xFFE65100,
    ),
    const CategoryModel(
      id: 2,
      name: 'Chi khác',
      type: TransactionType.expense,
      iconCode: 0xe402,
      colorValue: 0xFF546E7A,
    ),
    const CategoryModel(
      id: 3,
      name: 'Lương',
      type: TransactionType.income,
      iconCode: 0xe481,
      colorValue: 0xFF2E7D32,
    ),
    const CategoryModel(
      id: 4,
      name: 'Thu khác',
      type: TransactionType.income,
      iconCode: 0xe041,
      colorValue: 0xFF00695C,
    ),
  ];

  test('parseResponseJson extracts multiple expense & salary income items', () {
    const raw = '''
```json
[
  {
    "type": "expense",
    "amountText": "65000",
    "currencyCode": "VND",
    "categoryName": "Ăn uống",
    "note": "Highlands Coffee",
    "txDateIso": "2026-12-17T08:30:00"
  },
  {
    "type": "income",
    "amountText": "25000000",
    "currencyCode": "VND",
    "categoryName": "Lương",
    "note": "CTY ABC TRA LUONG T12",
    "txDateIso": "2026-12-15T17:00:00"
  },
  {
    "type": "expense",
    "amountText": "120000",
    "currencyCode": "VND",
    "categoryName": "Không tồn tại",
    "note": "Chuyển khoản bạn",
    "txDateIso": "2026-12-16T10:00:00"
  }
]
```
''';

    final drafts = BankScanService.parseResponseJson(
      raw,
      categories: categories,
    );

    expect(drafts.length, 3);

    expect(drafts[0].type, TransactionType.expense);
    expect(drafts[0].amount, Decimal.parse('65000'));
    expect(drafts[0].categoryId, 1);
    expect(drafts[0].note, 'Highlands Coffee');

    expect(drafts[1].type, TransactionType.income);
    expect(drafts[1].amount, Decimal.parse('25000000'));
    expect(drafts[1].categoryId, 3);
    expect(drafts[1].note, 'CTY ABC TRA LUONG T12');

    expect(drafts[2].type, TransactionType.expense);
    expect(drafts[2].categoryId, 2); // fallback 'Chi khác'
  });

  test('parseResponseJson throws BankScanException when empty or zero', () {
    const raw = '[{"type":"expense","amountText":"0","currencyCode":"VND","categoryName":"Ăn uống","note":"","txDateIso":"2026-12-17T08:30:00"}]';
    expect(
      () => BankScanService.parseResponseJson(raw, categories: categories),
      throwsA(isA<BankScanException>()),
    );
  });
}
