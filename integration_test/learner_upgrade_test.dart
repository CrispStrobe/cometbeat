import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_project_codec.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/project/project_codec.dart';
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/services/profile_service.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/core/services/project_store.dart';
import 'package:comet_beat/core/services/sri_service.dart';
import 'package:comet_beat/core/storage/database_io.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/core/storage/tutorial_history.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('upgrade legacy learners, restore a backup and reopen storage',
      (tester) async {
    // Exercise the real platform plugin without reading or clearing app data.
    SharedPreferences.setPrefix(
      'upgrade-${DateTime.now().microsecondsSinceEpoch}.',
    );
    final prefs = await SharedPreferences.getInstance();
    final support = await getApplicationSupportDirectory();
    final root = await support.createTemp('upgrade-');
    addTearDown(() async {
      LearnerData.database?.close();
      LearnerData.database = null;
      setLearnerScope(kDefaultLearnerId);
      await root.delete(recursive: true);
      for (final key in prefs.getKeys()) {
        await prefs.remove(key);
      }
    });
    registerAudioProjectCodec();
    await _seedPreferences(prefs);
    await prefs.reload();

    LearnerData.database = FileLearnerDatabase(root);
    final original = ProfileService();
    await original.load();
    expect(original.active.id, 'mia');
    final restored = await original.importAsNew(await original.exportActive());
    expect(restored.id, isNot('mia'));

    LearnerData.database!.close();
    LearnerData.database = FileLearnerDatabase(root);
    await prefs.reload();
    expect(prefs.getKeys(), {'game_progress'});
    final profiles = ProfileService();
    final progress = ProgressService();
    final reviews = SriService();
    final songs = UserSongsService();
    final projects = ProjectStore(prefs);
    profiles
      ..addReloader(progress.load)
      ..addReloader(reviews.loadSriData)
      ..addReloader(songs.load);
    await profiles.load();
    expect(profiles.active.id, restored.id);
    await progress.load();
    await reviews.loadSriData();
    await songs.load();

    Future<void> checkMia() async {
      expect(progress.starsFor('quiz'), 3);
      expect(progress.practicedOn(DateTime(2026, 1, 3)), isTrue);
      expect(reviews.totalTrackedItems, 1);
      expect(songs.songs.single.title, 'Example');
      expect(await TutorialHistory.markSeen('quiz'), isFalse);
      final project = await projects.open('Take');
      final audio = project!.tracks.single.document as DawTimeline;
      final source = audio.tracks.single.clips.single.source as SampleSource;
      expect(source.pcm, hasLength(44100));
      expect(source.pcm[1000], closeTo(0.5, 0.001));
    }

    await checkMia();
    await profiles.switchTo(kDefaultLearnerId);
    expect(progress.starsFor('quiz'), 1);
    expect(reviews.totalTrackedItems, 0);
    expect(songs.songs, isEmpty);
    expect(await projects.list(), isEmpty);
    expect(await TutorialHistory.markSeen('quiz'), isTrue);
    await profiles.switchTo('mia');
    await checkMia();
    await profiles.delete(restored.id);
    await checkMia();
  });
}

Future<void> _seedPreferences(SharedPreferences prefs) async {
  await prefs.setString(
    'learner_profiles_v1',
    '[{"id":"default","name":"First"},{"id":"mia","name":"Mia"}]',
  );
  await prefs.setString('learner_active', 'mia');
  await prefs.setString('game_progress', '{"quiz":{"stars":1}}');
  await prefs.setString('p.mia.game_progress', '{"quiz":{"stars":3}}');
  await prefs.setStringList('p.mia.practice_days', ['2026-01-03']);
  await prefs.setString(
    'p.mia.sri_database',
    '{"quiz":{"id":"quiz","next":"2026-01-04"}}',
  );
  await prefs.setBool('p.mia.tutorial_seen_quiz', true);
  await prefs.setString(
    'p.mia.user_songs',
    '{"songs":[{"id":"1","title":"Example","xml":"<score-partwise/>"}]}',
  );
  final pcm = Float64List(44100)..[1000] = 0.5;
  final project = Project(
    tracks: [
      ProjectTrack(
        id: 'audio',
        kind: AppMode.audio,
        document: DawTimeline(
          tracks: [
            DawTrack(clips: [Clip(source: SampleSource(pcm))]),
          ],
        ),
      ),
    ],
  );
  final document = projectToJsonString(project);
  expect(document.length, greaterThan(65536));
  await prefs.setString(
    'p.mia.projects_v1',
    jsonEncode([
      {'name': 'Take', 'at': 1, 'p': document},
    ]),
  );
}
