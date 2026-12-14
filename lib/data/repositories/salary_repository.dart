import '../db/app_database.dart';
import '../models/salary_model.dart';

class SalaryRepository {
  final AppDatabase _appDb;

  SalaryRepository(this._appDb);

  Future<int> insert(SalaryRecordModel record) async {
    final db = await _appDb.database;
    return db.insert('salary_records', record.toDbMap());
  }

  Future<List<SalaryRecordModel>> getAll({int limit = 50}) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'salary_records',
      orderBy: 'period_key DESC, created_at DESC',
      limit: limit,
    );
    return rows.map(SalaryRecordModel.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _appDb.database;
    return db.delete('salary_records', where: 'id = ?', whereArgs: [id]);
  }
}
