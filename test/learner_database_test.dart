import 'dart:convert';
import 'dart:io';

import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/services/profile_service.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/core/services/project_store.dart';
import 'package:comet_beat/core/storage/database_io.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/core/storage/tutorial_history.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

class _TestDatabase extends FileLearnerDatabase {
  _TestDatabase(super.root);
  bool failWrites = false;

  @override
  Future<void> commit(Map<String, String?> changes) async {
    if (failWrites) throw const FileSystemException('Storage full');
    await super.commit(changes);
  }
}

void main() {
  late Directory root;
  late _TestDatabase db;
  setUp(() {
    root = Directory.systemTemp.createTempSync('learner-storage');
    db = _TestDatabase(root);
    LearnerData.database = db;
    SharedPreferences.setMockInitialValues({});
    setLearnerScope(kDefaultLearnerId);
  });
  tearDown(() {
    db.close();
    LearnerData.database = null;
    setLearnerScope(kDefaultLearnerId);
    root.deleteSync(recursive: true);
  });

  test('concurrent profile changes survive a fresh service', () async {
    final profiles = ProfileService();
    await profiles.load();
    final added =
        await Future.wait([profiles.add('First'), profiles.add('Next')]);
    final reopened = ProfileService();
    await reopened.load();
    expect(
      reopened.profiles.map((profile) => profile.name),
      ['', 'First', 'Next'],
    );
    expect(reopened.active.id, added.last.id);
    expect(reopened.canDelete('unknown'), isFalse);
    expect(await db.read('learner_active'), added.last.id);
  });

  test('a missing file is never overwritten with empty progress', () async {
    await db.commit({'game_progress': ' ' * 70000});
    root
        .listSync()
        .whereType<Directory>()
        .single
        .listSync()
        .single
        .deleteSync();
    final progress = ProgressService();
    await progress.load();
    progress.recordResult('quiz', score: 100, stars: 3);
    await expectLater(
      LearnerData.ordered(() => db.read('game_progress')),
      throwsA(isA<FileSystemException>()),
    );
    await expectLater(
      ProfileService().exportActive(),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('a damaged legacy project is retained and blocks incomplete backups',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('projects_v1', 'broken');
    await expectLater(ProfileService().exportActive(), throwsFormatException);
    expect(prefs.getString('projects_v1'), 'broken');
  });

  test('backup waits for a successful retry after a failed save', () async {
    final original = FlutterError.onError;
    FlutterErrorDetails? reported;
    FlutterError.onError = (details) => reported = details;
    try {
      final progress = ProgressService();
      final profiles = ProfileService();
      await progress.load();
      db.failWrites = true;
      progress.recordResult('quiz', score: 100, stars: 2);
      await LearnerData.ordered(() async {});
      expect(reported, isNotNull);
      db.failWrites = false;
      await expectLater(profiles.exportActive(), throwsStateError);
      progress.recordResult('quiz', score: 200, stars: 3);
      final raw = await profiles.exportActive();
      final backup = jsonDecode(raw) as Map<String, dynamic>;
      expect(backup['data']['progress']['quiz']['plays'], 2);
    } finally {
      FlutterError.onError = original;
    }
  });

  test('large documents survive restart and are retired on replacement',
      () async {
    final text = 'sample' * 20000;
    await db.commit({'p.a.doc': text, 'p.ab.doc': 'safe'});
    db.close();
    db = _TestDatabase(root);
    LearnerData.database = db;
    expect(await db.read('p.a.doc'), text);
    final files = root.listSync().whereType<Directory>().single;
    expect(files.listSync(), hasLength(1));
    await db.commit({'p.a.doc': 'smaller'});
    expect(files.listSync(), isEmpty);
    await db.deletePrefix('p.a.');
    expect(await db.read('p.a.doc'), isNull);
    expect(await db.read('p.ab.doc'), 'safe');
  });

  test('a crash after writing the project index resumes without a rewrite',
      () async {
    final prefs = await SharedPreferences.getInstance();
    const saved = [
      {'name': 'Old', 'at': 1, 'p': '{"v":1,"tracks":[]}'},
    ];
    await prefs.setString('projects_v1', jsonEncode(saved));
    await db.commit(ProjectStore.restore('', saved));
    db.close();
    db = _TestDatabase(root)..failWrites = true;
    LearnerData.database = db;
    final backup = jsonDecode(await ProfileService().exportActive())
        as Map<String, dynamic>;
    expect(backup['data']['projects'], saved);
    expect(prefs.containsKey('projects_v1'), isFalse);
  });

  test('an interrupted migration never replaces a newer project', () async {
    final prefs = await SharedPreferences.getInstance();
    const old = [
      {'name': 'Old', 'at': 1, 'p': '{"v":1,"tracks":[]}'},
    ];
    await prefs.setString('projects_v1', jsonEncode(old));
    await db.commit(ProjectStore.restore('', old));
    const updated = '{"v":1,"name":"Edited","tracks":[]}';
    await db.commit({'project_v2:Old': updated});
    expect((await ProjectStore(prefs).open('Old'))!.name, 'Edited');
    await expectLater(ProfileService().exportActive(), throwsFormatException);
    expect(prefs.getString('projects_v1'), jsonEncode(old));
    expect(await db.read('project_v2:Old'), updated);
  });

  test('a database error rolls back deletion of both the profile and its data',
      () async {
    final profiles = ProfileService();
    await profiles.load();
    final added = await profiles.add('Mia');
    final key = learnerKey('song');
    final text = 'sample' * 20000;
    await db.commit({key: text});
    final sql = sqlite3.open('${root.path}/comet_learners.sqlite');
    addTearDown(sql.close);
    sql.execute('CREATE TRIGGER reject_delete BEFORE DELETE ON records_v1 '
        "BEGIN SELECT RAISE(ABORT, 'fixture'); END");
    await expectLater(
      profiles.delete(added.id),
      throwsA(isA<SqliteException>()),
    );
    expect(profiles.canDelete(added.id), isTrue);
    expect(profiles.active.id, added.id);
    expect(learnerKey('song'), key);
    final reopened = ProfileService();
    await reopened.load();
    expect(reopened.canDelete(added.id), isTrue);
    expect(reopened.active.id, added.id);
    expect(await db.read(key), text);
    sql.execute('DROP TRIGGER reject_delete');
    await reopened.delete(added.id);
    expect(reopened.active.id, kDefaultLearnerId);
    expect(await db.read(key), isNull);
    expect(root.listSync().whereType<Directory>().single.listSync(), isEmpty);
  });

  test('tutorial flags migrate once and follow the original learner', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_seen_quiz', true);
    await prefs.setBool('tutorial_seen_read', false);
    await prefs.setBool('p.b.tutorial_seen_quiz', true);
    expect(await TutorialHistory.markSeen('quiz'), isFalse);
    expect(prefs.containsKey('tutorial_seen_quiz'), isFalse);
    expect(prefs.getBool('p.b.tutorial_seen_quiz'), isTrue);
    final visits = await Future.wait([
      TutorialHistory.markSeen('read'),
      TutorialHistory.markSeen('read'),
    ]);
    expect(visits, [true, false]);
    final pending = TutorialHistory.reset('quiz');
    setLearnerScope('b');
    await pending;
    expect(await TutorialHistory.markSeen('quiz'), isFalse);
    setLearnerScope(kDefaultLearnerId);
    expect(await TutorialHistory.markSeen('quiz'), isTrue);
  });

  test('a failed restore publishes neither a learner nor tutorial flags',
      () async {
    final profiles = ProfileService();
    await profiles.load();
    await TutorialHistory.markSeen('quiz');
    final backup = await profiles.exportActive();
    db.failWrites = true;
    await expectLater(
      profiles.importAsNew(backup),
      throwsA(isA<FileSystemException>()),
    );
    expect(profiles.profiles, hasLength(1));
    expect(await db.read('learner_active'), isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    db.failWrites = false;
    final restored = await profiles.importAsNew(backup);
    expect(await db.read('p.${restored.id}.tutorials_v1'), '["quiz"]');
    expect(await TutorialHistory.markSeen('quiz'), isFalse);
  });

  test('legacy progress and projects migrate, back up and restore', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('game_progress', '{"quiz":{"stars":2}}');
    await prefs.setStringList('practice_days', ['2026-01-03']);
    await prefs.setString(
      'projects_v1',
      jsonEncode([
        {'name': 'Old', 'at': 1, 'p': '{"v":1,"tracks":[]}'},
      ]),
    );
    final profiles = ProfileService();
    final progress = ProgressService();
    profiles.addReloader(progress.load);
    await profiles.load();
    await progress.load();
    expect(progress.starsFor('quiz'), 2);
    expect(progress.practicedOn(DateTime(2026, 1, 3)), isTrue);
    final store = ProjectStore(prefs);
    await Future.wait([store.save('A', Project()), store.save('B', Project())]);
    expect(await store.list(), hasLength(3));
    expect(prefs.containsKey('projects_v1'), isFalse);
    expect(prefs.containsKey('game_progress'), isFalse);
    progress.recordResult('quiz', score: 100, stars: 3);
    final backup = await profiles.exportActive();
    final restored = await profiles.importAsNew(backup);
    expect(progress.starsFor('quiz'), 3);
    expect(await store.list(), hasLength(3));
    expect(await store.open('A'), isNotNull);
    await profiles.delete(restored.id);
    expect(await db.read('p.${restored.id}.project_v2:A'), isNull);
    expect(await store.open('A'), isNotNull);
  });
}
