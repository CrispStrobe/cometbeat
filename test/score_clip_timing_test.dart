import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_clip_source_codec.dart';
import 'package:comet_beat/core/audio/daw_project.dart';
import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/score_instrument_render.dart';
import 'package:comet_beat/core/audio/score_schedule.dart';
import 'package:comet_beat/core/audio/synth.dart' show Instrument;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _q = NoteDuration.quarter;
const _note = NoteElement(pitches: [Pitch(Step.c)], duration: _q);
const _rest = RestElement(_q);
const _cello = AdditiveInstrument('cello', Instrument.cello);

Score _score(List<Measure> bars) => Score(clef: Clef.treble, measures: bars);

// An instrument supplied by an external bank has no portable preset.
class _ExternalVoice implements TrackerInstrument {
  @override
  String get id => 'external';

  @override
  Float64List renderChannel(
    List<TrackerCell> cells,
    TrackerTiming timing, {
    Float64List? into,
  }) =>
      (into ?? Float64List(timing.totalSamples))
        ..fillRange(0, timing.totalSamples, 0.25);
}

void main() {
  test('a late voice waits through the previous bar and keeps trailing silence',
      () {
    final score = _score(const [
      Measure([_rest, _rest]),
      Measure([_rest], voice2: [_note, _rest]),
    ]);
    for (final voice in [null, _cello]) {
      final clip = ScoreSource.single(score, quarterMs: 100, instrument: voice);
      final pcm = clip.render(48000);
      expect(pcm.length, 19200);
      expect(pcm.take(9600).every((s) => s == 0), isTrue);
      expect(pcm.skip(9600).take(4800).any((s) => s != 0), isTrue);
      expect(pcm.skip(14400).every((s) => s == 0), isTrue);
    }
    expect(_note.id, isNull);
  });

  test('triplets share one exact beat across voice and bar boundaries', () {
    final score = _score([
      for (var i = 0; i < 20; i++)
        const Measure(
          [_rest],
          voice3: [
            NoteElement(
              pitches: [Pitch(Step.e)],
              duration: NoteDuration.eighth,
            ),
            RestElement(NoteDuration.eighth),
            RestElement(NoteDuration.eighth),
          ],
          tuplets: [TupletSpan(0, 2, actual: 3, normal: 2, voice: 2)],
        ),
    ]);
    final plan = scheduleScore([score], quarterMs: 101);
    expect(plan.endSeconds, closeTo(2.02, 1e-10));
    final strikes = plan.stemsByPart.single.single;
    var at = 0;
    final starts = <int>[];
    for (final strike in strikes) {
      if (strike.midis.isNotEmpty) starts.add(at);
      at += strike.ms;
    }
    expect(starts, [for (var i = 0; i < 20; i++) i * 101]);
    expect(renderScore(score, quarterMs: 101, sampleRate: 48000).length, 96960);
  });

  test('a clip follows the project clock while Workshop follows score tempos',
      () {
    final score = _score(const [
      Measure([_note], startRepeat: true),
      Measure([_note], tempoChange: Tempo(60), endRepeat: true),
    ]).copyWith(tempo: const Tempo(120));
    final plan = scheduleScore([score], quarterMs: 125);
    expect(
      plan.stemsByPart.single.single.map((s) => s.ms),
      [125, 125, 125, 125],
    );
    expect(renderScore(score, quarterMs: 125).length, kDawSampleRate ~/ 2);
    expect(workshopPlayback([score]).endSeconds, 3);
  });

  test('tempo changes align overlapping voices and set the loop start', () {
    final score = _score([
      for (var i = 0; i < 32; i++)
        Measure(
          [_note.copyWith(id: 'n$i')],
          voice2: [_note.copyWith(id: 'v$i')],
          tempoChange: Tempo(60.0 + i * 3),
        ),
    ]);
    final reference = playbackSchedule(score);
    final plan = workshopPlayback([score], speed: 0.75);
    for (final event in reference.timeline) {
      final cue = plan.schedule.singleWhere((s) => s.id == event.elementId);
      expect(
        cue.start,
        closeTo(reference.tempoMap.secondsAt(event.start) / 0.75, 1e-10),
      );
      expect(
        cue.end,
        closeTo(reference.tempoMap.secondsAt(event.end) / 0.75, 1e-10),
      );
    }
    final loop = workshopPlayback([score], loopIds: const {'n15'}, speed: 0.75);
    expect(loop.quarterBpm, 105);
    expect(loop.endSeconds, closeTo(60 / 105 / 0.75, 1e-10));
  });

  test('an anonymous note cannot shadow a real id or change concert pitch', () {
    final score = _score([
      Measure([
        _note,
        _note.copyWith(id: 'playback:0:0', pitches: const [Pitch(Step.e)]),
      ]),
    ]).copyWith(transposition: Transposition.bFlat);
    final plan = scheduleScore([score], quarterMs: 125);
    expect(plan.stemsByPart.single.single.map((s) => s.midis.single), [58, 62]);
    expect(score.measures.single.elements.first.id, isNull);
  });

  test('a repeated first staff sets bar starts for the whole ensemble', () {
    final leader = _score(const [
      Measure([_rest, _rest], startRepeat: true),
      Measure([_rest], endRepeat: true),
    ]);
    final other = _score(const [
      Measure([]),
      Measure([_note]),
    ]);
    final parts = MultiPartScore([leader, other]);
    final audio = renderMultiPartWithInstrument(
      parts,
      _cello,
      quarterMs: 100,
      sampleRate: 48000,
    );
    final clip = ScoreSource(parts, quarterMs: 100, instrument: _cello);
    expect(audio, clip.render(48000));
    expect(audio.length, 28800);
    for (final start in [0, 14400]) {
      expect(audio.skip(start).take(9600).every((s) => s == 0), isTrue);
      expect(audio.skip(start + 9600).take(4800).any((s) => s != 0), isTrue);
    }
  });

  test('silent clips keep pickup, whole bar and multiple rest durations', () {
    final score = _score([
      Measure(const [_rest], pickup: true, actualDuration: Fraction(1, 4)),
      const Measure(
        [RestElement(NoteDuration.whole)],
        timeChange: TimeSignature(3, 4),
      ),
      Measure(const [], multiRest: 2),
    ]);
    final pcm = renderScoreWithInstrument(score, _cello, quarterMs: 100);
    expect(pcm.length, kDawSampleRate);
    expect(pcm.every((s) => s == 0), isTrue);
    expect(workshopPlayback([score]).render(_cello).length, 5 * kDawSampleRate);
  });

  test(
      'cache identity distinguishes timing, expression and same-name instruments',
      () {
    final plain = _score(const [
      Measure([_note, _note]),
    ]);
    final key = ScoreSource.single(plain).cacheKey;
    for (final bar in [
      const Measure([_note], voice2: [_note]),
      Measure([_note.copyWith(tieToNext: true), _note]),
      Measure([_note.copyWith(velocity: 2), _note]),
      const Measure([_note, _note], endRepeat: true),
    ]) {
      expect(ScoreSource.single(_score([bar])).cacheKey, isNot(key));
    }
    final source = ScoreSource.single(plain, key: 'revision');
    final faster = ScoreSource.single(plain, key: 'revision', quarterMs: 100);
    expect(faster.cacheKey, isNot(source.cacheKey));
    const piano = AdditiveInstrument('cello', Instrument.piano);
    expect(
      source.withInstrument(_cello).cacheKey,
      isNot(source.withInstrument(piano).cacheKey),
    );
  });

  test('two voices on the same score survive project reload and a fresh render',
      () {
    final score = _score(const [
      Measure([_note, _rest]),
    ]);
    final clip = ScoreSource.single(score, quarterMs: 100, instrument: _cello);
    final other = clip.withInstrument(const PulseInstrument('pulse'));
    final timeline = DawTimeline(
      tracks: [
        DawTrack(clips: [Clip(source: clip), Clip(source: other)]),
      ],
    );
    final cache = <Object, Float64List>{};
    final restored = projectFromJson(projectToJson(timeline), warmCache: cache);
    final clips = restored.tracks.single.clips;
    final a = clips.first.source as ScoreSource;
    final b = clips.last.source as ScoreSource;
    expect(cache, hasLength(2));
    expect(cache.keys, contains(a.cacheKey));
    expect(cache.keys, contains(b.cacheKey));
    expect(a.quarterMs, 100);
    expect((a.instrument as AdditiveInstrument).instrument, Instrument.cello);
    expect(b.instrument, isA<PulseInstrument>());
    expect(a.render(48000), clip.render(48000));
    expect(b.render(48000), other.render(48000));
  });

  test('an external voice keeps its own audio and editable score across saves',
      () {
    final score = _score(const [
      Measure([_note]),
    ]);
    final plain = ScoreSource.single(score, quarterMs: 80);
    final external = plain.withInstrument(_ExternalVoice());
    expect(clipSourceToJson(external)!['kind'], 'bakedScore');
    final original = external.render(kDawSampleRate)[30];
    expect(original, greaterThan(0));
    var timeline = DawTimeline(
      tracks: [
        DawTrack(clips: [Clip(source: plain), Clip(source: external)]),
      ],
    );
    for (var pass = 0; pass < 2; pass++) {
      final cache = <Object, Float64List>{};
      timeline = projectFromJson(projectToJson(timeline), warmCache: cache);
      final clips = timeline.tracks.single.clips;
      final saved = clips.last.source as ScoreSource;
      expect(cache, hasLength(2));
      expect(cache.keys, contains(saved.cacheKey));
      expect(saved.usesSavedAudio, isTrue);
      final bar = saved.score.parts.single.measures.single;
      final note = bar.elements.whereType<NoteElement>().single;
      expect(note.pitches.single.midiNumber, _note.pitches.single.midiNumber);
      expect(note.duration, _q);
      expect(saved.quarterMs, 80);
      expect(saved.render(kDawSampleRate)[30], closeTo(original, 1e-4));
      expect(saved.withInstrument(_cello).usesSavedAudio, isFalse);
      expect(saved.withInstrument(null).usesSavedAudio, isFalse);
    }
    final saved = timeline.tracks.single.clips.last.source as ScoreSource;
    final service = DawService()
      ..setTrackInstrument(0, _cello)
      ..addClip(saved);
    expect(service.clipSourceAt(0, 0), same(saved));
    final edit = MultiPartScore([
      _score(const [
        Measure([_rest]),
      ]),
    ]);
    service.replaceScoreClipSource(saved, edit);
    final updated = service.clipSourceAt(0, 0) as ScoreSource;
    expect(updated.usesSavedAudio, isFalse);
    expect(updated.quarterMs, 80);
    expect(updated.render(kDawSampleRate).every((s) => s == 0), isTrue);
    service.dispose();
  });

  test('voiced clip data requires a decodable voice and a positive clock', () {
    final score = _score(const [
      Measure([_note]),
    ]);
    final source = ScoreSource.single(score);
    final plain = clipSourceToJson(source)!;
    final voiced = clipSourceToJson(source.withInstrument(_cello))!;
    expect(plain['kind'], 'score');
    expect(voiced['kind'], 'voicedScore');
    expect((clipSourceFromJson(plain)! as ScoreSource).instrument, isNull);
    expect(clipSourceFromJson({...voiced, 'quarterMs': 0}), isNull);
    expect(clipSourceFromJson({...voiced, 'instrument': null}), isNull);
    expect(
      clipSourceFromJson({
        ...voiced,
        'instrument': {'type': 'unrecognized'},
      }),
      isNull,
    );
  });

  test('waveforms respect score contents and mono insert gain on both sides',
      () {
    final service = DawService()
      ..addClip(
        ScoreSource.single(
          _score(const [
            Measure([_note, _rest]),
          ]),
        ),
      )
      ..addClip(
        ScoreSource.single(
          _score(const [
            Measure([_rest, _note]),
          ]),
        ),
      )
      ..addClip(SampleSource(Float64List.fromList([0.8, 0.8])));
    expect(service.clipPeaks(0, 0, buckets: 2).last, 0);
    expect(service.clipPeaks(0, 1, buckets: 2).last, greaterThan(0));
    service.addClipEffect(0, 2, DawClipEffectType.gain);
    service.setClipEffectParam(0, 2, 0, 'gainDb', -20);
    final channels = service.clipStereoPeaks(0, 2, buckets: 1);
    expect(channels.left.single, closeTo(0.08, 1e-8));
    expect(channels.left, channels.right);
  });
}
