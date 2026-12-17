import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/currency_repository.dart';
import '../../data/repositories/salary_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../features/transactions/bank_scan_service.dart';
import '../security/lock_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final transactionRepoProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);

final categoryRepoProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

final currencyRepoProvider = Provider<CurrencyRepository>(
  (ref) => CurrencyRepository(ref.watch(databaseProvider)),
);

final budgetRepoProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(
    ref.watch(databaseProvider),
    ref.watch(transactionRepoProvider),
  ),
);

final salaryRepoProvider = Provider<SalaryRepository>(
  (ref) => SalaryRepository(ref.watch(databaseProvider)),
);

final lockServiceProvider = Provider<LockService>((ref) => LockService());

final bankScanServiceProvider =
    Provider<BankScanService>((ref) => BankScanService());

/// Counter tăng lên mỗi khi dữ liệu giao dịch / ngân sách / tiền tệ thay đổi để các tab tự đồng bộ.
final dataVersionProvider = StateProvider<int>((ref) => 0);

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const _keyThemeMode = 'app_theme_mode';

  ThemeModeNotifier() : super(ThemeMode.dark) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyThemeMode);
    if (saved == 'light') {
      state = ThemeMode.light;
    } else {
      state = ThemeMode.dark;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    final target = mode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;
    state = target;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyThemeMode,
      target == ThemeMode.light ? 'light' : 'dark',
    );
  }
}
