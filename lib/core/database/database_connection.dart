import 'package:drift/drift.dart';
import 'package:drift_sqflite/drift_sqflite.dart';

/// Opens the persistent Drift SQLite executor on Android using `sqflite`
/// (system SQLite, zero bundled native `.so` overhead).
QueryExecutor openPersistentExecutor({String fileName = 'nexora.sqlite'}) {
  return SqfliteQueryExecutor.inDatabaseFolder(path: fileName);
}
