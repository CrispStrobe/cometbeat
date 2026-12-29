import 'dart:math';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/synth.dart' show kSampleRate;
import 'package:comet_beat/core/audio/tuner.dart';
import 'package:flutter_test/flutter_test.dart';

PitchReading _pitch(double hz) =>
    PitchReading(frequency: hz, clarity: 1, a4: 440);

void main() {
  test('reference WAV is calibrated, tapered and exactly one second', () {
    final detector = PitchDetector();
    for (final (a4, target, frequency) in [
      (415, null, 415.0),
      (442, 57, 221.0),
      (465, 38, 77.586),
    ]) {
      final wav = tunerReferenceWav(a4, target: target);
      final data = ByteData.sublistView(wav);
      expect(wav.length, 44 + 2 * kSampleRate);
      expect(data.getUint32(24, Endian.little), kSampleRate);
      expect(data.getInt16(44, Endian.little), 0);
      expect(data.getInt16(wav.length - 2, Endian.little), 0);
      final samples = Float64List(detector.windowSize);
      for (var i = 0; i < samples.length; i++) {
        samples[i] = data.getInt16(44 + 2 * (4410 + i), Endian.little) / 32768;
      }
      final measured = detector.analyze(samples);
      expect(referenceHz(a4, target: target), closeTo(frequency, 0.02));
      expect(measured.frequency, closeTo(frequency, 0.05));
    }
  });

  test('the trace uses capture hops and silence is absent from accuracy', () {
    final history = TunerHistory(sampleRate: 44100, hop: 1024);
    expect(history.capacity, 216);
    expect(history.inTunePercent(5), isNull);
    history
      ..add((nearest: 69, cents: -5.0))
      ..add(null)
      ..add((nearest: 69, cents: 10.0));
    expect(history.inTunePercent(2), 0);
    expect(history.inTunePercent(5), 50);
    expect(history.inTunePercent(10), 100);
    for (var i = 0; i < history.capacity - 2; i++) {
      history.add(null);
    }
    expect(history.frames, hasLength(history.capacity));
    expect(history.inTunePercent(5), 0);
    history.clear();
    expect(history.frames, isEmpty);
    expect(history.inTunePercent(5), isNull);
  });

  test('retuning uses the same measured frequency immediately', () {
    final meter = TunerMeter()..add(_pitch(442));
    expect(meter.measure(440)!.cents, closeTo(7.85, 0.01));
    expect(meter.measure(442)!.cents, 0);
    expect(meter.measure(442, target: 68)!.cents, 100);
    expect(meter.measure(442, target: 70)!.cents, -100);
  });

  test('crossing the nearest-note boundary cannot flash in tune', () {
    final meter = TunerMeter();
    for (final cents in [49, 51, 49, 51, 51]) {
      meter.add(_pitch(440.0 * pow(2, cents / 1200)));
      expect(meter.measure(440)!.cents.abs(), closeTo(49, 1e-8));
    }
    expect(meter.measure(440)!.nearest, 70);
  });

  test('the filter rejects isolated octave jumps and resets on silence', () {
    final meter = TunerMeter();
    for (final hz in [440.0, 440.0, 440.0, 440.0, 880.0]) {
      meter.add(_pitch(hz));
    }
    expect(meter.frequency, 440);
    meter.add(PitchReading.silent());
    expect(meter.measure(440), isNull);
    meter.add(_pitch(220));
    expect(meter.measure(440)!.nearest, 57);
    meter.add(_pitch(double.infinity));
    expect(meter.frequency, isNull);
  });

  test('guided tuning follows physical string order and detector range', () {
    expect(TunerInstrument.chromatic.strings, isEmpty);
    expect(TunerInstrument.cello.strings, [36, 43, 50, 57]);
    expect(TunerInstrument.viola.strings, [48, 55, 62, 69]);
    expect(TunerInstrument.dropD.strings, [38, 45, 50, 55, 59, 64]);
    expect(TunerInstrument.dadgad.strings, [38, 45, 50, 55, 57, 62]);
    expect(TunerInstrument.ukulele.strings, [67, 60, 64, 69]);
    expect(TunerInstrument.banjo.strings, [67, 50, 55, 59, 62]);
    final detector = PitchDetector();
    for (final preset in TunerInstrument.values) {
      for (final midi in preset.strings) {
        final ratio = pow(2, (midi - 69) / 12);
        expect(TunerMeter.minA4 * ratio, greaterThan(detector.minFrequency));
        expect(TunerMeter.maxA4 * ratio, lessThan(detector.maxFrequency));
      }
    }
  });
}
