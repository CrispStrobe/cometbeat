import 'dart:convert';
import 'dart:io';

import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:comet_beat/features/workshop/workshop_playhead.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bin/schedule.dart' show playbackReport, scheduleReport;

NoteElement _note(String? id, {bool tie = false}) => NoteElement(
      id: id,
      pitches: [Pitch.fromMidi(60)],
      duration: NoteDuration.quarter,
      tieToNext: tie,
    );

Score _score(List<Measure> measures) => Score(
      clef: Clef.treble,
      measures: measures,
      tempo: const Tempo(120),
    );

void main() {
  test('the CLI pads a short leader without touching source bars or note IDs',
      () {
    const rest = Measure([RestElement(NoteDuration.whole)]);
    final lead =
        _score([rest]).copyWith(timeSignature: const TimeSignature(3, 4));
    final other = _score([
      rest,
      Measure([_note('late')]),
    ]);
    final report = playbackReport([lead, other]);
    expect(report['musicSeconds'], 3);
    expect(report['cursor'], [
      {'note': '2:2:1:1', 'startSeconds': 1.5, 'endSeconds': 2.0},
    ]);
    expect(lead.measures, hasLength(1));
    expect(other.measures.last.elements.single.id, 'late');
    final loop = playbackReport([lead, other], loopIds: {'2:2:1:1'});
    expect(loop['musicSeconds'], 0.5);
  });

  test('the CLI and Workshop agree across repeats and tempo changes', () {
    final score = _score([
      Measure([_note('a')], startRepeat: true),
      Measure([_note('b')], tempoChange: const Tempo(60), endRepeat: true),
    ]);
    final expected = workshopPlayback([score], speed: 0.75);
    final report = playbackReport([score], speed: 0.75);
    expect(report['musicSeconds'], expected.endSeconds);
    expect(report['looping'], isFalse);
    expect(report['countInSeconds'], 0);
    expect(report['cursor'], [
      for (final event in expected.schedule)
        {
          'note': event.id == 'a' ? '1:1:1:1' : '1:2:1:1',
          'startSeconds': event.start,
          'endSeconds': event.end,
        },
    ]);
    expect(expected.schedule, hasLength(4));
    final loop = playbackReport([score], loopIds: {'1:2:1:1'});
    expect(loop['musicSeconds'], 1);
    expect(loop['cursor'], hasLength(1));
  });

  test('muted selection clips a tie without losing its earlier attack', () {
    final lead = _score([
      Measure([_note('a')]),
      Measure(
        [_note('selected')],
        timeChange: const TimeSignature(6, 8),
        tempoChange: const Tempo(90),
      ),
      Measure([_note('last')]),
    ]);
    final held = _score([
      Measure([_note('selected', tie: true)]),
      Measure([_note('b', tie: true)]),
      Measure([_note('c')]),
    ]);
    final report = playbackReport(
      [lead, held],
      speed: 0.5,
      countIn: true,
      mutedParts: {0},
      loopIds: {'1:2:1:1'},
    );
    expect(report['looping'], isTrue);
    expect(report['initialMeter'], '6/8');
    expect(report['initialQuarterBpm'], 45);
    expect(
      report['countInSeconds'],
      WorkshopPlayhead.countInLength(
        quarterBpm: 90,
        beats: 6,
        beatUnit: 8,
        speed: 0.5,
      ),
    );
    expect(report['musicSeconds'], closeTo(4 / 3, 1e-8));
    expect(report['firstPassSeconds'], closeTo(4 + 4 / 3, 1e-8));
    final parts = report['parts']! as List<Map<String, Object?>>;
    expect(parts.first['muted'], isTrue);
    expect(parts.first['stems'], isEmpty);
    final stems = parts.last['stems']! as List<List<Map<String, Object>>>;
    final hit = stems.single.single;
    expect(hit['startMs'], 0);
    expect(hit['durationMs'], 1333);
    expect(hit['skipMs'], 1000);
    expect(hit['trimMs'], 1334);
    final cursor = report['cursor']! as List<Map<String, Object>>;
    expect(cursor.single['note'], '2:2:1:1');
  });

  test('anonymous notes, rests and simultaneous voices have stable addresses',
      () {
    final part = _score([
      Measure(
        [_note(null), const RestElement(NoteDuration.quarter), _note(null)],
        voice2: [_note(null)],
      ),
    ]);
    final report = playbackReport([part, part]);
    final cursor = report['cursor']! as List<Map<String, Object>>;
    expect(cursor.map((e) => e['note']), [
      '1:1:1:1',
      '1:1:2:1',
      '2:1:1:1',
      '2:1:2:1',
      '1:1:1:2',
      '2:1:1:2',
    ]);
    expect(cursor.last['startSeconds'], 1);
    expect(part.measures.single.elements.first.id, isNull);
    final loop = playbackReport(
      [part, part],
      loopIds: {'2:1:2:1', '2:1:1:2'},
    );
    expect(loop['musicSeconds'], 1.5);
    expect(loop['cursor'], cursor);
  });

  test('invalid options and partly missing loops fail before printing', () {
    for (final args in [
      ['--speed', 'NaN'],
      ['--speed', '0'],
      ['--mute', '0'],
      ['--mute'],
      ['--loop', '1:0:1:1'],
      ['--loop', '1:1:1:1..'],
      ['--loop', '1:1:1:1', '--loop', '1:1:1:1'],
      ['--unknown'],
      ['a.xml', 'b.xml'],
    ]) {
      expect(() => scheduleReport(args), throwsArgumentError);
    }
    final part = _score([
      Measure([_note(null)]),
    ]);
    expect(
      () => playbackReport([part], loopIds: {'1:1:1:1', '1:2:1:1'}),
      throwsArgumentError,
    );
  });

  test(
    'the plain Dart dispatcher prints only JSON for a score',
    () async {
      final dir = await Directory.systemTemp.createTemp('schedule-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/test.musicxml');
      final score = MultiPartScore([
        _score([
          Measure([_note('a')]),
        ]),
        _score([
          Measure([_note('b')]),
        ]),
      ]);
      file.writeAsStringSync(multiPartToMusicXml(score));
      expect(
        () => scheduleReport([file.path, '--mute', '3']),
        throwsArgumentError,
      );
      final result = await Process.run('dart', [
        'bin/mus.dart',
        'schedule',
        file.path,
        '--mute',
        '1',
        '--loop',
        '1:1:1:1',
        '--speed',
        '0.5',
        '--count-in',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final json = jsonDecode(result.stdout as String) as Map<String, dynamic>;
      expect(json['looping'], isTrue);
      expect(json['cursor'], hasLength(1));
      expect(json['musicSeconds'], 1);
      expect(json['countInSeconds'], 4);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
