import 'package:drift/drift.dart';
import 'package:drift_sqflite/drift_sqflite.dart';

LazyDatabase openConnection() {
  return LazyDatabase(() async {
    return SqfliteQueryExecutor.inDatabaseFolder(
      path: 'enshaal_khata.sqlite',
      logStatements: false,
    );
  });
}
