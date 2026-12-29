import 'dart:async';
import 'dart:convert';

import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/storage/learner_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serializes mutations while allowing later work to run after an error.
class StorageQueue {
  Future<void>? _tail;

  Future<T> run<T>(Future<T> Function() body) {
    final result = (_tail ?? Future<void>.value()).then((_) => body());
    // Release the completed future and its zone when the queue drains.
    final tail = result.then<void>((_) {}, onError: (Object _) {});
    _tail = tail;
    unawaited(
      tail.then((_) {
        if (identical(_tail, tail)) _tail = null;
      }),
    );
    return result;
  }
}

/// Serialize read-modify-write operations, including backups. Capture the
/// learner before enqueueing, never from inside an asynchronous operation.
class LearnerData {
  static LearnerDatabase? database;
  static final _queue = StorageQueue();
  static final _failed = <String>{};

  static Future<T> ordered<T>(Future<T> Function() body) => _queue.run(body);

  /// A failed background write must neither poison the queue nor allow a
  /// subsequent backup to claim it contains the latest results.
  static Future<void> save(Map<String, String> changes) => ordered(() async {
        try {
          await commit(changes);
          _failed.removeAll(changes.keys);
        } catch (error, stack) {
          _failed.addAll(changes.keys);
          FlutterError.reportError(
            FlutterErrorDetails(exception: error, stack: stack),
          );
        }
      });

  static void checkSaved(String id) {
    if (_failed.any(
      (key) =>
          key.startsWith(learnerKeyFor(id, '')) &&
          (id != kDefaultLearnerId || !key.startsWith('p.')),
    )) {
      throw StateError('Pending learner changes could not be saved');
    }
  }

  static Future<String?> read(String key) async {
    final db = database;
    if (db != null) {
      final stored = await db.read(key);
      if (stored != null) return stored;
    }
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.get(key);
    if (old == null) return null;
    final value = old is String ? old : jsonEncode(old);
    // Copy first, verify, then retire only this legacy preference.
    if (db != null) {
      await db.commit({key: value});
      if (await db.read(key) != value) {
        throw StateError('Migration failed: $key');
      }
      await prefs.remove(key);
    }
    return value;
  }

  static Future<void> commit(Map<String, String?> changes) async {
    final db = database;
    if (db != null) return db.commit(changes);
    // Compatibility for embedders and tests that do not run main().
    final prefs = await SharedPreferences.getInstance();
    for (final entry in changes.entries) {
      final key = entry.key;
      final value = entry.value;
      final ok = value == null
          ? await prefs.remove(key)
          : (key == 'practice_days' ||
                  (!key.contains(':') && key.endsWith('.practice_days')))
              ? await prefs.setStringList(
                  key,
                  (jsonDecode(value) as List).cast<String>(),
                )
              : await prefs.setString(key, value);
      if (!ok) throw StateError('Failed to store $key');
    }
  }

  static Future<void> delete(String id, Map<String, String> metadata) async {
    if (id == kDefaultLearnerId || id.isEmpty) throw ArgumentError.value(id);
    final prefix = learnerKeyFor(id, '');
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getKeys().where((key) => key.startsWith(prefix)).toList();
    final db = database;
    if (db == null) {
      await commit({...metadata, for (final key in old) key: null});
    } else {
      await db.deletePrefix(prefix, metadata: metadata);
      // The database has committed. A preferences cleanup failure must not
      // leave an in-memory profile pointing at deleted records.
      for (final key in old) {
        try {
          if (!await prefs.remove(key)) throw StateError('Cannot remove $key');
        } catch (error, stack) {
          FlutterError.reportError(
            FlutterErrorDetails(exception: error, stack: stack),
          );
        }
      }
    }
    _failed.removeWhere((key) => key.startsWith(prefix));
  }
}
