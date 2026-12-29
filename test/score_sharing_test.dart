import 'dart:io';

import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/storage/database_io.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/shared/music_io/score_export.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _upper = LicensedWork(
  title: 'Upper study',
  license: 'CC BY 4.0',
  creator: 'A. Teacher',
  url: 'https://example.invalid/upper',
);
const _lower = LicensedWork(
  title: 'Lower study',
  license: 'CC BY 4.0',
  creator: 'B. Teacher',
  url: 'https://example.invalid/lower',
);

void main() {
  for (final format in [
    ExportFormat.mscz,
    ExportFormat.krn,
    ExportFormat.abc,
  ]) {
    test('the ${format.ext} export picker keeps the staff order', () async {
      final score = MultiPartScore([
        Score.simple(notes: 'c4:w'),
        Score.simple(notes: 'g4:w'),
      ]);
      final source = ScoreExport(
        score: score.parts.first,
        ensemble: score,
        names: const ['First', 'Second'],
      );
      final bytes = await format.bytes(source);
      final restored = decodeMusicFile('parts.${format.ext}', bytes);
      expect(restored.parts, hasLength(2));
      expect(
        [
          for (final part in restored.parts)
            for (final bar in part.measures)
              for (final note in bar.elements.whereType<NoteElement>())
                note.pitches.single.midiNumber,
        ],
        [60, 67],
      );
    });
  }

  TestWidgetsFlutterBinding.ensureInitialized();

  for (final format in [ExportFormat.musicxml, ExportFormat.mxl]) {
    test('offline ${format.ext} transfer between two learner libraries',
        () async {
      SharedPreferences.setMockInitialValues({});
      final root = await Directory.systemTemp.createTemp('score-sharing-');
      LearnerData.database = FileLearnerDatabase(root);
      addTearDown(() async {
        await LearnerData.ordered(() async {});
        LearnerData.database?.close();
        LearnerData.database = null;
        setLearnerScope(kDefaultLearnerId);
        await root.delete(recursive: true);
      });

      Future<UserSongsService> reopen(String learner) async {
        await LearnerData.ordered(() async {});
        LearnerData.database!.close();
        LearnerData.database = FileLearnerDatabase(root);
        setLearnerScope(learner);
        final library = UserSongsService();
        await library.load();
        return library;
      }

      final duet = MultiPartScore([
        Score.simple(notes: 'c4:q').copyWith(
          metadata: const ScoreMetadata(title: 'Duet'),
        ),
        Score.simple(notes: 'e3:q'),
      ]);
      final source = ScoreExport(
        score: duet.parts.first,
        ensemble: duet,
        names: const ['Flute', 'Cello'],
        credits: ScoreCredits.byPart(const [
          [_upper],
          [_lower],
        ]),
      );
      final sender = await reopen('sender');
      sender.addSong(
        ImportedSong.fromWorkshop(
          id: 'original',
          title: 'Duet',
          musicXml: source.musicXml(),
          credits: source.credits,
          hasSourceImage: true,
        ),
      );
      sender.createCollection('Lessons', id: 'book');
      sender.addSongToCollection('book', 'original');
      final original = sender.songs.single.toJson();
      final bytes = await format.bytes(source);

      final receiver = await reopen('receiver');
      expect(receiver.songs, isEmpty);
      final received = ImportedSong.fromMusicXml(
        id: 'received',
        musicXml: bytesToMusicXml(format.ext, bytes),
      );
      receiver.addSong(received);
      final library = await reopen('receiver');
      final imported = library.songs.single;
      expect(imported.title, 'Duet');
      expect(imported.hasSourceImage, isFalse);
      expect(imported.credits.map((w) => w.url), [_upper.url, _lower.url]);
      final document = MultiPartDocument.fromMultiPartScore(
        imported.multiPart,
        credits: imported.scoreCredits,
      );
      addTearDown(document.dispose);
      expect(document.names, ['Flute', 'Cello']);
      document.removePart(0);
      final copy = ScoreExport(
        score: document.activePart.buildScore(),
        names: document.names,
        credits: document.scoreCredits,
      );
      library.addSong(
        ImportedSong.fromWorkshop(
          id: 'copy',
          title: 'Cello part',
          musicXml: copy.musicXml(),
          credits: copy.credits,
        ),
      );
      final saved = await reopen('receiver');
      expect(saved.songs.map((s) => s.id), ['received', 'copy']);
      expect(saved.songs.first.musicXml, imported.musicXml);
      expect(saved.songs.last.sourceUrl, _lower.url);
      expect(saved.songs.last.credits, [_lower]);
      expect(musicXmlCredits(saved.songs.last.multiPart).all, [_lower]);
      final unchanged = await reopen('sender');
      expect(unchanged.songs.single.toJson(), original);
      expect(unchanged.songsInCollection('book').single.id, 'original');
    });
  }
}
