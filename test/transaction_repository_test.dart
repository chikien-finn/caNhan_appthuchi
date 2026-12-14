import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/data/db/app_database.dart';
import 'package:so_thu_chi/data/models/category_model.dart';
import 'package:so_thu_chi/data/models/transaction_model.dart';
import 'package:so_thu_chi/data/repositories/category_repository.dart';
import 'package:so_thu_chi/data/repositories/transaction_repository.dart';

void main() {
  late AppDatabase appDb;
  late TransactionRepository txRepo;
  late CategoryRepository catRepo;

  setUp(() async {
    appDb = AppDatabase(inMemory: true);
    await appDb.database;
    txRepo = TransactionRepository(appDb);
    catRepo = CategoryRepository(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('Handles 10,000 transactions with exact Decimal aggregation and fast pagination', () async {
    final cats = await catRepo.getAll(type: TransactionType.expense);
    final catId = cats.first.id!;
    final baseTime = DateTime(2026, 12, 1, 8, 0);

    final items = List.generate(10000, (i) {
      return TransactionModel(
        type: TransactionType.expense,
        categoryId: catId,
        amount: Decimal.parse('1000.0001'),
        currencyCode: 'VND',
        exchangeRate: Decimal.one,
        baseAmount: Decimal.parse('1000.0001'),
        note: i == 5432 ? 'Mua cà phê đặc biệt' : 'Giao dịch số $i',
        txDate: baseTime.add(Duration(minutes: i)),
        createdAt: baseTime,
      );
    });

    await txRepo.insertBatchForTest(items);

    final page = await txRepo.fetchPage(
      filter: const TransactionFilter(),
      limit: 30,
      offset: 9000,
    );
    expect(page.length, 30);

    final summary = await txRepo.getSummary(const TransactionFilter());
    expect(summary.totalCount, 10000);
    // 10000 * 1000.0001 = 10,000,001 chính xác tuyệt đối cả phần lẻ 0.0001
    expect(summary.totalExpense, Decimal.parse('10000001'));

    final searchResult = await txRepo.fetchPage(
      filter: const TransactionFilter(keyword: 'đặc biệt'),
    );
    expect(searchResult.length, 1);
    expect(searchResult.first.note, 'Mua cà phê đặc biệt');
  });
}
