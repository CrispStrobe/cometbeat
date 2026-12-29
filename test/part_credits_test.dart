import 'dart:convert';

import 'package:comet_beat/core/audio/daw_project.dart';
import 'package:comet_beat/core/audio/daw_sources.dart' show ScoreSource;
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/features/games/songs/imported_song.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _a = LicensedWork(title: 'A', license: 'CC BY 4.0');
const _b = LicensedWork(title: 'B', license: 'CC BY-SA 4.0');

MultiPartDocument _duet() {
  final doc = MultiPartDocument()..addPart();
  doc.parts.first.loadScore(Score.simple(notes: 'c4:q'), credits: const [_a]);
  doc.parts.last.loadScore(Score.simple(notes: 'd4:q'), credits: const [_b]);
  return doc;
}

ImportedSong _reopen(ImportedSong song) => ImportedSong.fromJson(
      jsonDecode(jsonEncode(song.toJson())) as Map<String, dynamic>,
    );

void main() {
  test('Song Book reload and deletion keep just the surviving source', () {
    final doc = _duet();
    final saved = _reopen(
      ImportedSong.fromWorkshop(
        id: 'duet',
        title: 'Two parts',
        musicXml: multiPartToMusicXml(doc.buildMultiPart()),
        credits: doc.scoreCredits,
      ),
    );
    final reopened = MultiPartDocument.fromMultiPartScore(
      saved.multiPart,
      credits: saved.scoreCredits,
    );
    expect(reopened.parts.first.credits, [_a]);
    expect(reopened.parts.last.credits, [_b]);
    reopened.removePart(1);
    expect(reopened.credits, [_a]);
    final edited = _reopen(
      saved.withMusicXml(
        multiPartToMusicXml(reopened.buildMultiPart()),
        credits: reopened.scoreCredits,
      ),
    );
    expect(edited.credits, [_a]);
    expect(edited.attribution, _a.creditLine);
    expect(obligationsFor(edited.credits).requiresShareAlike, isFalse);
  });

  test(
      'updating the same entry replaces the mapping even with the same sources',
      () {
    final doc = _duet();
    final saved = ImportedSong.fromWorkshop(
      id: 'duet',
      title: 'Two parts',
      musicXml: multiPartToMusicXml(doc.buildMultiPart()),
      credits: doc.scoreCredits,
    );
    doc.addPart();
    doc.movePart(2, 0);
    final edited = _reopen(
      saved.withMusicXml(
        multiPartToMusicXml(doc.buildMultiPart()),
        credits: doc.scoreCredits,
      ),
    );
    expect(edited.credits, saved.credits);
    final loaded = MultiPartDocument()
      ..loadMultiPart(edited.multiPart, credits: edited.scoreCredits);
    expect(loaded.parts[0].credits, isEmpty);
    expect(loaded.parts[1].credits, [_a]);
    expect(loaded.parts[2].credits, [_b]);
    loaded.movePart(2, 0);
    expect(loaded.scoreCredits.forPart(0, 3), [_b]);
  });

  test('DAW clip reopening and returning to the editor preserve assignments',
      () {
    final doc = _duet();
    final daw = DawService();
    daw.addClip(ScoreSource(doc.buildMultiPart()), credits: doc.scoreCredits);
    final clip =
        projectFromJson(projectToJson(daw.timeline)).tracks.first.clips.single;
    final source = clip.source as ScoreSource;
    final loaded = MultiPartDocument.fromMultiPartScore(
      source.score,
      credits: clip.scoreCredits,
    );
    loaded.removePart(0);
    final reopened = DawService();
    reopened.timeline.tracks.first.clips.add(clip);
    reopened.replaceScoreClipSource(
      source,
      loaded.buildMultiPart(),
      credits: loaded.scoreCredits,
    );
    expect(reopened.licenseObligations().works, [_b]);
    reopened.undo();
    final restored = reopened.timeline.tracks.first.clips.single;
    expect(restored.scoreCredits.forPart(0, 2), [_a]);
    expect(restored.scoreCredits.forPart(1, 2), [_b]);
  });

  test('shared sources survive removal and the uncredited part stays empty',
      () {
    final credits = ScoreCredits.byPart(const [
      [_a, _b],
      [_b],
      [],
    ]);
    final stored = credits.toJson();
    expect(stored['provenance'], _a.toJson());
    expect(stored['additionalCredits'], [_b.toJson()]);
    final restored = ScoreCredits.fromJson(stored);
    expect(restored.forPart(0, 3), [_a, _b]);
    expect(restored.forPart(1, 3), [_b]);
    expect(restored.forPart(2, 3), isEmpty);
    expect(restored.forPart(0, 2), [_a, _b]);
  });

  test('old or damaged mappings keep the aggregate credits on every part', () {
    final old = ScoreCredits.shared(const [_a, _b]).toJson();
    expect(old.containsKey('partCredits'), isFalse);
    for (final bad in <Object?>[
      null,
      'corrupt',
      [
        [],
        [0],
      ],
      [
        [0],
        [1, 9],
      ],
      [
        [0],
        [-1, 1],
      ],
      [
        [0],
        [1.5],
      ],
      [
        [0],
        'bad',
      ],
    ]) {
      final restored = ScoreCredits.fromJson({...old, 'partCredits': bad});
      expect(restored.forPart(0, 2), [_a, _b]);
      expect(restored.forPart(1, 2), [_a, _b]);
    }
  });
}
