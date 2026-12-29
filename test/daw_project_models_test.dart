// C1 — a saved project keeps its clips EDITABLE, not just audible.
//
// Before this, `projectToJson` baked every clip to PCM, so the "vector, not
// bitmap" timeline survived only until the user pressed Save: reopening turned a
// tracker song into a waveform and closed every editor door behind it. These
// tests pin the round trip per source type, the fallbacks that keep a project
// openable when a model cannot be read, and the v1 compatibility that must not
// regress.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_clip_source_codec.dart';
import 'package:comet_beat/core/audio/daw_project.dart';
import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/score_fx.dart';
import 'package:comet_beat/core/audio/synth.dart' show Drum;
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show PulseInstrument, TrackerCell, TrackerTiming;
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

DawTimeline _timelineWith(ClipSource source) => DawTimeline(
      tracks: [
        DawTrack(name: 'A', clips: [Clip(source: source)]),
      ],
    );

ClipSource _roundTrip(ClipSource source) {
  final json = projectToJson(_timelineWith(source));
  return projectFromJson(json).tracks.single.clips.single.source;
}

DrumRowsPattern _beat() => DrumRowsPattern(
      {
        Drum.kick: [
          for (var i = 0; i < kPatternSteps; i++) i % 4 == 0,
        ],
        Drum.snare: [
          for (var i = 0; i < kPatternSteps; i++) i % 8 == 4,
        ],
      },
      velocities: {
        Drum.kick: [for (var i = 0; i < kPatternSteps; i++) i == 0 ? 1.0 : 0.6],
      },
    );

const _quarter = NoteDuration.quarter;

MultiPartScore _score() => MultiPartScore([
      Score(
        clef: Clef.treble,
        measures: [
          Measure([
            NoteElement.note(const Pitch(Step.c), _quarter),
            NoteElement.note(const Pitch(Step.e), _quarter),
            const RestElement(_quarter),
          ]),
        ],
      ),
    ]);

void main() {
  group('effects on editable clips', () {
    final gain = parseFxChain('gain gainDb=-6').chain;
    final scale = math.pow(10, -6 / 20).toDouble();

    double peak(Float64List pcm) =>
        pcm.fold<double>(0, (v, s) => math.max(v, s.abs()));

    test('a score insert is applied once per part, with either voice', () {
      final part = _score().parts.single;
      final wet = part.copyWith(
        metadata: withScoreFxChain(part.metadata, gain),
      );
      for (final voice in [null, const PulseInstrument('square')]) {
        final dry = ScoreSource.single(part, instrument: voice);
        final both = ScoreSource(
          MultiPartScore([part, wet]),
          instrument: voice,
        );
        final reversed = ScoreSource(
          MultiPartScore([wet, part]),
          instrument: voice,
        );
        expect(both.cacheKey, isNot(reversed.cacheKey));
        final reference = peak(dry.render(kDawSampleRate));
        expect(reference, greaterThan(0));
        expect(
          peak(both.render(kDawSampleRate)),
          closeTo(reference * (1 + scale), 1e-8),
        );
      }
    });

    test('editing only a Tracker rack invalidates previously rendered audio',
        () {
      final song = TrackerSong();
      song.engine.setCell(0, 0, const TrackerCell(midi: 60));
      final source = TrackerSource(song);
      final cache = <Object, Float64List>{};
      final timeline = _timelineWith(source);
      final before = peak(renderTimeline(timeline, cache: cache, limit: false));
      expect(before, greaterThan(0));
      song.engine.setChannelFxChain(0, gain);
      final after = peak(renderTimeline(timeline, cache: cache, limit: false));
      expect(after, lessThan(before));
      expect(cache, hasLength(2));
    });

    test('one lane send reaches every editable clip after a reload', () {
      final tracker = TrackerSong(timing: const TrackerTiming(rows: 8));
      tracker.engine.setCell(0, 0, const TrackerCell(midi: 60));
      final loop = GrooveSpec(
        enabled: const {'drums'},
        drumOverrides: {
          'drums': {Drum.kick: stepRow('x...............')},
        },
      );
      // Tab hands its band to the Audio Editor as a multi-part score.
      final timeline = DawTimeline(
        buses: [DawBus(name: 'Return')],
        tracks: [
          DawTrack(
            busSends: {0: 0.25},
            clips: [
              Clip(source: TrackerSource(tracker)),
              Clip(source: GrooveSource(loop), startMs: 3000),
              Clip(source: ScoreSource(_score()), startMs: 6000),
            ],
          ),
        ],
      );
      final restored = projectFromJson(projectToJson(timeline));
      final lane = restored.tracks.single;
      expect(lane.clips[0].source, isA<TrackerSource>());
      expect(lane.clips[1].source, isA<GrooveSource>());
      expect(lane.clips[2].source, isA<ScoreSource>());
      final wet = renderTimeline(restored, limit: false);
      lane.busSends.clear();
      final dry = renderTimeline(restored, limit: false);
      for (final clip in lane.clips) {
        final start = (clip.startMs * kDawSampleRate / 1000).round();
        final end = start + kDawSampleRate ~/ 2;
        final level = peak(Float64List.sublistView(dry, start, end));
        expect(level, greaterThan(0));
        expect(
          peak(Float64List.sublistView(wet, start, end)),
          closeTo(level * 1.25, 1e-8),
          reason: clip.source.runtimeType.toString(),
        );
      }
    });

    test('part and lane inserts and a parallel send survive project reload',
        () {
      final part = _score().parts.single;
      final wet =
          part.copyWith(metadata: withScoreFxChain(part.metadata, gain));
      final dry = ScoreSource.single(part);
      final timeline = DawTimeline(
        buses: [DawBus(name: 'Return', effects: gain)],
        tracks: [
          DawTrack(
            effects: gain,
            busSends: {0: 0.5},
            clips: [Clip(source: ScoreSource.single(wet))],
          ),
        ],
      );
      final restored = projectFromJson(projectToJson(timeline));
      final source = restored.tracks.single.clips.single.source as ScoreSource;
      expect(source.cacheKey, isNot(dry.cacheKey));
      final reference = peak(renderTimeline(_timelineWith(dry), limit: false));
      expect(reference, greaterThan(0));
      for (final mix in [timeline, restored]) {
        expect(
          peak(renderTimeline(mix, limit: false)),
          closeTo(reference * scale * scale * (1 + 0.5 * scale), 1e-8),
        );
      }
    });
  });

  group('a clip comes back as its model', () {
    test('a tracker song', () {
      final song = TrackerSong(
        timing: const TrackerTiming(tempoBpm: 132, rows: 32),
      );
      final back = _roundTrip(TrackerSource(song));
      expect(back, isA<TrackerSource>());
      expect((back as TrackerSource).song.timing.tempoBpm, 132);
      expect(back.song.timing.rows, 32);
    });

    test('metered tracker clips retain their clock and reject a 4/4 envelope',
        () {
      for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
        final song = TrackerSong(
          timing: TrackerTiming(
            rows: 12,
            stepsPerBeat: 2,
            tempoBpm: 137,
            meter: meter,
          ),
        );
        final source = TrackerSource(song);
        final encoded = clipSourceToJson(source)!;
        expect(encoded['kind'], ClipSourceKind.meteredTracker);
        expect(
          clipSourceFromJson({...encoded, 'kind': ClipSourceKind.tracker}),
          isNull,
        );
        final back = _roundTrip(source) as TrackerSource;
        expect(back.song.timing.meter, meter);
        expect(back.song.timing.totalSamples, song.timing.totalSamples);
      }
    });

    test('metered grooves use a distinct clip kind and preserve the last hit',
        () {
      for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
        final spec = GrooveSpec(
          meter: meter,
          enabled: const {'drums'},
          drumOverrides: {
            'drums': {Drum.kick: stepRow('...........x')},
          },
          drumOverrideVels: {
            'drums': {Drum.kick: List<double>.filled(12, 1)..[11] = 0.4},
          },
        );
        final source = GrooveSource(spec);
        final encoded = clipSourceToJson(source)!;
        expect(encoded['kind'], ClipSourceKind.meteredGroove);
        expect(
          clipSourceFromJson({...encoded, 'kind': ClipSourceKind.groove}),
          isNull,
        );
        expect(
          clipSourceFromJson(
            {...encoded, 'data': const GrooveSpec().toJson()},
          ),
          isNull,
        );
        final back = _roundTrip(source) as GrooveSource;
        expect(back.spec.cacheKey, spec.cacheKey);
        expect(back.render(44100).any((sample) => sample != 0), isTrue);
      }
    });

    test('a groove spec', () {
      const spec = GrooveSpec(swing: 0.15, key: 3);
      final back = _roundTrip(GrooveSource(spec));
      expect(back, isA<GrooveSource>());
      // The spec's own cache key is its canonical JSON, so equal keys mean the
      // groove came back byte-for-byte.
      expect((back as GrooveSource).spec.cacheKey, spec.cacheKey);
      expect(back.spec.swing, closeTo(0.15, 1e-9));
      expect(back.spec.key, 3);
    });

    test('a loop master rack survives saving, including bypass and meter', () {
      for (final meter in LoopMeter.values) {
        // Non-4/4 grids start blank. Give every meter the same test impulse.
        final spec = GrooveSpec(
          enabled: const {'drums'},
          meter: meter,
          drumOverrides: {
            'drums': {
              Drum.kick: List.generate(meter.patternSteps, (i) => i == 0),
            },
          },
        );
        final fx = parseFxChain('gain gainDb=-6 | !reverb mix=20%').chain;
        final source = GrooveSource(spec, masterFxChain: fx);
        final restored = _roundTrip(source) as GrooveSource;
        expect(restored.spec.meter, meter);
        expect(restored.cacheKey, source.cacheKey);
        expect(restored.masterFxChain.last.enabled, isFalse);
        final wet = restored.render(kDawSampleRate);
        expect(wet, source.render(kDawSampleRate));
        final dry = GrooveSource(spec).render(kDawSampleRate);
        final peak = dry.reduce(math.max);
        expect(peak, greaterThan(0), reason: meter.signature);
        expect(
          wet.reduce(math.max),
          closeTo(peak * math.pow(10, -6 / 20), 1 / 32768),
          reason: meter.signature,
        );
        final encoded = clipSourceToJson(source)!;
        final metered = meter != LoopMeter.fourFour;
        expect(
          encoded['kind'],
          metered
              ? ClipSourceKind.meteredGrooveWithFx
              : ClipSourceKind.grooveWithFx,
        );
        expect(
          clipSourceFromJson({
            ...encoded,
            'kind': metered
                ? ClipSourceKind.grooveWithFx
                : ClipSourceKind.meteredGrooveWithFx,
          }),
          isNull,
        );
        expect(
          clipSourceFromJson({
            ...encoded,
            'masterFx': [
              fx.first.toJson(),
              {'type': 'unknown'},
            ],
          }),
          isNull,
          reason: 'use the baked audio instead of a partial rack',
        );
      }
    });

    test('a drum beat, with its grid, its ghost notes and its timing', () {
      const timing = LoopTiming(tempoBpm: 120, swing: 0.2);
      final back = _roundTrip(DrumSource(_beat(), timing));
      expect(back, isA<DrumSource>());
      final drum = back as DrumSource;
      expect(drum.timing.tempoBpm, 120);
      expect(drum.timing.swing, closeTo(0.2, 1e-9));
      expect(drum.timing.bars, 2);
      expect(drum.pattern.rows[Drum.kick]!.take(8), [
        true, false, false, false, true, false, false, false, //
      ]);
      expect(drum.pattern.rows[Drum.snare]![4], isTrue);
      // The ghost-note dynamics are half the reason a beat sounds like itself.
      expect(drum.pattern.velocities?[Drum.kick]?[0], closeTo(1, 1e-9));
      expect(drum.pattern.velocities?[Drum.kick]?[1], closeTo(0.6, 1e-9));
    });

    test('long drum clips keep the final hit and its velocity on reload', () {
      for (final meter in LoopMeter.values) {
        for (final bars in [2, 4, 8]) {
          final timing = LoopTiming(tempoBpm: 120, meter: meter, bars: bars);
          final last = timing.totalSteps - 1;
          final pattern = DrumRowsPattern(
            {Drum.kick: List.filled(last + 1, false)..[last] = true},
            velocities: {
              Drum.kick: List<double>.filled(last + 1, 1)..[last] = 0.45,
            },
          );
          final source = DrumSource(pattern, timing);
          final loaded = _roundTrip(source) as DrumSource;
          expect(loaded.timing.meter, meter);
          expect(loaded.timing.bars, bars);
          expect(loaded.pattern.rows[Drum.kick], pattern.rows[Drum.kick]);
          expect(loaded.pattern.velocities?[Drum.kick]?[last], 0.45);
          expect(loaded.cacheKey, source.cacheKey);
        }
      }
    });

    test('bad drum dimensions or unknown meter fall back to baked audio', () {
      for (final timing in [
        {'bars': 1000000000},
        {'bars': 0},
        {'tempoBpm': 0},
        {'meter': '7/8'},
      ]) {
        expect(
          clipSourceFromJson({
            'kind': 'drum',
            'data': {
              'rows': {
                'kick': [1],
              },
              'timing': timing,
            },
          }),
          isNull,
        );
      }
    });

    test('engraved music, note for note', () {
      final back = _roundTrip(ScoreSource(_score(), quarterMs: 400));
      expect(back, isA<ScoreSource>());
      final score = back as ScoreSource;
      expect(score.quarterMs, 400);
      final measure = score.score.parts.single.measures.single;
      final notes = measure.elements.whereType<NoteElement>().toList();
      expect(notes, hasLength(2));
      const c = Pitch(Step.c);
      const e = Pitch(Step.e);
      expect(notes[0].pitches.single.midiNumber, c.midiNumber);
      expect(notes[1].pitches.single.midiNumber, e.midiNumber);
      expect(measure.elements.whereType<RestElement>(), hasLength(1));
    });

    test('the whole arrangement survives together', () {
      final timeline = DawTimeline(
        tracks: [
          DawTrack(
            name: 'A',
            clips: [
              Clip(
                source: DrumSource(_beat(), const LoopTiming(tempoBpm: 100)),
              ),
              Clip(source: ScoreSource(_score()), startMs: 2000),
            ],
          ),
          DawTrack(
            name: 'B',
            clips: [Clip(source: TrackerSource(TrackerSong()))],
          ),
        ],
      );
      final back = projectFromJson(projectToJson(timeline));
      expect(
        back.tracks.first.clips.map((c) => c.source.runtimeType).toList(),
        [DrumSource, ScoreSource],
      );
      expect(back.tracks.last.clips.single.source, isA<TrackerSource>());
    });
  });

  group('placement still survives, exactly as before', () {
    test('a restored model keeps its clip settings', () {
      final timeline = DawTimeline(
        tracks: [
          DawTrack(
            clips: [
              Clip(
                source: DrumSource(_beat(), const LoopTiming(tempoBpm: 100)),
                startMs: 1500,
                gain: 0.5,
                pan: -0.25,
                fadeInMs: 20,
                fadeOutMs: 30,
                trimStartMs: 10,
                trimEndMs: 900,
                effects: [defaultDawClipEffect(DawClipEffectType.reverb)],
              ),
            ],
          ),
        ],
      );
      final clip =
          projectFromJson(projectToJson(timeline)).tracks.single.clips.single;
      expect(clip.source, isA<DrumSource>());
      expect(clip.startMs, 1500);
      expect(clip.gain, 0.5);
      expect(clip.pan, -0.25);
      expect(clip.fadeInMs, 20);
      expect(clip.fadeOutMs, 30);
      expect(clip.trimStartMs, 10);
      expect(clip.trimEndMs, 900);
      expect(clip.effects.single.type, DawClipEffectType.reverb);
    });

    test('a licence obligation still rides along with the model', () {
      // Provenance travelling with the clip is what lets an export know what it
      // owes; a model that arrived licensed must not come back unencumbered.
      final timeline = DawTimeline(
        tracks: [
          DawTrack(
            clips: [
              Clip(
                source: DrumSource(_beat(), const LoopTiming(tempoBpm: 100)),
                provenance: const LicensedWork(
                  title: 'Borrowed beat',
                  license: 'CC-BY-4.0',
                  creator: 'Someone',
                ),
              ),
            ],
          ),
        ],
      );
      final clip =
          projectFromJson(projectToJson(timeline)).tracks.single.clips.single;
      expect(clip.source, isA<DrumSource>());
      expect(clip.provenance?.license, 'CC-BY-4.0');
      expect(clip.provenance?.creator, 'Someone');
    });
  });

  group('audio still works where there is no model', () {
    test('a recorded sample round-trips as audio', () {
      final pcm = Float64List.fromList([0.0, 0.5, -0.5, 0.25]);
      final back = _roundTrip(SampleSource(pcm));
      expect(back, isA<SampleSource>());
      expect((back as SampleSource).pcm.length, 4);
      expect(back.pcm[1], closeTo(0.5, 1e-4));
    });

    test('a stereo sample keeps both sides', () {
      final left = Float64List.fromList([0.5, 0.5]);
      final right = Float64List.fromList([-0.5, -0.5]);
      final back = _roundTrip(StereoSampleSource(left, right));
      expect(back, isA<StereoSampleSource>());
      expect((back as StereoSampleSource).right[0], closeTo(-0.5, 1e-4));
    });

    test('a source with no codec saves and loads as audio, not as an error',
        () {
      // The degradation path for a source type added later: no model entry, and
      // the bake carries it exactly as it always did.
      expect(clipSourceToJson(SampleSource(Float64List(4))), isNull);
    });
  });

  group('robustness — a bad model costs editability, never the project', () {
    test('an unreadable model falls back to the baked audio', () {
      final json = jsonDecode(
        projectToJson(
          _timelineWith(DrumSource(_beat(), const LoopTiming(tempoBpm: 100))),
        ),
      ) as Map<String, dynamic>;
      // Corrupt the model but leave the PCM intact.
      (json['tracks'][0]['clips'][0] as Map)['source'] = {
        'kind': 'drum',
        'data': {'rows': 'not a map'},
      };
      final clip = projectFromJson(jsonEncode(json)).tracks.single.clips.single;
      expect(clip.source, isA<SampleSource>());
      expect((clip.source as SampleSource).pcm, isNotEmpty);
    });

    test('an unknown source kind falls back too', () {
      expect(clipSourceFromJson({'kind': 'holographic', 'data': 42}), isNull);
    });

    test('malformed entries never throw', () {
      for (final raw in [
        null,
        42,
        'nope',
        <String, dynamic>{},
        {'kind': 'tracker'},
        {'kind': 'tracker', 'data': 'not a map'},
        {'kind': 'groove', 'data': <String, dynamic>{}},
        {'kind': 'score', 'data': '<not really xml'},
        {'kind': 'drum', 'data': <String, dynamic>{}},
      ]) {
        expect(() => clipSourceFromJson(raw), returnsNormally, reason: '$raw');
      }
    });
  });

  group('file format', () {
    test('a v1 project still opens, as audio', () {
      // Written by the pre-C1 build: version 1, one clip, PCM only.
      final v1 = jsonEncode({
        'v': 1,
        'sampleRate': kDawSampleRate,
        'tracks': [
          {
            'name': 'A',
            'gain': 1.0,
            'muted': false,
            'soloed': false,
            'effect': 'none',
            'clips': [
              {
                'startMs': 500.0,
                'gain': 0.8,
                'muted': false,
                'fadeInMs': 0.0,
                'fadeOutMs': 0.0,
                'fadeInCurve': 'linear',
                'fadeOutCurve': 'linear',
                'trimStartMs': 0.0,
                'trimEndMs': 0.0,
                'pcm': base64Encode(Uint8List.fromList([0, 0, 0, 64])),
              },
            ],
          },
        ],
      });
      final clip = projectFromJson(v1).tracks.single.clips.single;
      expect(clip.source, isA<SampleSource>());
      expect(clip.startMs, 500);
      expect(clip.gain, 0.8);
    });

    test('an unrecognised version is still rejected', () {
      expect(
        () => projectFromJson(jsonEncode({'v': 99, 'tracks': []})),
        throwsFormatException,
      );
      expect(() => projectFromJson('{'), throwsFormatException);
    });

    test('the source kinds are the on-disk names and must not drift', () {
      // Renaming one silently strands every project saved before the rename.
      expect(ClipSourceKind.tracker, 'tracker');
      expect(ClipSourceKind.groove, 'groove');
      expect(ClipSourceKind.drum, 'drum');
      expect(ClipSourceKind.score, 'score');
    });
  });

  test('the baked audio primes the render cache under the restored key', () {
    // Without this a reopened arrangement re-renders every tracker song and
    // groove before the first sample plays.
    final source = DrumSource(_beat(), const LoopTiming(tempoBpm: 100));
    final json = projectToJson(_timelineWith(source));
    final warm = <Object, Float64List>{};
    final timeline = projectFromJson(json, warmCache: warm);
    final restored = timeline.tracks.single.clips.single.source;
    expect(warm.keys, contains(restored.cacheKey));
    expect(warm[restored.cacheKey], isNotEmpty);
  });
}
