import 'package:decimal/decimal.dart';

import '../../core/math/money_math.dart';
import '../db/app_database.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final AppDatabase _appDb;

  TransactionRepository(this._appDb);

  Future<int> insert(TransactionModel tx) async {
    final db = await _appDb.database;
    return db.insert('transactions', tx.toDbMap());
  }

  Future<int> update(TransactionModel tx) async {
    if (tx.id == null) {
      throw ArgumentError('Không thể cập nhật giao dịch chưa có id');
    }
    final db = await _appDb.database;
    return db.update(
      'transactions',
      tx.toDbMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _appDb.database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Truy vấn danh sách giao dịch có phân trang + lọc đa điều kiện bằng index SQLite.
  Future<List<TransactionModel>> fetchPage({
    required TransactionFilter filter,
    int limit = 30,
    int offset = 0,
  }) async {
    final db = await _appDb.database;
    final whereData = _buildWhereClause(filter);

    final sql = '''
      SELECT
        t.*,
        c.name AS category_name,
        c.icon_code AS category_icon_code,
        c.color_value AS category_color_value
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      ${whereData.whereClause}
      ORDER BY t.tx_date DESC, t.id DESC
      LIMIT ? OFFSET ?
    ''';

    final rows = await db.rawQuery(sql, [...whereData.args, limit, offset]);
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Tổng hợp Thu / Chi / Số lượng chính xác tuyệt đối bằng Decimal, chỉ đọc 2 cột nhẹ từ index.
  Future<TransactionSummary> getSummary(TransactionFilter filter) async {
    final db = await _appDb.database;
    final whereData = _buildWhereClause(filter);

    final sql = '''
      SELECT t.type, t.base_amount_text
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      ${whereData.whereClause}
    ''';

    final rows = await db.rawQuery(sql, whereData.args);
    var totalIncome = Decimal.zero;
    var totalExpense = Decimal.zero;

    for (final row in rows) {
      final type = row['type'] as String;
      final amount = MoneyMath.parseOrZero(row['base_amount_text'] as String?);
      if (type == 'income') {
        totalIncome += amount;
      } else {
        totalExpense += amount;
      }
    }

    return TransactionSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      totalCount: rows.length,
    );
  }

  /// Tổng hợp chi tiêu theo từng danh mục trong khoảng thời gian (phục vụ Budget & Thống kê).
  Future<Map<int, Decimal>> getCategoryTotals({
    required TransactionType type,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT category_id, base_amount_text
      FROM transactions
      WHERE type = ? AND tx_date >= ? AND tx_date <= ?
      ''',
      [
        type.value,
        fromDate.millisecondsSinceEpoch,
        toDate.millisecondsSinceEpoch,
      ],
    );

    final Map<int, Decimal> totals = {};
    for (final row in rows) {
      final catId = row['category_id'] as int;
      final amount = MoneyMath.parseOrZero(row['base_amount_text'] as String?);
      totals[catId] = (totals[catId] ?? Decimal.zero) + amount;
    }
    return totals;
  }

  /// Sinh dữ liệu test hiệu năng số lượng lớn (chỉ dùng cho benchmark/unit test).
  Future<void> insertBatchForTest(List<TransactionModel> items) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final item in items) {
        batch.insert('transactions', item.toDbMap());
      }
      await batch.commit(noResult: true);
    });
  }

  _WhereResult _buildWhereClause(TransactionFilter filter) {
    final conditions = <String>[];
    final args = <Object?>[];

    if (filter.type != null) {
      conditions.add('t.type = ?');
      args.add(filter.type!.value);
    }
    if (filter.categoryId != null) {
      conditions.add('t.category_id = ?');
      args.add(filter.categoryId);
    }
    if (filter.currencyCode != null && filter.currencyCode!.isNotEmpty) {
      conditions.add('t.currency_code = ?');
      args.add(filter.currencyCode);
    }
    if (filter.fromDate != null) {
      conditions.add('t.tx_date >= ?');
      args.add(filter.fromDate!.millisecondsSinceEpoch);
    }
    if (filter.toDate != null) {
      conditions.add('t.tx_date <= ?');
      args.add(filter.toDate!.millisecondsSinceEpoch);
    }
    if (filter.minBaseAmount != null) {
      conditions.add('t.base_amount_scaled >= ?');
      args.add(MoneyMath.toScaledInt(filter.minBaseAmount!));
    }
    if (filter.maxBaseAmount != null) {
      conditions.add('t.base_amount_scaled <= ?');
      args.add(MoneyMath.toScaledInt(filter.maxBaseAmount!));
    }

    final rawKeyword = filter.keyword?.trim() ?? '';
    if (rawKeyword.isNotEmpty) {
      final numeric = MoneyMath.tryParse(rawKeyword);
      if (numeric != null) {
        final scaled = MoneyMath.toScaledInt(numeric);
        conditions.add(
          '(t.base_amount_scaled = ? OR t.amount_text LIKE ? OR t.note LIKE ?)',
        );
        args.add(scaled);
        args.add('%$rawKeyword%');
        args.add('%$rawKeyword%');
      } else if (_appDb.ftsEnabled) {
        final ftsQuery = _sanitizeFtsQuery(rawKeyword);
        if (ftsQuery.isNotEmpty) {
          conditions.add(
            '(t.id IN (SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH ?) OR c.name LIKE ?)',
          );
          args.add(ftsQuery);
          args.add('%$rawKeyword%');
        } else {
          conditions.add('(t.note LIKE ? OR c.name LIKE ?)');
          args.add('%$rawKeyword%');
          args.add('%$rawKeyword%');
        }
      } else {
        conditions.add('(t.note LIKE ? OR c.name LIKE ?)');
        args.add('%$rawKeyword%');
        args.add('%$rawKeyword%');
      }
    }

    final clause =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    return _WhereResult(clause, args);
  }

  String _sanitizeFtsQuery(String input) {
    final tokens = input
        .replaceAll(RegExp(r'''["'\*\(\)\[\]:\^]'''), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .map((t) => '"$t"*')
        .toList();
    return tokens.join(' AND ');
  }
}

class _WhereResult {
  final String whereClause;
  final List<Object?> args;
  const _WhereResult(this.whereClause, this.args);
}
