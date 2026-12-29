import 'dart:io';
import 'dart:math';

import 'package:comet_beat/core/storage/learner_database.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

Future<LearnerDatabase> openLearnerDatabase() async =>
    FileLearnerDatabase(await getApplicationSupportDirectory());

/// SQLite stores learner records and the project index. Large payloads live
/// in immutable files. Publish their names only after flushing the contents.
class FileLearnerDatabase implements LearnerDatabase {
  FileLearnerDatabase(Directory root)
      : _files = Directory('${root.path}/comet_documents_v1'),
        _db = sqlite3.open('${root.path}/comet_learners.sqlite') {
    _files.createSync(recursive: true);
    _db.execute('CREATE TABLE IF NOT EXISTS records_v1 ('
        'key TEXT PRIMARY KEY, value TEXT, file TEXT, '
        'CHECK ((value IS NULL) != (file IS NULL)))');
  }

  final Directory _files;
  final Database _db;
  final _random = Random.secure();
  File _file(String name) {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(name)) {
      throw const FormatException('Invalid document identifier');
    }
    return File('${_files.path}/$name');
  }

  @override
  Future<String?> read(String key) async {
    final rows =
        _db.select('SELECT value, file FROM records_v1 WHERE key=?', [key]);
    if (rows.isEmpty) return null;
    final file = rows.single['file'] as String?;
    if (file != null) return _file(file).readAsString();
    return rows.single['value'] as String;
  }

  @override
  Future<void> commit(Map<String, String?> changes) async {
    final staged = <String, String>{};
    final retired = <String>[];
    try {
      for (final entry in changes.entries) {
        final value = entry.value;
        if (value == null || value.length < 65536) continue;
        final name = List.generate(
          16,
          (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
        final file = await _file(name).create(exclusive: true);
        staged[entry.key] = name;
        await file.writeAsString(value, flush: true);
      }
      _db.execute('BEGIN IMMEDIATE');
      try {
        for (final entry in changes.entries) {
          final key = entry.key;
          for (final row in _db.select(
            'SELECT file FROM records_v1 WHERE key=? AND file IS NOT NULL',
            [key],
          )) {
            retired.add(row['file'] as String);
          }
          if (entry.value == null) {
            _db.execute('DELETE FROM records_v1 WHERE key=?', [key]);
          } else {
            final file = staged[key];
            _db.execute(
              'INSERT OR REPLACE INTO records_v1(key,value,file) VALUES(?,?,?)',
              [key, file == null ? entry.value : null, file],
            );
          }
        }
        _db.execute('COMMIT');
      } catch (_) {
        _db.execute('ROLLBACK');
        rethrow;
      }
    } catch (_) {
      await _remove(staged.values);
      rethrow;
    }
    await _remove(retired);
  }

  Future<void> _remove(Iterable<String> names) async {
    for (final name in names) {
      try {
        await _file(name).delete();
      } on FileSystemException {
        // A cleanup error must not report a committed save as failed.
      }
    }
  }

  @override
  Future<void> deletePrefix(
    String prefix, {
    Map<String, String> metadata = const {},
  }) =>
      commit({
        ...metadata,
        for (final row in _db.select(
          'SELECT key FROM records_v1 WHERE instr(key, ?) = 1',
          [prefix],
        ))
          row['key'] as String: null,
      });

  @override
  void close() => _db.close();
}
