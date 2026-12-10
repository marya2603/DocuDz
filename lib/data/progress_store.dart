import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
// Persistence for the only user data DocuDZ keeps: ticked documents and the
// chosen language.
//
// The UI depends on this interface only. v1 will ship a SQLite-backed
// implementation (two tiny tables: `ticks(service_id, doc_id)` and
// `prefs(key, value)`); the in-memory version below backs the UI prototype
// and the screenshot tests.
abstract class ProgressStore {
  Map<String, Set<String>> loadTicks();
  void saveTick(String serviceId, String docId, bool ticked);
  String? loadLanguage();
  void saveLanguage(String code);
  String get userKey;            // 'guest' or the account uid
  void switchUser(String? uid);  // null = guest
}

class InMemoryProgressStore implements ProgressStore {
  InMemoryProgressStore({Map<String, Set<String>>? seed, String? initialLanguage})
    : _all = {
        'guest': {
          for (final e in (seed ?? const {}).entries) e.key: {...e.value},
        },
      },
      _language = initialLanguage;

  final Map<String, Map<String, Set<String>>> _all;
  String _user = 'guest';
  String? _language;

  Map<String, Set<String>> get _ticks => _all.putIfAbsent(_user, () => {});

  @override
  String get userKey => _user;

  @override
  void switchUser(String? uid) => _user = uid ?? 'guest';

  @override
  Map<String, Set<String>> loadTicks() => {
    for (final e in _ticks.entries) e.key: {...e.value},
  };

  @override
  void saveTick(String serviceId, String docId, bool ticked) {
    final set = _ticks.putIfAbsent(serviceId, () => <String>{});
    ticked ? set.add(docId) : set.remove(docId);
  }

  @override
  String? loadLanguage() => _language;

  @override
  void saveLanguage(String code) => _language = code;
}
/// SQLite-backed store: two tables, `ticks` and `prefs`.
/// Everything is loaded into memory at start-up; each change is written
/// through to the database in the background.
class SqliteProgressStore implements ProgressStore {
  SqliteProgressStore._(this._db, this._all, this._language);

  final Database _db;
  final Map<String, Map<String, Set<String>>> _all; // userKey -> service -> docs
  String _user = 'guest';
  String? _language;

  Map<String, Set<String>> get _ticks => _all.putIfAbsent(_user, () => {});

  static Future<SqliteProgressStore> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'docudz.db');
    final db = await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ticks(
            user_id TEXT NOT NULL,
            service_id TEXT NOT NULL,
            doc_id TEXT NOT NULL,
            PRIMARY KEY (user_id, service_id, doc_id)
          )''');
        await db.execute('''
          CREATE TABLE prefs(
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE ticks_new(
              user_id TEXT NOT NULL,
              service_id TEXT NOT NULL,
              doc_id TEXT NOT NULL,
              PRIMARY KEY (user_id, service_id, doc_id)
            )''');
          await db.execute(
              "INSERT INTO ticks_new SELECT 'guest', service_id, doc_id FROM ticks");
          await db.execute('DROP TABLE ticks');
          await db.execute('ALTER TABLE ticks_new RENAME TO ticks');
        }
      },
    );

    final all = <String, Map<String, Set<String>>>{};
    for (final r in await db.query('ticks')) {
      all
          .putIfAbsent(r['user_id'] as String, () => {})
          .putIfAbsent(r['service_id'] as String, () => <String>{})
          .add(r['doc_id'] as String);
    }
    final pref =
        await db.query('prefs', where: 'key = ?', whereArgs: ['language']);
    final language = pref.isEmpty ? null : pref.first['value'] as String;

    return SqliteProgressStore._(db, all, language);
  }

  @override
  String get userKey => _user;

  @override
  void switchUser(String? uid) => _user = uid ?? 'guest';

  @override
  Map<String, Set<String>> loadTicks() => {
        for (final e in _ticks.entries) e.key: {...e.value},
      };

  @override
  void saveTick(String serviceId, String docId, bool ticked) {
    final set = _ticks.putIfAbsent(serviceId, () => <String>{});
    if (ticked) {
      set.add(docId);
      unawaited(_db.insert(
        'ticks',
        {'user_id': _user, 'service_id': serviceId, 'doc_id': docId},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      ));
    } else {
      set.remove(docId);
      unawaited(_db.delete(
        'ticks',
        where: 'user_id = ? AND service_id = ? AND doc_id = ?',
        whereArgs: [_user, serviceId, docId],
      ));
    }
  }

  @override
  String? loadLanguage() => _language;

  @override
  void saveLanguage(String code) {
    _language = code;
    unawaited(_db.insert(
      'prefs',
      {'key': 'language', 'value': code},
      conflictAlgorithm: ConflictAlgorithm.replace,
    ));
  }
}