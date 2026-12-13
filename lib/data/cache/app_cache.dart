import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// User-scoped snapshots. A snapshot is replaced atomically after a successful fetch.
class AppCache {
  AppCache({DatabaseFactory? factory, String? databasePath})
    : _factory = factory ?? databaseFactory,
      _path = databasePath;

  final DatabaseFactory _factory;
  final String? _path;
  Database? _db;
  static const kinds = ['rooms', 'bookings', 'notifications', 'profiles', 'reports', 'timetable_busy'];

  Future<Database> get database async => _db ??= await _factory.openDatabase(
    _path ?? p.join(await getDatabasesPath(), 'uts_offline_cache.db'),
    options: OpenDatabaseOptions(
      version: 5,
      onCreate: (db, version) async {
        for (final kind in kinds) {
          await db.execute(
            'CREATE TABLE $kind (user_id TEXT NOT NULL, item_id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY (user_id, item_id))',
          );
        }
        await db.execute(
          'CREATE TABLE sync_times (user_id TEXT NOT NULL, kind TEXT NOT NULL, synced_at TEXT NOT NULL, PRIMARY KEY (user_id, kind))',
        );
        await db.execute('CREATE TABLE cache_identity (id INTEGER PRIMARY KEY CHECK(id = 1), user_id TEXT NOT NULL)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 5) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS timetable_busy (user_id TEXT NOT NULL, item_id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY (user_id, item_id))',
          );
        }
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS sync_times (user_id TEXT NOT NULL, kind TEXT NOT NULL, synced_at TEXT NOT NULL, PRIMARY KEY (user_id, kind))',
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS reports (user_id TEXT NOT NULL, item_id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY (user_id, item_id))',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS cache_identity (id INTEGER PRIMARY KEY CHECK(id = 1), user_id TEXT NOT NULL)',
          );
        }
      },
    ),
  );

  void _checkKind(String kind) {
    if (!kinds.contains(kind)) throw ArgumentError.value(kind, 'kind');
  }

  Future<List<Map<String, dynamic>>> read(String kind, String userId) async {
    _checkKind(kind);
    final rows = await (await database).query(kind, columns: ['payload'], where: 'user_id = ?', whereArgs: [userId]);
    return rows.map((row) => Map<String, dynamic>.from(jsonDecode(row['payload']! as String) as Map)).toList();
  }

  Future<void> replace(String kind, String userId, List<Map<String, dynamic>> items) async {
    _checkKind(kind);
    final db = await database;
    await db.transaction((tx) async {
      await tx.delete(kind, where: 'user_id = ?', whereArgs: [userId]);
      for (final item in items) {
        await tx.insert(kind, {'user_id': userId, 'item_id': item['id'] as String, 'payload': jsonEncode(item)});
      }
      await tx.insert('sync_times', {
        'user_id': userId,
        'kind': kind,
        'synced_at': DateTime.now().toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<DateTime?> lastSynced(String userId) async {
    final rows = await (await database).query(
      'sync_times',
      columns: ['synced_at'],
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'synced_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : DateTime.parse(rows.first['synced_at']! as String).toLocal();
  }

  Future<bool> hasSnapshot(String kind, String userId) async {
    _checkKind(kind);
    final rows = await (await database).query(
      'sync_times',
      columns: ['kind'],
      where: 'user_id = ? AND kind = ?',
      whereArgs: [userId, kind],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> clear() async {
    final db = await database;
    await db.transaction((tx) async {
      for (final kind in kinds) {
        await tx.delete(kind);
      }
      await tx.delete('sync_times');
      await tx.delete('cache_identity');
    });
  }

  Future<void> ensureUser(String userId) async {
    final db = await database;
    await db.transaction((tx) async {
      final rows = await tx.query('cache_identity', columns: ['user_id'], limit: 1);
      if (rows.isNotEmpty && rows.first['user_id'] != userId) {
        for (final kind in kinds) {
          await tx.delete(kind);
        }
        await tx.delete('sync_times');
      }
      await tx.insert('cache_identity', {'id': 1, 'user_id': userId}, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
