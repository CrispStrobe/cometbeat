import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/synth.dart' show kSampleRate, wavBytes;
import 'package:comet_beat/core/notation/bowed_arranger.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart' show Tuning;

/// Use the same strings as the notation and fingering tools. Reversing tab
/// order preserves the re-entrant strings of ukulele and banjo. Only include
/// tunings whose lowest open string stays above the detector's 55 Hz floor.
enum TunerInstrument {
  chromatic,
  cello,
  guitar,
  violin,
  viola,
  dropD,
  dadgad,
  openG,
  ukulele,
  mandolin,
  banjo;

  Tuning? get tuning => switch (this) {
        chromatic => null,
        cello => BowedInstrument.cello.tuning,
        guitar => Tuning.standardGuitar,
        violin => BowedInstrument.violinTuning,
        viola => BowedInstrument.violaTuning,
        dropD => Tuning.dropDGuitar,
        dadgad => Tuning.dadgadGuitar,
        openG => Tuning.openGGuitar,
        ukulele => Tuning.ukulele,
        mandolin => Tuning.mandolin,
        banjo => Tuning.banjoOpenG,
      };

  static final _strings = {
    for (final preset in values) preset: tunerStrings(preset.tuning),
  };

  List<int> get strings => _strings[this]!;
}

/// Tab line one is the last string in the tuner's physical order. Sorting by
/// frequency would move re-entrant strings and lose the player's orientation.
List<int> tunerStrings(Tuning? tuning, {int capo = 0}) =>
    List<int>.unmodifiable(
      tuning?.strings.reversed.map((p) => p.midiNumber + capo) ?? const <int>[],
    );

/// A selected open string, or the calibrated A4 when no string is pinned.
double referenceHz(int a4, {int? target}) =>
    a4.toDouble() * math.pow(2, ((target ?? 69) - 69) / 12);

/// One second of steady pitch with a raised-cosine taper at each end.
/// Use a plain sine regardless of the current instrumental sound.
Uint8List tunerReferenceWav(int a4, {int? target}) {
  final step = 2 * math.pi * referenceHz(a4, target: target) / kSampleRate;
  final samples = Int16List(kSampleRate);
  const fade = kSampleRate ~/ 50;
  for (var i = 0; i < samples.length; i++) {
    final edge = math.min(i, samples.length - 1 - i);
    final gain = edge >= fade ? 1.0 : (1 - math.cos(math.pi * edge / fade)) / 2;
    samples[i] = (8000 * gain * math.sin(step * i)).round();
  }
  return wavBytes(samples);
}

typedef TunerReading = ({int nearest, double cents});

/// Keep one measurement per analyzer hop. Callback batches have no effect
/// on spacing. A silent frame counts toward elapsed time but not accuracy.
class TunerHistory {
  TunerHistory({required int sampleRate, required int hop})
      : capacity = (sampleRate * seconds / hop).ceil();

  static const seconds = 5;
  final int capacity;
  final _frames = ListQueue<TunerReading?>();
  Iterable<TunerReading?> get frames => _frames;
  int _revision = 0;
  int get revision => _revision;

  void add(TunerReading? reading) {
    if (_frames.length == capacity) _frames.removeFirst();
    _frames.addLast(reading);
    _revision++;
  }

  void clear() {
    _frames.clear();
    _revision++;
  }

  int? inTunePercent(int tolerance) {
    var voiced = 0;
    var inTune = 0;
    for (final frame in _frames) {
      if (frame == null) continue;
      voiced++;
      if (frame.cents.abs() <= tolerance) inTune++;
    }
    return voiced == 0 ? null : (100 * inTune / voiced).round();
  }
}

/// Filter the measured pitch before selecting a note. Averaging signed cents
/// across a semitone boundary would turn +49 and −49 into a false green light.
class TunerMeter {
  static const tolerances = [2, 5, 10];
  static const minA4 = 415;
  static const maxA4 = 465;

  final _recent = <double>[];
  double? _frequency;
  double? get frequency => _frequency;

  void add(PitchReading reading) {
    if (!reading.hasPitch || !reading.frequency.isFinite) {
      _recent.clear();
      _frequency = null;
      return;
    }
    if (_recent.length == 5) _recent.removeAt(0);
    _recent.add(reading.frequency);
    final sorted = _recent.toList()..sort();
    // Use an observed value even during warmup, so two very different
    // pitches can never invent a third note between them.
    _frequency = sorted[sorted.length ~/ 2];
  }

  TunerReading? measure(int a4, {int? target}) {
    final hz = frequency;
    if (hz == null) return null;
    final reading = PitchReading(frequency: hz, clarity: 1, a4: a4.toDouble());
    final midi = reading.midi;
    final nearest = midi.round();
    return (nearest: nearest, cents: (midi - (target ?? nearest)) * 100);
  }
}
