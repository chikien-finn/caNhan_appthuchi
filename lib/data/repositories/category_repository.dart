import '../db/app_database.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final AppDatabase _appDb;

  CategoryRepository(this._appDb);

  Future<List<CategoryModel>> getAll({TransactionType? type}) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type.value] : null,
      orderBy: 'is_system DESC, id ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<int> insert(CategoryModel category) async {
    final db = await _appDb.database;
    return db.insert('categories', category.toMap());
  }

  Future<int> delete(int id) async {
    final db = await _appDb.database;
    return db.delete(
      'categories',
      where: 'id = ? AND is_system = 0',
      whereArgs: [id],
    );
  }
}
