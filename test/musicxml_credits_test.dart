import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/features/games/songs/imported_song.dart';
import 'package:comet_beat/features/library/content_source.dart';
import 'package:comet_beat/features/library/teaching_scores.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/features/workshop/model/score_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _upper = LicensedWork(
  title: 'Warm-up & variation',
  license: 'CC BY 4.0',
  creator: 'A. Müller',
  source: 'Teaching set',
  url: 'https://example.invalid/score?a=1&b=2',
);
const _lower = LicensedWork(title: 'Lower exercise', license: 'CC0');
final _credits = ScoreCredits.byPart(const [
  [_upper],
  [_lower],
]);

MultiPartScore _duet({bool brace = false}) => MultiPartScore(
      [
        Score.simple(notes: 'c4:q').copyWith(
          metadata: const ScoreMetadata(
            title: 'Study',
            copyright: 'Original rights',
            extras: {'cometbeat.fx': 'gain'},
          ),
        ),
        Score.simple(notes: 'e3:q'),
      ],
      brackets: [
        if (brace) const StaffBracket(0, 1, kind: StaffBracketKind.brace),
      ],
    );

String _write(MultiPartScore score, ScoreCredits credits) => creditedMusicXml(
      score: score.parts.first,
      ensemble: score,
      names: const ['Flute', 'Cello'],
      credits: credits,
    );

MultiPartScore _read(String xml, {bool compressed = false}) => importMultiPart(
      compressed ? 'test.MXL' : 'test.musicxml',
      compressed
          ? writeMusicXmlToMxl(xml)
          : Uint8List.fromList(utf8.encode(xml)),
    );

LibraryItem _item(
  String license, {
  String kind = 'score',
  String creator = 'Author',
  String format = 'musicxml',
}) =>
    LibraryItem(
      sourceId: 'fixture',
      sourceName: 'Teaching set',
      id: '1',
      title: 'Study',
      composer: creator,
      collection: kind,
      declaredLicense: license,
      downloadUrl: Uri.parse('https://example.invalid/item'),
      format: format,
    );

void main() {
  test('uncredited exports leave third-party metadata alone', () {
    final score = _duet();
    final xml = _write(score, const ScoreCredits.empty());
    expect(
      xml,
      multiPartToMusicXml(score, partNames: const ['Flute', 'Cello']),
    );
    expect(musicXmlCredits(_read(xml)).all, isEmpty);
  });

  for (final compressed in [false, true]) {
    test('per-part credits survive transfer files, compressed = $compressed',
        () {
      final original = _duet();
      final xml = _write(original, _credits);
      expect(xml, contains('A. Müller'));
      expect(xml, contains('cometbeat.attribution'));
      expect(original.parts.first.metadata.extras, {'cometbeat.fx': 'gain'});
      final score = _read(xml, compressed: compressed);
      expect(score.parts.first.metadata.copyright, 'Original rights');
      final doc = MultiPartDocument.fromMultiPartScore(score);
      expect(doc.names, ['Flute', 'Cello']);
      expect(doc.parts.first.credits, [_upper]);
      expect(doc.parts.last.credits, [_lower]);
      expect(doc.parts.first.metadata.extras, {'cometbeat.fx': 'gain'});
      doc.removePart(1);
      final saved = _write(doc.buildMultiPart(), doc.scoreCredits);
      expect(saved, isNot(contains(_lower.title)));
      expect(musicXmlCredits(_read(saved)).all, [_upper]);
      doc.undo();
      expect(doc.parts.last.credits, [_lower]);
    });
  }

  test('Song Book preserves source XML, decoded titles and credit assignments',
      () {
    final xml = _write(_duet(), _credits).replaceFirst(
      '<work-title>Study</work-title>',
      '<work-title>Study &amp; variation</work-title><!-- teaching notes -->',
    );
    for (final format in ['MusicXML', 'mxl']) {
      final bytes = format == 'mxl'
          ? writeMusicXmlToMxl(xml)
          : Uint8List.fromList(utf8.encode(xml));
      final song = ImportedSong.fromMusicXml(
        id: 'song',
        musicXml: bytesToMusicXml(format, bytes),
        fallback: 'File',
      );
      expect(song.title, 'Study & variation');
      expect(song.musicXml, xml);
      expect(song.scoreCredits.forPart(0, 2), [_upper]);
      expect(song.scoreCredits.forPart(1, 2), [_lower]);
    }
    final renamed = ImportedSong.fromMusicXml(
      id: 'copy',
      title: ' My copy ',
      musicXml: xml,
    );
    expect(renamed.title, 'My copy');
  });

  test(
      'removing or moving the first part keeps the copy title and remaining sources',
      () {
    final doc =
        MultiPartDocument.fromMultiPartScore(_read(_write(_duet(), _credits)));
    final first = doc.parts.first;
    first.setMetadata(first.metadata.copyWith(title: 'Copy of Study'));
    doc.setActive(1);
    final second = doc.activePart;
    doc.removePart(0);
    expect(doc.activePart, same(second));
    expect(doc.parts.first.metadata.title, 'Copy of Study');
    expect(doc.parts.first.metadata.instrument, 'Cello');
    expect(doc.credits, [_lower]);
    final saved = _read(
      creditedMusicXml(
        score: doc.activePart.buildScore(),
        names: doc.names,
        credits: doc.scoreCredits,
      ),
    );
    expect(saved.parts.first.metadata.title, 'Copy of Study');
    expect(saved.parts.first.metadata.instrument, 'Cello');
    expect(musicXmlCredits(saved).all, [_lower]);
    doc.undo();
    expect(doc.parts.first, same(first));
    expect(doc.parts.first.metadata.title, 'Copy of Study');
    expect(doc.credits, [_upper, _lower]);
    doc.movePart(0, 1);
    expect(doc.parts.first.metadata.title, 'Copy of Study');
    expect(doc.credits, [_lower, _upper]);
    doc.undo();
    expect(doc.parts.first, same(first));
    expect(doc.credits, [_upper, _lower]);
  });

  test('a braced pair keeps both source rows in the shared header', () {
    final score = _read(_write(_duet(brace: true), _credits));
    final credits = musicXmlCredits(score);
    expect(credits.all, [_upper, _lower]);
    expect(credits.forPart(0, 2), [_upper]);
    expect(credits.forPart(1, 2), [_lower]);
  });

  test('extracting a single part replaces the old table and keeps its notice',
      () {
    final duet = _read(_write(_duet(), _credits));
    final selected = musicXmlCredits(duet).forPart(0, 2);
    final xml = creditedMusicXml(
      score: duet.parts.first,
      names: const [],
      credits: ScoreCredits.shared(selected),
    );
    expect(xml, isNot(contains(_lower.title)));
    final score = _read(xml);
    expect(
      score.parts.first.metadata.extras['cometbeat.attribution'],
      contains(_upper.url!),
    );
    final song = ImportedSong.fromWorkshop(
      id: 'new',
      title: 'Copy',
      musicXml: xml,
      credits: musicXmlCredits(score),
    );
    final saved = ImportedSong.fromJson(song.toJson());
    expect(saved.attribution, _upper.creditLine);
    expect(saved.sourceUrl, _upper.url);
    expect(saved.credits, [_upper]);
    expect(obligationsFor(saved.credits).requiresAttribution, isTrue);
  });

  test('malformed credit tables fail and invalid assignments keep all sources',
      () {
    MultiPartScore tagged(String tag) => MultiPartScore([
          _duet().parts.first.copyWith(
                metadata: ScoreMetadata(extras: {'cometbeat.credits.v1': tag}),
              ),
        ]);
    for (final broken in [
      '{',
      '{}',
      '{"provenance":5}',
      '{"additionalCredits":true}',
    ]) {
      expect(() => musicXmlCredits(tagged(broken)), throwsFormatException);
    }
    final credits = musicXmlCredits(tagged(jsonEncode(_credits.toJson())));
    expect(credits.forPart(0, 1), [_upper, _lower]);
  });

  test('teaching catalog requires a score and an eligible declaration', () {
    for (final license in ['CC0', 'Public Domain', 'CC BY 4.0']) {
      expect(isTeachingScore(_item(license)), isTrue);
    }
    for (final license in [
      '',
      'unknown',
      'CC BY-SA 4.0',
      'CC BY-NC',
      'CC BY-ND',
      'GPL',
    ]) {
      expect(isTeachingScore(_item(license)), isFalse);
    }
    expect(isTeachingScore(_item('CC0', format: 'pdf')), isFalse);
    expect(isTeachingScore(_item('CC0', kind: 'module')), isFalse);
    expect(isTeachingScore(_item('CC BY 4.0', creator: ' ')), isFalse);
  });

  test('catalog selection adds its credit and checks embedded sources', () {
    final item = _item('CC BY 4.0');
    final work = LicensedWork.fromLibraryItem(item);
    final credits = catalogScoreCredits(item, _credits, 2, teachingOnly: true);
    expect(credits.forPart(0, 2), [work, _upper]);
    expect(credits.forPart(1, 2), [work, _lower]);
    final blocked = ScoreCredits.shared(const [
      LicensedWork(title: 'Other work', license: 'CC BY-NC'),
    ]);
    expect(
      () => catalogScoreCredits(item, blocked, 1, teachingOnly: true),
      throwsFormatException,
    );
  });
}
