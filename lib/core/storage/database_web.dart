import 'dart:async';
import 'dart:js_interop';

import 'package:comet_beat/core/storage/learner_database.dart';
import 'package:web/web.dart' as web;

Future<LearnerDatabase> openLearnerDatabase({String name = 'comet_learners'}) {
  final ready = Completer<LearnerDatabase>();
  final request = web.window.indexedDB.open(name, 1);
  request.onupgradeneeded = ((web.Event _) {
    (request.result as web.IDBDatabase).createObjectStore('records');
  }).toJS;
  request.onsuccess = ((web.Event _) {
    ready.complete(_BrowserDatabase(request.result as web.IDBDatabase));
  }).toJS;
  request.onerror = ((web.Event _) {
    ready.completeError(StateError('Cannot open learner database'));
  }).toJS;
  return ready.future;
}

class _BrowserDatabase implements LearnerDatabase {
  _BrowserDatabase(this.db);
  final web.IDBDatabase db;

  @override
  Future<String?> read(String key) {
    final result = Completer<String?>();
    final request =
        db.transaction('records'.toJS).objectStore('records').get(key.toJS);
    request.onsuccess = ((web.Event _) {
      final value = request.result;
      result.complete(
        value.isUndefinedOrNull ? null : (value as JSString).toDart,
      );
    }).toJS;
    request.onerror = ((web.Event _) {
      result.completeError(StateError('Cannot read learner data'));
    }).toJS;
    return result.future;
  }

  Future<void> _write(void Function(web.IDBObjectStore) apply) {
    final done = Completer<void>();
    final tx = db.transaction('records'.toJS, 'readwrite');
    tx.oncomplete = ((web.Event _) => done.complete()).toJS;
    tx.onabort = ((web.Event _) {
      done.completeError(StateError('Learner data transaction aborted'));
    }).toJS;
    try {
      apply(tx.objectStore('records'));
    } catch (e, stack) {
      tx.onabort = null;
      tx.abort();
      done.completeError(e, stack);
    }
    return done.future;
  }

  @override
  Future<void> commit(Map<String, String?> changes) => _write((store) {
        for (final entry in changes.entries) {
          final value = entry.value;
          if (value == null) {
            store.delete(entry.key.toJS);
          } else {
            store.put(value.toJS, entry.key.toJS);
          }
        }
      });

  @override
  Future<void> deletePrefix(
    String prefix, {
    Map<String, String> metadata = const {},
  }) =>
      _write((store) {
        for (final entry in metadata.entries) {
          store.put(entry.value.toJS, entry.key.toJS);
        }
        store.delete(web.IDBKeyRange.bound(prefix.toJS, '$prefix\uffff'.toJS));
      });

  @override
  void close() => db.close();
}
