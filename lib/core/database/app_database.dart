import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class OutboxRows extends Table {
  /// Client-generated unique id (also the OutboxEntry id).
  TextColumn get id => text()();

  /// 'post' | 'put' | 'delete' (OutboxMethod.name).
  TextColumn get method => text()();

  TextColumn get path => text()();

  /// JSON-encoded body, or null.
  TextColumn get body => text().nullable()();

  TextColumn get description => text().withDefault(const Constant(''))();

  DateTimeColumn get queuedAt => dateTime()();

  /// Times a sync found the server refusing this entry. The sync engine
  /// removes the entry when this reaches SyncEngine.maxRefusals.
  IntColumn get refusalCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [OutboxRows])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Test/alternate constructor allowing an injected executor.
  AppDatabase.forExecutor(super.executor);

  /// Schema 2 added [OutboxRows.refusalCount].
  static const int _refusalCountSchemaVersion = 2;

  @override
  int get schemaVersion => _refusalCountSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) => migrator.createAll(),
        onUpgrade: (migrator, from, to) async {
          if (from < _refusalCountSchemaVersion) {
            // Entries queued by older versions start at 0 refusals.
            await migrator.addColumn(outboxRows, outboxRows.refusalCount);
          }
        },
      );

  // ---- Outbox queries ----

  Future<List<OutboxRow>> allOutbox() {
    return (select(outboxRows)
          ..orderBy([(t) => OrderingTerm.asc(t.queuedAt)]))
        .get();
  }

  Future<void> insertOutbox(OutboxRow row) =>
      into(outboxRows).insertOnConflictUpdate(row);

  Future<void> deleteOutbox(String id) =>
      (delete(outboxRows)..where((t) => t.id.equals(id))).go();

  Future<void> clearOutbox() => delete(outboxRows).go();

  /// Adds one to the entry's refusal count and returns the new count, or 0
  /// when the entry is no longer queued.
  Future<int> recordOutboxRefusal(String id) {
    return transaction(() async {
      await (update(outboxRows)..where((t) => t.id.equals(id))).write(
        OutboxRowsCompanion.custom(
          refusalCount: outboxRows.refusalCount + const Constant(1),
        ),
      );
      final row = await (select(outboxRows)..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      return row?.refusalCount ?? 0;
    });
  }

  Stream<int> watchOutboxCount() {
    final countExp = outboxRows.id.count();
    final query = selectOnly(outboxRows)..addColumns([countExp]);
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'eazymanage.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
