import 'package:decimal/decimal.dart';
import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/currency_model.dart';

class CurrencyRepository {
  final AppDatabase _appDb;

  CurrencyRepository(this._appDb);

  Future<List<CurrencyModel>> getAll() async {
    final db = await _appDb.database;
    final rows = await db.query(
      'currencies',
      orderBy: 'is_default DESC, code ASC',
    );
    return rows.map(CurrencyModel.fromMap).toList();
  }

  Future<CurrencyModel?> getByCode(String code) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'currencies',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CurrencyModel.fromMap(rows.first);
  }

  Future<void> upsert(CurrencyModel currency) async {
    final db = await _appDb.database;
    await db.insert(
      'currencies',
      currency.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateRate(String code, Decimal rateToBase) async {
    final db = await _appDb.database;
    await db.update(
      'currencies',
      {'rate_to_base': rateToBase.toString()},
      where: 'code = ?',
      whereArgs: [code],
    );
  }

  Future<void> setDefault(String code) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      await txn.update('currencies', {'is_default': 0});
      await txn.update(
        'currencies',
        {'is_default': 1},
        where: 'code = ?',
        whereArgs: [code],
      );
    });
  }

  Future<int> delete(String code) async {
    final db = await _appDb.database;
    return db.delete(
      'currencies',
      where: 'code = ? AND is_default = 0',
      whereArgs: [code],
    );
  }
}
