import 'dart:convert';

import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/loop_track_length.dart';
import 'package:comet_beat/core/audio/synth.dart'
    show Drum, Instrument, kSampleRate;
import 'package:comet_beat/features/games/composition/groove_notation.dart';
import 'package:comet_beat/features/games/drums/drum_grid.dart';
import 'package:crisp_notation/crisp_notation.dart' show multiPartToMusicXml;
import 'package:flutter_test/flutter_test.dart';

String _token(Map<String, dynamic> data) =>
    'KU2.${base64UrlEncode(utf8.encode(jsonEncode(data)))}';

void main() {
  test('KU1 stays byte compatible and KU2 requires a matching signature', () {
    const legacy = GrooveSpec();
    expect(encodeGrooveToken(legacy), 'KU1.eyJlIjpbXSwidCI6MTAwfQ==');
    for (final m in [null, '4/4', '7/8', 68]) {
      expect(decodeGrooveToken(_token({'meter': m})), isNull);
    }
    expect(decodeGrooveToken(_token({})), isNull);
    final token = _token({'meter': '6/8'});
    expect(decodeGrooveToken(token.replaceFirst('KU2.', 'KU1.')), isNull);
  });

  test('KU2 rejects incompatible presets, lengths, cells, rows and dynamics',
      () {
    for (final bad in <Map<String, dynamic>>[
      {'st': 'default4'},
      {'rc': 'unknown'},
      {'rc': 'waltz'},
      {'rc': 'waltz', 'rs': -1},
      {
        'rc': 'waltz',
        'rs': 2,
        'rp': {'drums': 'pop:2'},
      },
      {
        'rc': 'waltz',
        'rs': 2,
        'rp': {'drums': 'unknown:2'},
      },
      {
        'rp': {'bass': 'unknown:0'},
      },
      {
        'ts': {'bass': 16},
      },
      {
        'ts': {'bass': 3.5},
      },
      {
        'u': {
          'c': [
            [null, 16],
          ],
        },
      },
      {
        'o': {
          'bass': [
            [null, 12],
          ],
          'melody': [
            [null, 16],
          ],
        },
      },
      {
        'b': {'kick': 'x...............'},
      },
      {
        'b': {'kick': 'x...........'},
        'bv': {
          'kick': [0.4],
        },
      },
      {
        'dr': {
          'drums': {'kick': 'x...'},
        },
      },
      {
        'dr': {
          'drums': {'hat': 'x...........'},
        },
        'drv': {
          'drums': {
            'hat': [0.3],
          },
        },
      },
      {
        'au': {
          'bass': {'level': List.filled(25, 1)},
        },
      },
    ]) {
      expect(
        decodeGrooveToken(_token({'meter': '3/4', ...bad})),
        isNull,
        reason: '$bad',
      );
    }
  });

  test(
      'meter changes restore the original band and invalidate equal-width renders',
      () {
    final engine = LoopEngine()..enabled.add('drums');
    final original = engine.snapshot();
    final wav = engine.renderLoop();
    String? identity;
    for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
      final rows = {Drum.kick: stepRow('x..........x')};
      final dynamics = {Drum.kick: List<double>.filled(12, 1)..[11] = 0.4};
      final spec = GrooveSpec(
        meter: meter,
        tempoBpm: 120,
        enabled: const {'drums', 'bass', 'beat', 'voice'},
        userCells: const [
          PatternCell(steps: 5),
          PatternCell(midis: [60], steps: 7),
        ],
        userInstrument: 'flute',
        trackOverrides: const {
          'bass': [
            PatternCell(midis: [48], steps: 12),
          ],
        },
        beatRows: rows,
        beatVels: dynamics,
        drumOverrides: {'drums': rows},
        drumOverrideVels: {'drums': dynamics},
      );
      final token = encodeGrooveToken(spec);
      expect(token, startsWith('KU2.'));
      engine.applySpec(decodeGrooveToken(token)!);
      expect(encodeGrooveToken(engine.spec), token);
      expect(engine.renderIdentity, isNot(identity));
      identity = engine.renderIdentity;
      expect(engine.timing.totalMs, 3000);
      expect(engine.renderLoop().length, 44 + 2 * 3 * kSampleRate);
      expect(engine.renderVariedLoop(1, fill: true), engine.renderLoop());
      expect(engine.setTrackSteps('bass', 16), isFalse);
      expect(engine.setTrackSteps('bass', 8), isTrue);
      expect(engine.timing.totalSteps, 24);
      expect(engine.renderLoop().length, 44 + 2 * 6 * kSampleRate);
      engine.progression = kProgressions.first;
      expect(engine.renderLoop().length, 44 + 2 * engine.timing.totalSamples);
    }
    engine.restoreSnapshot(original);
    expect(engine.meter, LoopMeter.fourFour);
    expect(engine.renderLoop(), wav);
  });

  test('default clock and two-bar KU1 patterns stay in 4/4', () {
    const clock = LoopTiming(tempoBpm: 120);
    final staff = grooveScore(const [PatternCell(steps: kPatternSteps)]);
    expect(staff.timeSignature, isNull);
    expect(staff.measures, hasLength(2));
    expect(clock.meter, LoopMeter.fourFour);
    expect(clock.totalSteps, kPatternSteps);
    expect(clock.totalMs, 4000);
    expect(clock.pulseDuration.inMilliseconds, 500);
    expect(clock.totalSamples, 4 * kSampleRate);
    expect(clock.meter.pulsesPerBar, 4);
    expect(clock.stepAtMs(3999), 15);
    expect(clock.stepAtMs(4000), 0);
  });

  test('Drum Kit infers the smallest grid and resizes independent copies', () {
    for (final bars in [2, 4, 8]) {
      final last = bars * 8 - 1;
      final pattern = DrumRowsPattern(
        {Drum.kick: List.filled(last + 1, false)..[last] = true},
        velocities: {
          Drum.kick: List<double>.filled(last + 1, 1)..[last] = 0.4,
        },
      );
      final grid = drumGridForEditing(pattern);
      expect(grid.rows.length, Drum.values.length);
      expect(grid.rows[Drum.snare], hasLength(last + 1));
      expect(grid.rows[Drum.kick]!.last, isTrue);
      expect(grid.velocities![Drum.kick]!.last, 0.4);
      final resized = drumGridForEditing(grid, bars: 2);
      expect(resized.velocities![Drum.kick], hasLength(16));
      resized.rows[Drum.kick]![0] = true;
      expect(grid.rows[Drum.kick]!.first, isFalse);
      expect(grid.rows[Drum.kick]!.last, isTrue);
    }
  });

  test('highlight changes on the swung onset and wraps with the audio', () {
    const clock = LoopTiming(tempoBpm: 100, swing: 0.5);
    expect(clock.stepAtMs(449), 0);
    expect(clock.stepAtMs(450), 1);
    expect(clock.stepAtMs(clock.totalMs + 450), 1);
  });

  test('3/4 and 6/8 have equal lengths and different pulses', () {
    const triple = LoopTiming(
      tempoBpm: 100,
      meter: LoopMeter.threeFour,
      swing: 0.5,
    );
    const compound = LoopTiming(
      tempoBpm: 100,
      meter: LoopMeter.sixEight,
      swing: 0.5,
    );
    expect(triple.totalMs, 3600);
    expect(compound.totalMs, triple.totalMs);
    expect(triple.pulseDuration.inMilliseconds, 600);
    expect(compound.pulseDuration.inMilliseconds, 900);
    expect(triple.meter.pulsesPerBar, 3);
    expect(compound.meter.pulsesPerBar, 2);
    expect(triple.boundaryMs(3), 1050);
    expect(compound.boundaryMs(3), 900);
  });

  for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
    group(meter.signature, () {
      test('step boundaries tile exactly over every supported tempo', () {
        for (var bpm = kMinTempoBpm; bpm <= kMaxTempoBpm; bpm++) {
          final t = LoopTiming(tempoBpm: bpm, meter: meter, swing: 0.6);
          expect(t.totalSteps, 12);
          expect(t.boundaryMs(t.totalSteps), t.totalMs);
          expect(t.stepAtMs(t.totalMs), 0);
          for (var step = 0; step < t.totalSteps; step++) {
            final start = t.boundaryMs(step);
            final end = t.boundaryMs(step + 1);
            expect(start * kSampleRate % 1000, 0);
            expect(t.stepAtMs(start), step);
            expect(t.stepAtMs(end - 1), step);
            expect(t.boundaryMs(step + 6) - start, t.barMs);
          }
        }
      });

      test('pitched and drum stems end on the same sample', () {
        final t = LoopTiming(tempoBpm: 137, meter: meter, swing: 0.3);
        final tune = MelodicPattern(
          Instrument.flute,
          [
            for (var i = 0; i < meter.patternSteps; i++)
              const PatternCell(steps: 1),
          ],
        );
        final drums = DrumRowsPattern({Drum.kick: stepRow('...........x')});
        expect(tune.render(t).length, t.totalSamples);
        final audio = drums.render(t);
        expect(audio.length, t.totalSamples);
        final onset = t.boundaryMs(11) * kSampleRate ~/ 1000;
        expect(audio.take(onset).any((s) => s != 0), isFalse);
        expect(audio.skip(onset).any((s) => s != 0), isTrue);
        expect(loopRenderSteps(meter.patternSteps, [8, 3]), 24);
      });

      test('notation and highlight agree on the second bar', () {
        final score = grooveScore(
          const [
            PatternCell(steps: 6),
            PatternCell(midis: [72], steps: 6),
          ],
          meter: meter,
        );
        expect(score.timeSignature?.beats, meter.numerator);
        expect(score.timeSignature?.beatUnit, meter.denominator);
        expect(score.measures, hasLength(2));
        expect(grooveNoteIdAtStep(score, 5), isNull);
        expect(grooveNoteIdAtStep(score, 6), isNotNull);
        final drums = DrumRowsPattern({Drum.kick: stepRow('......x.....')});
        final staff = drumGrooveScore(drums, meter: meter);
        expect(staff.timeSignature, score.timeSignature);
        expect(grooveNoteIdAtStep(staff, 6), isNotNull);
        final grid = drumGridForEditing(drums, meter: meter, bars: 4);
        expect(grid.rows[Drum.kick], hasLength(24));
        final parts = drumParts(grid, meter: meter, nameOf: (d) => d.name)!;
        expect(parts.score.parts.single.timeSignature, score.timeSignature);
        expect(parts.score.parts.single.measures, hasLength(4));
        final xml =
            multiPartToMusicXml(parts.score, partNames: parts.partNames);
        expect(xml, contains('<beats>${meter.numerator}</beats>'));
        expect(xml, contains('<beat-type>${meter.denominator}</beat-type>'));
      });
    });
  }
}
