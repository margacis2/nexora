import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:nexora/core/database/app_database.dart';

/// Opens an isolated in-memory Drift SQLite database for unit and widget tests.
AppDatabase createTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
