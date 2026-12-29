import 'dart:typed_data';

import 'package:comet_beat/core/audio/cello.dart';
import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/audio/score_fx.dart';
import 'package:comet_beat/core/audio/score_voice.dart';
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show AdditiveInstrument, PulseInstrument, SampleInstrument;
import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:comet_beat/features/workshop/workshop_playhead.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

NoteElement _note(
  String id,
  int midi, {
  NoteDuration duration = NoteDuration.quarter,
  bool tie = false,
}) =>
    NoteElement(
      pitches: [Pitch.fromMidi(midi)],
      duration: duration,
      tieToNext: tie,
      id: id,
    );

int _length(WorkshopStem stem) => stem.fold(0, (sum, e) => sum + e.ms);

Score _score(List<Measure> bars, {double bpm = 120}) =>
    Score(clef: Clef.treble, measures: bars, tempo: Tempo(bpm));

void main() {
  const cello = AdditiveInstrument('cello', Instrument.cello);

  test('a late loop resumes a decaying pluck, a bow and a sampled note', () {
    final lead = _score([
      Measure([_note('first', 64), _note('middle', 67), _note('last', 69)]),
    ]);
    final bass = _score([
      Measure([_note('held', 60, duration: NoteDuration.whole)]),
    ]);
    final plucked =
        bass.copyWith(annotations: const [Annotation('held', 'pizz.')]);
    final sample = Float64List(kSampleRate * 2);
    for (var i = 0; i < sample.length; i++) {
      sample[i] = (i / sample.length) * 0.8;
    }
    for (final (part, voice) in [
      (bass, cello),
      (plucked, cello),
      (bass, SampleInstrument('ramp', sample)),
      (bass, const AdditiveInstrument('piano', Instrument.piano)),
    ]) {
      final full =
          workshopPlayback([lead, part], mutedParts: const {0}).render(voice);
      final loop = workshopPlayback(
        [lead, part],
        mutedParts: const {0},
        loopIds: const {'middle'},
      );
      final strike = loop.stems.single.single;
      expect((strike.skipMs, strike.ms, strike.trimMs), (500, 500, 1000));
      final pcm = loop.render(voice);
      expect(pcm.length, kSampleRate ~/ 2);
      // The first and last 3 ms are tapered at a cut to avoid clicks.
      var error = 0.0;
      for (var i = 150; i < pcm.length - 150; i++) {
        error += (pcm[i] - full[i + kSampleRate ~/ 2]).abs();
      }
      expect(error / pcm.length, lessThan(1e-6), reason: voice.id);
      expect(pcm.first, 0);
      expect(pcm.last, 0);
    }
  });

  test('a tie crossing both loop edges retains the first head’s playing state',
      () {
    final tied = _score([
      Measure([
        _note('a', 48, tie: true),
        _note('b', 48, tie: true),
        _note('c', 48),
      ]),
    ]).copyWith(
      annotations: const [
        Annotation('a', 'pizz.'),
        Annotation('b', 'arco'),
      ],
      dynamics: const [
        DynamicMarking('a', DynamicLevel.pp),
        DynamicMarking('b', DynamicLevel.ff),
      ],
    );
    final plan = workshopPlayback([tied], loopIds: const {'b'});
    final strike = plan.stems.single.single;
    expect((strike.skipMs, strike.ms, strike.trimMs), (500, 500, 500));
    expect(strike.gain, 33 / 127);
    expect(strike.stroke, CelloStroke.pizzicato);
    expect(plan.schedule, [(id: 'b', start: 0.0, end: 0.5)]);
  });

  test('looping the end of a staccato note does not sound it again', () {
    final lead = _score([
      Measure([
        _note('a', 60, duration: NoteDuration.half),
        _note('b', 60),
        _note('c', 60),
      ]),
    ]);
    final bass = _score([
      const Measure([
        NoteElement(
          pitches: [Pitch(Step.c)],
          duration: NoteDuration.whole,
          articulations: {Articulation.staccato},
          id: 'short',
        ),
      ]),
    ]);
    final plan = workshopPlayback(
      [lead, bass],
      mutedParts: const {0},
      loopIds: const {'c'},
    );
    expect(plan.render(cello).length, kSampleRate ~/ 2);
    expect(plan.render(cello).every((s) => s == 0), isTrue);
  });

  test('a loop through a turn starts on the current ornament pitch', () {
    final lead = _score(
      [
        Measure([
          _note('a', 60, duration: NoteDuration.sixteenth),
          _note('b', 60, duration: NoteDuration.eighth),
        ]),
      ],
      bpm: 125,
    );
    final bass = _score([
      const Measure([
        NoteElement(
          id: 'turn',
          pitches: [Pitch(Step.c)],
          duration: NoteDuration.half,
          ornament: Ornament.turn,
        ),
      ]),
    ]);
    final plan = workshopPlayback(
      [lead, bass],
      mutedParts: const {0},
      loopIds: const {'b'},
    );
    expect(plan.stems.single.map((s) => (s.midis.single, s.ms)), [
      (59, 60),
      (60, 180),
    ]);
  });

  test('unnamed and empty final rests keep their time through meter changes',
      () {
    final score = _score([
      Measure([_note('a', 60), const RestElement(NoteDuration.quarter)]),
      const Measure(
        [],
        timeChange: TimeSignature(3, 4),
        tempoChange: Tempo(60),
      ),
      Measure(const [RestElement(NoteDuration.whole)], multiRest: 2),
    ]);
    final plan = workshopPlayback([score]);
    expect(plan.endSeconds, 10.0);
    expect(plan.schedule.single.end, 0.5);
    expect(plan.render(cello).length, 10 * kSampleRate);
    final short = workshopPlayback([
      _score([
        Measure([_note('a', 60), const RestElement(NoteDuration.eighth)]),
      ]),
    ]);
    expect(short.endSeconds, 0.75);
    expect(short.render(cello, audition: true).length, kSampleRate * 3 ~/ 4);
    final empty = workshopPlayback([
      _score([
        Measure([_note('a', 60)]),
        const Measure([], timeChange: TimeSignature(3, 8)),
      ]),
    ]);
    expect(empty.endSeconds, 1.25);
  });

  test('a repeated selection loops one pass without intervening bars', () {
    final score = _score([
      Measure([_note('start', 48)], startRepeat: true),
      Measure([_note('target', 50)]),
      Measure([_note('end', 52)], endRepeat: true),
    ]);
    final plan = workshopPlayback([score], loopIds: const {'target'});
    expect(plan.schedule, [(id: 'target', start: 0.0, end: 0.5)]);
    expect(_length(plan.stems.single), 500);
  });

  test('all transport voices keep the relative level of the accompaniment', () {
    final score = _score([
      Measure([_note('lead', 60)], voice2: [_note('bass', 48)]),
    ]);
    final quietBass = score.copyWith(
      dynamics: const [
        DynamicMarking('lead', DynamicLevel.mf),
        DynamicMarking('bass', DynamicLevel.pp),
      ],
    );
    final loudBass = score.copyWith(
      dynamics: const [
        DynamicMarking('lead', DynamicLevel.mf),
        DynamicMarking('bass', DynamicLevel.ff),
      ],
    );
    for (final voice in [
      cello,
      const AdditiveInstrument('piano', Instrument.piano),
      const PulseInstrument('pulse'),
    ]) {
      final quiet = workshopPcm16(workshopPlayback([quietBass]).render(voice));
      final loud = workshopPcm16(workshopPlayback([loudBass]).render(voice));
      expect(quiet, isNot(equals(loud)), reason: voice.id);
      expect(quiet.length, kSampleRate ~/ 2);
    }
  });

  test('part gain and mute survive playback and final PCM conversion', () {
    const voice = PulseInstrument('pulse');
    final lead = _score([
      Measure([_note('lead', 60)]),
    ]);
    final quiet = lead.copyWith(
      metadata: withScoreFxChain(
        lead.metadata,
        parseFxChain('gain gainDb=-20').chain,
      ),
    );
    final other = _score([
      Measure([_note('other', 48)]),
    ]);
    final solo = workshopPcm16(workshopPlayback([lead]).render(voice));
    final plan = workshopPlayback([other, quiet], mutedParts: const {0});
    final pcm = workshopPcm16(plan.render(voice));
    expect(pcm[0], closeTo(solo[0] * 0.1, 1));
    expect(pcm.length, solo.length);
  });

  test('an effect can ring through a rest up to the practice boundary', () {
    final score = _score([
      Measure([
        _note('a', 60),
        const RestElement(NoteDuration.quarter, id: 'rest'),
      ]),
    ]);
    final delayed = score.copyWith(
      metadata: withScoreFxChain(
        score.metadata,
        parseFxChain('delay delayMs=500 feedback=0.1 mix=60%').chain,
      ),
    );
    final plan = workshopPlayback([delayed], loopIds: const {'a', 'rest'});
    final pcm = plan.render(const PulseInstrument('pulse'));
    expect(pcm.length, kSampleRate);
    expect(pcm.skip(kSampleRate ~/ 2).any((s) => s.abs() > 0.01), isTrue);
    final short = workshopPlayback([delayed], loopIds: const {'a'});
    expect(short.render(cello).length, kSampleRate ~/ 2);
  });

  test('the audition follows repeated bars, concert pitch and a late entrance',
      () {
    final lead = _score([
      const Measure([RestElement(NoteDuration.quarter)], startRepeat: true),
      const Measure(
        [RestElement(NoteDuration.quarter)],
        tempoChange: Tempo(60),
        endRepeat: true,
      ),
    ]);
    final bass = _score(
      [
        const Measure([]),
        Measure(const [], voice2: [_note('late', 50)]),
      ],
      bpm: 80,
    ).copyWith(transposition: Transposition.bFlat);
    final pcm = workshopInstrumentPreview([lead, bass], cello);
    final expected = renderCello(const [
      ScoreStrike([], 500),
      ScoreStrike([48], 1000),
      ScoreStrike([], 500),
      ScoreStrike([48], 1000),
    ]);
    expect(pcm.length, 3 * kSampleRate);
    expect(pcm, expected);
  });

  test('the audition mixes voices through their own part effects', () {
    final lead = _score([
      Measure([_note('a', 60)], voice2: [_note('b', 64)]),
    ]);
    final quiet = lead.copyWith(
      metadata: withScoreFxChain(
        lead.metadata,
        parseFxChain('gain gainDb=-60').chain,
      ),
    );
    final bass = _score([
      Measure([_note('c', 48, duration: NoteDuration.half)]),
    ]);
    final mix = workshopInstrumentPreview([quiet, bass], cello);
    final solo = workshopInstrumentPreview([bass], cello);
    final dry = workshopInstrumentPreview([lead], cello);
    expect(mix.length, solo.length);
    var error = 0.0;
    for (var i = 0; i < dry.length; i++) {
      error += (mix[i] - solo[i] - dry[i] * 0.001).abs();
    }
    expect(error / dry.length, lessThan(1e-6));
    expect(mix.skip(dry.length), solo.skip(dry.length));
  });

  test('the practice count-in uses the meter and tempo at the selection', () {
    final score = _score([
      Measure([_note('before', 60)]),
      Measure(
        [_note('selected', 62)],
        timeChange: const TimeSignature(6, 8),
        tempoChange: const Tempo(90),
      ),
    ]).copyWith(timeSignature: const TimeSignature(3, 4));
    final plan = workshopPlayback([score], loopIds: const {'selected'});
    expect(plan.meter, const TimeSignature(6, 8));
    expect(plan.quarterBpm, 90);
    expect(
      WorkshopPlayhead.countInLength(
        quarterBpm: plan.quarterBpm,
        beats: plan.meter.beats,
        beatUnit: plan.meter.beatUnit,
      ),
      2,
    );
  });

  test('tuplets fit the shared beat and dynamics carry into a loop', () {
    final score = _score([
      Measure(
        [_note('a', 48), _note('b', 50), _note('c', 52)],
        tuplets: const [TupletSpan(0, 2, actual: 3, normal: 2)],
      ),
    ]).copyWith(
      dynamics: const [
        DynamicMarking('a', DynamicLevel.pp),
        DynamicMarking('b', DynamicLevel.sf),
      ],
    );
    final pcm = workshopInstrumentPreview([score], cello);
    expect(pcm.length, kSampleRate);
    final loop = workshopPlayback([score], loopIds: const {'b', 'c'});
    expect(loop.stems.single.map((s) => s.gain), [112 / 127, 33 / 127]);
  });

  test('a loop inherits pizzicato in its voice and arco cancels it', () {
    final score = _score([
      Measure(
        [_note('a', 48), _note('b', 48), _note('c', 48)],
        voice2: [_note('d', 48), _note('e', 48), _note('f', 48)],
      ),
    ]).copyWith(
      annotations: const [
        Annotation('a', 'Pizzicato'),
        Annotation('c', 'arco'),
      ],
    );
    final plan = workshopPlayback([score], loopIds: const {'b', 'c'});
    expect(plan.stems.first.map((s) => s.stroke), [
      CelloStroke.pizzicato,
      CelloStroke.bowed,
    ]);
    expect(plan.stems.last.map((s) => s.stroke).toSet(), {CelloStroke.bowed});
    final pcm = renderCello(plan.stems.first);
    double energy(int ms) {
      final start = (ms * kSampleRate / 1000).round();
      var sum = 0.0;
      for (var i = start; i < start + 882; i++) {
        sum += pcm[i] * pcm[i];
      }
      return sum;
    }

    expect(energy(5), greaterThan(energy(505) * 2));
    expect(energy(450), lessThan(energy(950) / 4));
    expect(
      wavBytes(workshopPcm16(plan.render(cello))).length,
      44 + 2 * kSampleRate,
    );
  });

  test('one bow crosses the slur, except at rests and loop boundaries', () {
    final score = _score([
      Measure([
        _note('a', 48),
        _note('b', 48),
        _note('c', 48),
        const RestElement(NoteDuration.quarter),
        _note('d', 48),
      ]),
    ]).copyWith(slurs: const [Slur('a', 'd')]);
    final stem = workshopPlayback([score]).stems.single;
    expect(stem.map((s) => s.stroke), [
      CelloStroke.bowed,
      CelloStroke.legato,
      CelloStroke.legato,
      CelloStroke.bowed,
      CelloStroke.bowed,
    ]);
    // Splitting the same pitch under a slur must not restart its oscillator.
    final pcm = renderCello(stem.take(3).toList());
    final held = renderCello(const [
      ScoreStrike([48], 1500),
    ]);
    var error = 0.0;
    for (var i = 0; i < held.length; i++) {
      error += (pcm[i] - held[i]).abs();
    }
    expect(error / held.length, lessThan(1e-6));
    final loop = workshopPlayback([score], loopIds: const {'b', 'c'});
    expect(loop.stems.single.first.stroke, CelloStroke.bowed);
    expect(loop.stems.single.last.stroke, CelloStroke.legato);
  });

  test(
      'tremolo spans ties and a trill follows a changed key before transposing',
      () {
    final score = _score([
      const Measure([
        NoteElement(
          id: 'a',
          pitches: [Pitch(Step.c)],
          duration: NoteDuration.quarter,
          tieToNext: true,
          tremolo: 2,
        ),
      ]),
      Measure([_note('b', 60)]),
      const Measure(
        [
          NoteElement(
            id: 'c',
            pitches: [Pitch(Step.e)],
            duration: NoteDuration.quarter,
            ornament: Ornament.trill,
          ),
        ],
        keyChange: KeySignature(1),
        tempoChange: Tempo(60),
      ),
    ]).copyWith(transposition: Transposition.bFlat);
    final plan = workshopPlayback([score], speed: 0.5);
    expect(plan.schedule.map((e) => e.id), ['a', 'b', 'c']);
    final stem = plan.stems.single;
    expect(stem.take(8).map((s) => s.ms), List.filled(8, 250));
    expect(stem.take(8).map((s) => s.midis.single).toSet(), {58});
    expect(stem.skip(8).map((s) => s.midis.single), [
      62,
      64,
      62,
      64,
      62,
      64,
      62,
      64,
    ]);
    expect(_length(stem), 4000);
  });

  test('two voices sound together and an unlabelled rest leaves a gap', () {
    final score = _score([
      Measure(
        [_note('a', 60), _note('b', 62)],
        voice2: [const RestElement(NoteDuration.quarter), _note('c', 48)],
      ),
    ]);
    final plan = workshopPlayback([score]);
    expect(plan.stems.map(_length), [1000, 1000]);
    expect(plan.stems.last.first.midis, isEmpty);
    expect(plan.stems.last.first.ms, 500);
    expect(plan.stems.last.last.midis, [48]);
    final cursor = WorkshopPlayhead()
      ..start(plan.schedule, endSeconds: plan.endSeconds);
    cursor.step(0.1);
    expect(cursor.sounding, {'a'});
    cursor.step(0.6);
    expect(cursor.sounding, {'b', 'c'});
    expect(cursor.step(1).action, PlayheadAction.stop);
  });

  test('a held accompaniment spans exactly the selected window at half speed',
      () {
    final lead = _score([
      Measure([_note('a', 60), _note('b', 62), _note('c', 64)]),
    ]);
    final bass = _score([
      Measure([_note('hold', 48, duration: NoteDuration.whole)]),
    ]);
    final plan = workshopPlayback(
      [lead, bass],
      speed: 0.5,
      loopIds: const {'b'},
    );
    expect(plan.looping, isTrue);
    expect(plan.stems.map(_length), [1000, 1000]);
    expect(plan.schedule, [
      (id: 'b', start: 0.0, end: 1.0),
      (id: 'hold', start: 0.0, end: 1.0),
    ]);
  });

  test('muting the leader retains its tempo changes, repeats and beat grid',
      () {
    final lead = _score([
      Measure([_note('a', 60)], startRepeat: true),
      Measure([_note('b', 62)], tempoChange: const Tempo(60), endRepeat: true),
    ]);
    final other = _score(
      [
        Measure([_note('lo', 60)]),
        Measure([_note('hi', 62)]),
      ],
      bpm: 90,
    ).copyWith(transposition: Transposition.bFlat);
    final plan = workshopPlayback([lead, other], mutedParts: const {0});
    expect(plan.stems.single.map((e) => e.ms), [500, 1000, 500, 1000]);
    expect(plan.stems.single.map((e) => e.midis.single), [58, 60, 58, 60]);
    expect(plan.schedule.map((e) => e.id), ['lo', 'hi', 'lo', 'hi']);
    expect(plan.endSeconds, 3.0);
  });

  test('whole-chord ties sustain without a second attack or a lost highlight',
      () {
    final tied = _score([
      Measure([_note('a', 60, tie: true)]),
      Measure([_note('b', 60), _note('c', 60)]),
    ]);
    final plan = workshopPlayback([tied]);
    expect(plan.stems.single.map((e) => e.ms), [1000, 500]);
    expect(plan.schedule.map((e) => e.id), ['a', 'b', 'c']);
  });

  test('partial chord ties keep their original dynamics and technique', () {
    const low = Pitch(Step.c);
    const high = Pitch(Step.g);
    final part = _score([
      Measure([
        NoteElement(
          pitches: const [low, high],
          duration: NoteDuration.quarter,
          id: 'a',
          tiedPitches: {high},
          velocity: 37,
        ),
        NoteElement(
          pitches: const [low, high],
          duration: NoteDuration.quarter,
          id: 'b',
          tiedPitches: {high},
          velocity: 99,
        ),
        _note('c', 67),
      ]),
    ]).copyWith(
      annotations: const [
        Annotation('a', 'pizz.'),
        Annotation('b', 'arco'),
      ],
    );
    final full = workshopPlayback([part]);
    expect(full.schedule.map((e) => e.id), ['a', 'b', 'c']);
    expect(full.stems, hasLength(2));
    final held = full.stems.singleWhere((s) => s.first.midis.single == 67);
    final repeated = full.stems.singleWhere((s) => s.first.midis.single == 60);
    expect(held.single.ms, 1500);
    expect(held.single.stroke, CelloStroke.pizzicato);
    expect(repeated.map((s) => s.ms), [500, 500]);
    expect(repeated.last.stroke, CelloStroke.bowed);
    final middle = workshopPlayback([part], loopIds: const {'b'});
    final strikes = [for (final stem in middle.stems) stem.single];
    final carry = strikes.singleWhere((s) => s.midis.single == 67);
    final fresh = strikes.singleWhere((s) => s.midis.single == 60);
    expect((carry.skipMs, carry.ms, carry.trimMs), (500, 500, 500));
    expect((fresh.skipMs, fresh.ms, fresh.trimMs), (0, 500, 0));
    expect(carry.gain, 37 / 127);
    expect(fresh.gain, 99 / 127);
    expect(middle.schedule.single.id, 'b');
  });

  test('changing chords sustain common tones and reuse the same stems', () {
    final part = _score([
      Measure([
        for (var i = 0; i < 16; i++)
          NoteElement(
            id: 'n$i',
            pitches: [Pitch.fromMidi(i.isEven ? 60 : 62), const Pitch(Step.g)],
            duration: NoteDuration.quarter,
            tieToNext: i < 15,
          ),
      ]),
    ]);
    final plan = workshopPlayback([part]);
    expect(plan.stems, hasLength(2));
    final held = plan.stems.singleWhere((s) => s.length == 1);
    expect(held.single.midis, [67]);
    expect(held.single.ms, 8000);
    final pulse = plan.stems.singleWhere((s) => s.length == 16);
    expect(pulse.map((s) => s.midis.single), [
      for (var i = 0; i < 16; i++) i.isEven ? 60 : 62,
    ]);
  });

  test('a broken partial tie does not cross a rest or suppress a new pitch',
      () {
    final part = _score([
      Measure([
        NoteElement(
          id: 'a',
          pitches: const [Pitch(Step.c), Pitch(Step.g)],
          duration: NoteDuration.quarter,
          tiedPitches: {const Pitch(Step.g)},
        ),
        const RestElement(NoteDuration.quarter, id: 'gap'),
        _note('b', 67),
      ]),
    ]);
    final plan = workshopPlayback([part]);
    expect(plan.stems.single.map((s) => s.midis), [
      [60, 67],
      <int>[],
      [67],
    ]);
  });

  test('fractional beat lengths accumulate no millisecond drift', () {
    final score = _score(
      [
        Measure(
          [for (var i = 0; i < 80; i++) _note('n$i', 60)],
          voice2: [_note('other', 48)],
        ),
      ],
      bpm: 137,
    );
    final plan = workshopPlayback([score]);
    expect(_length(plan.stems.first), (80 * 60000 / 137).round());
    final pcm = workshopPcm16(plan.render(const PulseInstrument('pulse')));
    expect(pcm.length, (80 * 60 * kSampleRate / 137).round());
    final counted = plan.withCountIn(pcm, totalMs: 1751);
    final start = (1751 * kSampleRate / 1000).round();
    expect(counted.length, start + pcm.length);
    for (var i = 0; i < 4; i++) {
      final at = (start * i / 4).round();
      expect(counted[at + 100], isNot(0));
      expect(counted[at + 3000], 0);
    }
    expect(counted.skip(start), pcm);
    expect(plan.stems.first.first.midis, [60]);
  });
}
