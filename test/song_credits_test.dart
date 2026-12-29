import 'dart:convert';

import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/features/games/songs/imported_song.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _first = LicensedWork(
  title: 'Source A',
  license: 'CC BY 4.0',
  creator: 'A. Writer',
  url: 'https://example.org/a',
);
const _second = LicensedWork(title: 'Source B', license: 'CC BY-SA 4.0');

ImportedSong _reopen(ImportedSong song) => ImportedSong.fromJson(
      jsonDecode(jsonEncode(song.toJson())) as Map<String, dynamic>,
    );

void main() {
  final score = Score.simple(notes: 'c4:q');
  final xml = scoreToMusicXml(score);

  test('cut, paste, clear and undo keep credits with the copied music', () {
    final doc = ScoreDocument()
      ..loadScore(score, credits: const [_first])
      ..selectIndex(0)
      ..cutSelection();
    expect(doc.credits, isEmpty);
    doc.loadScore(score, credits: const [_second]);
    doc.paste();
    expect(doc.credits, [_second, _first]);
    doc.undo();
    expect(doc.credits, [_second]);
    doc.redo();
    doc.clearAll();
    expect(doc.credits, isEmpty);
    doc.undo();
    expect(doc.credits, [_second, _first]);
  });

  test('an import, its replacement and undo keep credits with the notes', () {
    final doc = ScoreDocument();
    final credits = [_first];
    doc.loadScore(score, credits: credits);
    credits.clear();
    expect(doc.credits, [_first]);
    doc.loadScore(score, credits: const [_second]);
    expect(doc.credits, [_second]);
    doc.undo();
    expect(doc.credits, [_first]);
    doc.redo();
    expect(doc.credits, [_second]);
    doc.loadScore(score);
    expect(doc.credits, isEmpty);
  });

  test('a Workshop copy keeps every distinct source through edits and reload',
      () {
    final song = ImportedSong.fromWorkshop(
      id: 's',
      title: 'Combined',
      musicXml: xml,
      credits: ScoreCredits.shared(const [_first, _second, _first]),
      hasSourceImage: true,
    );
    final loaded = _reopen(song.withDerivedMetadata());
    expect(loaded.credits, [_first, _second]);
    expect(loaded.attribution, contains(_first.creditLine));
    expect(loaded.attribution, contains(_second.creditLine));
    expect(obligationsFor(loaded.credits).requiresShareAlike, isTrue);
    final edited = _reopen(
      loaded.withMusicXml(xml, credits: ScoreCredits.shared(const [_first])),
    );
    expect(edited.credits, [_first]);
    expect(edited.sourceUrl, _first.url);
    expect(edited.hasSourceImage, isTrue);
    expect(edited.id, 's');
    expect(edited.title, 'Combined');
    expect(edited.attribution, _first.creditLine);
    expect(obligationsFor(edited.credits).requiresShareAlike, isFalse);
    expect(_reopen(edited.withMusicXml(xml)).credits, [_first]);
  });

  test('a legacy credit stays visible without guessing terms from a title', () {
    final old = ImportedSong(
      id: 'old',
      title: 'CC0 in the title',
      musicXml: xml,
      attribution: 'Original credit line',
      sourceUrl: _first.url,
    );
    final saved = _reopen(old.withMusicXml(xml, credits: old.scoreCredits));
    expect(saved.attribution, old.attribution);
    expect(saved.credits.single.source, old.attribution);
    expect(saved.credits.single.url, _first.url);
    expect(obligationsFor(saved.credits).hasProblem, isTrue);
    final own = ImportedSong(id: 'own', title: 'My song', musicXml: xml);
    expect(_reopen(own).credits, isEmpty);
    expect(own.toJson(), isNot(contains('provenance')));
  });
}
