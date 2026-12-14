import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<DatabaseFactory> resolveDatabaseFactory() async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    return databaseFactoryFfi;
  }
  return databaseFactory;
}

Future<String> resolveDatabasePath(String fileName, bool inMemory) async {
  if (inMemory) return inMemoryDatabasePath;
  final dir = await getApplicationDocumentsDirectory();
  return p.join(dir.path, fileName);
}
