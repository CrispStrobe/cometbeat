import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/practice/sing_melody.dart';
import 'package:comet_beat/core/audio/transcription/dio.dart';
import 'package:comet_beat/core/audio/transcription/route.dart';
import 'package:comet_beat/core/audio/transcription/separated_stem.dart';
import 'package:flutter_test/flutter_test.dart';

/// A "sung" line: three half-second notes with a little vibrato.
Float64List _line(List<int> midi, int sr) {
  final per = sr ~/ 2;
  final x = Float64List(per * midi.length);
  var phase = 0.0;
  for (var n = 0; n < midi.length; n++) {
    final hz = 440 * math.pow(2, (midi[n] - 69) / 12);
    for (var i = 0; i < per; i++) {
      final t = i / sr;
      final f = hz * (1 + 0.004 * math.sin(2 * math.pi * 5.5 * t));
      phase += 2 * math.pi * f / sr;
      x[n * per + i] = 0.5 * math.sin(phase) + 0.15 * math.sin(2 * phase);
    }
  }
  return x;
}

void main() {
  test('finds the sung notes on a background isolate (pure-Dart engine)',
      () async {
    const sr = 44100;
    final line = _line([60, 64, 67], sr);
    // The UI isolate must stay free: count event-loop turns while it runs.
    var turns = 0;
    var running = true;
    Future<void> ticker() async {
      while (running) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        turns++;
      }
    }

    final tick = ticker();
    final result = await singMelody(line, sr, useCrepe: false);
    running = false;
    await tick;

    expect(result.engine, SingF0Engine.dio);
    expect(result.notes.map((n) => n.midi).toList(), [60, 64, 67]);
    expect(turns, greaterThan(3), reason: 'the calling isolate kept running');
  });

  test('stereo windows keep sustained notes across joins and include the tail',
      () async {
    const sr = 16000;
    final mono =
        _line([60, 60, 60, 60, 60, 64, 64, 64, 64, 64, 64, 64, 67], sr);
    final left = Float32List.fromList(mono);
    final right = Float32List(mono.length + 37);
    final stem = SeparatedStem('vocals', left, right, sr);
    final result = await singStemMelody(stem, useCrepe: false);
    expect(result.notes.map((note) => note.midi), [60, 64, 67]);
    expect(result.notes[1].onMs, closeTo(2500, 60));
    expect(result.notes[1].offMs, closeTo(6000, 60));
    expect(result.notes.last.offMs, closeTo(6500, 60));
    final full = await transcribeMonophonic(
      stem.mono(),
      sampleRate: sr,
      f0: dioEstimator(),
    );
    expect(full, hasLength(result.notes.length));
    for (final (i, note) in full.indexed) {
      expect(result.notes[i].midi, note.midi);
      expect(result.notes[i].onMs, closeTo(note.onMs, 10));
      expect(result.notes[i].offMs, closeTo(note.offMs, 10));
    }
  });

  test('cancellation stops requests before reading the next window', () async {
    final samples = Float32List(16000 * 8);
    final stem = SeparatedStem('vocals', samples, samples, 16000);
    var requests = 0;
    final result = await singStemMelody(
      stem,
      useCrepe: false,
      cancelled: () => ++requests == 2,
    );
    expect(requests, 2);
    expect(result.notes, isEmpty);
  });

  test('a failed source releases the waiting worker', () async {
    final samples = Float32List(16000);
    final stem = SeparatedStem('vocals', samples, samples, 16000);
    await expectLater(
      singStemMelody(
        stem,
        useCrepe: false,
        cancelled: () => throw StateError('reader failed'),
      ),
      throwsStateError,
    );
  });
}
