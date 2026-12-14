import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqflite.dart';

import 'db_factory_stub.dart' if (dart.library.io) 'db_factory_io.dart';
import 'seed_data.dart';

class AppDatabase {
  static const int _dbVersion = 1;
  static const String _dbFileName = 'so_thu_chi.db';

  Database? _db;
  bool ftsEnabled = false;
  final bool inMemory;

  AppDatabase({this.inMemory = false});

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    databaseFactory = await resolveDatabaseFactory();
    final dbPath = await resolveDatabasePath(_dbFileName, inMemory);

    final db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
        if (!inMemory && !kIsWeb) {
          await db.rawQuery('PRAGMA journal_mode = WAL;');
          await db.rawQuery('PRAGMA synchronous = NORMAL;');
        }
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedInitialData(db);
      },
      onOpen: (db) async {
        ftsEnabled = await _checkFtsAvailable(db);
      },
    );

    return db;
  }

  Future<bool> _checkFtsAvailable(Database db) async {
    try {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='transactions_fts';",
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE currencies (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        symbol TEXT NOT NULL,
        rate_to_base TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      );
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_system INTEGER NOT NULL DEFAULT 0
      );
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        category_id INTEGER NOT NULL,
        amount_text TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        exchange_rate_text TEXT NOT NULL,
        base_amount_text TEXT NOT NULL,
        base_amount_scaled INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        tx_date INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
        FOREIGN KEY (currency_code) REFERENCES currencies(code) ON DELETE RESTRICT
      );
    ''');

    // Composite indexes tối ưu truy xuất cho hàng chục nghìn giao dịch
    await db.execute(
      'CREATE INDEX idx_tx_date_desc ON transactions(tx_date DESC, id DESC);',
    );
    await db.execute(
      'CREATE INDEX idx_tx_type_date ON transactions(type, tx_date DESC);',
    );
    await db.execute(
      'CREATE INDEX idx_tx_cat_date ON transactions(category_id, tx_date DESC);',
    );
    await db.execute(
      'CREATE INDEX idx_tx_currency ON transactions(currency_code, tx_date DESC);',
    );
    await db.execute(
      'CREATE INDEX idx_tx_amount ON transactions(base_amount_scaled);',
    );

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        month_key TEXT NOT NULL,
        limit_amount_text TEXT NOT NULL,
        warning_percent INTEGER NOT NULL DEFAULT 80,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      );
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_budget_cat_month ON budgets(category_id, month_key);',
    );

    await db.execute('''
      CREATE TABLE salary_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        mode TEXT NOT NULL,
        period_key TEXT NOT NULL,
        gross_amount_text TEXT NOT NULL,
        insurance_total_text TEXT NOT NULL,
        tax_amount_text TEXT NOT NULL,
        net_amount_text TEXT NOT NULL,
        details_json TEXT NOT NULL,
        linked_tx_id INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (linked_tx_id) REFERENCES transactions(id) ON DELETE SET NULL
      );
    ''');
    await db.execute(
      'CREATE INDEX idx_salary_period ON salary_records(period_key DESC, created_at DESC);',
    );

    // Tạo FTS5 virtual table cho tìm kiếm ghi chú tức thì (fallback an toàn nếu thiết bị không hỗ trợ)
    try {
      await db.execute('''
        CREATE VIRTUAL TABLE transactions_fts USING fts5(
          note,
          content='transactions',
          content_rowid='id',
          tokenize='unicode61 remove_diacritics 0'
        );
      ''');

      await db.execute('''
        CREATE TRIGGER tx_ai AFTER INSERT ON transactions BEGIN
          INSERT INTO transactions_fts(rowid, note) VALUES (new.id, new.note);
        END;
      ''');

      await db.execute('''
        CREATE TRIGGER tx_ad AFTER DELETE ON transactions BEGIN
          INSERT INTO transactions_fts(transactions_fts, rowid, note)
          VALUES('delete', old.id, old.note);
        END;
      ''');

      await db.execute('''
        CREATE TRIGGER tx_au AFTER UPDATE ON transactions BEGIN
          INSERT INTO transactions_fts(transactions_fts, rowid, note)
          VALUES('delete', old.id, old.note);
          INSERT INTO transactions_fts(rowid, note) VALUES (new.id, new.note);
        END;
      ''');
      ftsEnabled = true;
    } catch (_) {
      ftsEnabled = false;
    }
  }

  Future<void> _seedInitialData(Database db) async {
    final batch = db.batch();
    for (final c in SeedData.defaultCurrencies) {
      batch.insert('currencies', c, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final cat in SeedData.defaultCategories) {
      batch.insert('categories', cat);
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
