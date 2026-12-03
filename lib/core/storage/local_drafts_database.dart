import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../features/inspection/data/models/inspection_draft_model.dart';

class LocalDraftsDatabase {
  LocalDraftsDatabase._();
  static final LocalDraftsDatabase instance = LocalDraftsDatabase._();
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final root = await getDatabasesPath();
    return openDatabase(p.join(root, 'freshguard_local.db'), version: 2,
        onCreate: (db, version) async {
      await db.execute('''CREATE TABLE inspection_drafts (
          local_id TEXT PRIMARY KEY, image_path TEXT NOT NULL, batch_id TEXT NOT NULL,
          product_type TEXT NOT NULL, captured_at TEXT NOT NULL, last_error TEXT,
          attempt_count INTEGER NOT NULL DEFAULT 0)''');
    }, onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute(
            'ALTER TABLE inspection_drafts ADD COLUMN last_error TEXT');
        await db.execute(
            'ALTER TABLE inspection_drafts ADD COLUMN attempt_count INTEGER NOT NULL DEFAULT 0');
      }
    });
  }

  Future<void> save(InspectionDraftModel draft) async {
    final db = await database;
    await db.insert('inspection_drafts', draft.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<InspectionDraftModel>> pending() async {
    final rows = await (await database)
        .query('inspection_drafts', orderBy: 'captured_at ASC');
    return rows.map(InspectionDraftModel.fromMap).toList(growable: false);
  }

  Future<int> count() async =>
      Sqflite.firstIntValue(await (await database)
          .rawQuery('SELECT COUNT(*) FROM inspection_drafts')) ??
      0;
  Future<void> delete(String localId) async => (await database)
      .delete('inspection_drafts', where: 'local_id = ?', whereArgs: [localId]);
  Future<void> recordFailure(String localId, String message) async =>
      (await database).rawUpdate(
          'UPDATE inspection_drafts SET last_error = ?, attempt_count = attempt_count + 1 WHERE local_id = ?',
          [message, localId]);
}
