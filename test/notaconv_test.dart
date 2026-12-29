import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/shared/music_io/score_export.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bin/notaconv.dart' show convertNotation;

List<int> _notes(MultiPartScore score) => [
      for (final part in score.parts)
        for (final bar in part.measures)
          for (final e in bar.elements.whereType<NoteElement>())
            for (final pitch in e.pitches) pitch.midiNumber,
    ];

Uint8List _utf16(String text, Endian order) {
  final view = ByteData(2 * text.length + 3)..setUint16(1, 0xfeff, order);
  for (var i = 0; i < text.length; i++) {
    view.setUint16(3 + 2 * i, text.codeUnitAt(i), order);
  }
  return view.buffer.asUint8List(1);
}

void main() {
  final duet = MultiPartScore([
    Score.simple(notes: 'c4:w'),
    Score.simple(notes: 'g4:w'),
  ]);
  final xml = multiPartToMusicXml(duet);
  final input = utf8.encode(xml);
  const silent = Score(
    clef: Clef.treble,
    measures: [
      Measure([RestElement(NoteDuration.whole)]),
    ],
  );
  final withSilentPart = utf8.encode(
    multiPartToMusicXml(MultiPartScore([duet.parts.first, silent])),
  );
  test(
    'the notation dispatcher runs under plain Dart without Flutter',
    () async {
      final dir = await Directory.systemTemp.createTemp('notaconv-');
      addTearDown(() => dir.delete(recursive: true));
      final source = File('${dir.path}/duet.xml')..writeAsBytesSync(input);
      final output = File('${dir.path}/duet.mscz');
      final result = await Process.run('dart', [
        'bin/mus.dart',
        'notation',
        source.path,
        output.path,
        '--check-rhythm',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final opened = decodeMusicFile(output.path, output.readAsBytesSync());
      expect(_notes(opened), [60, 67]);

      source.writeAsBytesSync(withSilentPart);
      final existing = File('${dir.path}/duet.mid')..writeAsStringSync('keep');
      final failed = await Process.run('dart', [
        'bin/mus.dart',
        'notation',
        '--check-rhythm',
        source.path,
        existing.path,
      ]);
      expect(failed.exitCode, 1);
      expect(failed.stdout, isEmpty);
      expect(failed.stderr, contains('Part count changed'));
      expect(existing.readAsStringSync(), 'keep');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test('checked MSCZ keeps Unicode names and lyrics across Workshop and CLI',
      () async {
    const names = ['Flöte & Sopran', '低音'];
    const syllables = ['Ü', '声'];
    final source = MultiPartScore([
      for (var i = 0; i < names.length; i++)
        Score(
          clef: Clef.treble,
          timeSignature: TimeSignature.fourFour,
          measures: [
            Measure([
              NoteElement(
                pitches: const [Pitch(Step.c)],
                duration: NoteDuration.whole,
                id: 'n$i',
              ),
            ]),
          ],
          lyrics: [Lyric('n$i', syllables[i])],
        ),
    ]);
    final data = convertNotation(
      'duet.xml',
      utf8.encode(multiPartToMusicXml(source, partNames: names)),
      'duet.mscz',
      checkRhythm: true,
    );
    final opened = decodeMusicFile('duet.mscz', data);
    final editor = MultiPartDocument.fromMultiPartScore(opened);
    addTearDown(editor.dispose);
    expect(editor.names, names);
    final exported = await ExportFormat.mscz.bytes(
      ScoreExport(
        score: editor.activePart.buildScore(),
        ensemble: editor.buildMultiPart(),
        names: editor.names,
      ),
    );
    final back = convertNotation(
      'saved.mscz',
      exported,
      'saved.mxl',
      checkRhythm: true,
    );
    for (final score in [opened, decodeMusicFile('saved.mxl', back)]) {
      expect(score.parts.map((p) => p.metadata.instrument), names);
      expect(score.parts.map((p) => p.lyrics.single.text), syllables);
      for (final part in score.parts) {
        expect(
          part.lyrics.single.elementId,
          part.measures.first.elements.first.id,
        );
      }
    }
  });

  test('checked MIDI refuses to drop a silent staff', () {
    final data = withSilentPart;
    expect(
      () => convertNotation('in.xml', data, 'out.mid', checkRhythm: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('Part count changed'),
        ),
      ),
    );
    expect(convertNotation('in.xml', data, 'out.mid'), isNotEmpty);
    for (final ext in ['brf', 'mod']) {
      expect(
        () => convertNotation('in.xml', data, 'out.$ext', checkRhythm: true),
        throwsArgumentError,
      );
    }
  });

  test('checked MIDI reports the extra bar when a repeat unfolds', () {
    final bar = duet.parts.first.measures.single;
    final repeated = Score(
      clef: Clef.treble,
      timeSignature: TimeSignature.fourFour,
      measures: [bar.copyWith(startRepeat: true, endRepeat: true)],
    );
    final data = utf8.encode(scoreToMusicXml(repeated));
    expect(
      () => convertNotation('in.xml', data, 'out.mid', checkRhythm: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('part 1, bar 2'),
        ),
      ),
    );
  });
  for (final ext in [
    'mxl',
    'mscX',
    'mscz',
    'mei',
    'krn',
    'ly',
    'lily',
    'abc',
    'mid',
  ]) {
    test('CLI and picker keep both parts through .$ext', () {
      final name = 'duet.$ext';
      final output = convertNotation('duet.xml', input, name);
      final opened = decodeMusicFile(name, output);
      expect(opened.parts, hasLength(2));
      expect(_notes(opened), [60, 67]);
      final back = convertNotation(name, output, 'roundtrip.xml');
      expect(_notes(decodeMusicFile('roundtrip.xml', back)), [60, 67]);
    });
  }

  test('GPIF and zipped GP use all tracks', () {
    const names = ['Flöte', 'Cello & Bass'];
    final gpif = multiPartToGpif(duet, names: names);
    for (final (name, data) in [
      ('test.gpif', utf8.encode(gpif)),
      ('test.gp', writeGpFromGpif(gpif)),
    ]) {
      final output = convertNotation(name, data, 'duet.mxl');
      final restored = decodeMusicFile('duet.mxl', output);
      expect(_notes(restored), [60, 67]);
      expect(restored.parts.map((p) => p.metadata.instrument), names);
    }
  });

  test('Braille includes both parts', () {
    final output = convertNotation('in.xml', input, 'out.brf');
    final score = decodeMusicFile('in.xml', input);
    expect(utf8.decode(output), multiPartToBraille(score));
  });

  test('ABC keeps Unicode headers, key, meter and named voices', () {
    const source = 'X:1\nT:Übung 🎵\nM:3/4\nL:1/4\nK:G\nF3|';
    for (final bytes in [
      utf8.encode(source),
      _utf16(source, Endian.little),
      _utf16(source, Endian.big),
    ]) {
      final output = convertNotation('t.abc', bytes, 't.abc');
      final abc = utf8.decode(output);
      expect(abc, contains('T:Übung 🎵'));
      expect(abc, contains('M:3/4'));
      expect(abc, contains('K:G'));
      expect(_notes(decodeMusicFile('t.abc', output)), [66]);
    }
  });

  test('UTF-16 XML imports and malformed text fails cleanly', () {
    for (final endian in [Endian.little, Endian.big]) {
      final bytes = _utf16(xml, endian);
      expect(bytesToMusicXml('xml', bytes), xml);
      expect(_notes(decodeMusicFile('duet.xml', bytes)), [60, 67]);
      expect(
        () =>
            decodeMusicText(Uint8List.sublistView(bytes, 0, bytes.length - 1)),
        throwsFormatException,
      );
    }
  });

  test('unsupported destinations and invalid routing fail before writing', () {
    expect(
      () => convertNotation('in.xml', input, 'out.unknown'),
      throwsArgumentError,
    );
    expect(
      () => convertNotation('in.xml', input, 'out.mid', channel: 0),
      throwsArgumentError,
    );
  });
}
