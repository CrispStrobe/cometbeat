@TestOn('browser')
library;

import 'package:comet_beat/core/storage/database_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

void main() {
  test('IndexedDB keeps documents across reloads and isolates learners',
      () async {
    final name = 'learner-test-${DateTime.now().microsecondsSinceEpoch}';
    var db = await openLearnerDatabase(name: name);
    addTearDown(() {
      db.close();
      web.window.indexedDB.deleteDatabase(name);
    });
    final document = 'audio' * 20000;
    await db.commit({'p.a.doc': document, 'p.ab.doc': 'safe'});
    db.close();
    db = await openLearnerDatabase(name: name);
    expect(await db.read('p.a.doc'), document);
    await db.deletePrefix('p.a.', metadata: {'learner_active': 'ab'});
    expect(await db.read('learner_active'), 'ab');
    expect(await db.read('p.a.doc'), isNull);
    expect(await db.read('p.ab.doc'), 'safe');
  });
}
