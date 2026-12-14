import 'package:sqflite_common/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<DatabaseFactory> resolveDatabaseFactory() async {
  return databaseFactoryFfiWeb;
}

Future<String> resolveDatabasePath(String fileName, bool inMemory) async {
  if (inMemory) return inMemoryDatabasePath;
  return fileName;
}
