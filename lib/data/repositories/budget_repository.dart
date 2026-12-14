import 'package:decimal/decimal.dart';
import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import 'transaction_repository.dart';

class BudgetRepository {
  final AppDatabase _appDb;
  final TransactionRepository _txRepo;

  BudgetRepository(this._appDb, this._txRepo);

  Future<void> upsertBudget(BudgetModel budget) async {
    final db = await _appDb.database;
    await db.insert(
      'budgets',
      budget.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteBudget(int id) async {
    final db = await _appDb.database;
    return db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<BudgetStatusItem>> getMonthlyBudgetStatus(DateTime month) async {
    final db = await _appDb.database;
    final monthKey =
        '${month.year}-${month.month.toString().padLeft(2, '0')}';

    final rows = await db.rawQuery(
      '''
      SELECT
        b.*,
        c.name AS category_name,
        c.icon_code AS category_icon_code,
        c.color_value AS category_color_value
      FROM budgets b
      INNER JOIN categories c ON c.id = b.category_id
      WHERE b.month_key = ?
      ORDER BY b.id ASC
      ''',
      [monthKey],
    );

    if (rows.isEmpty) return [];

    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59, 999);
    final spentByCategory = await _txRepo.getCategoryTotals(
      type: TransactionType.expense,
      fromDate: startOfMonth,
      toDate: endOfMonth,
    );

    return rows.map((row) {
      final budget = BudgetModel.fromMap(row);
      final spent = spentByCategory[budget.categoryId];
      return BudgetStatusItem(
        budget: budget,
        categoryName: row['category_name'] as String,
        categoryIconCode: row['category_icon_code'] as int,
        categoryColorValue: row['category_color_value'] as int,
        spentAmount: spent ?? Decimal.zero,
      );
    }).toList();
  }
}
