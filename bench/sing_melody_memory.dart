// Build as a native executable so JIT compilation does not inflate RSS.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/practice/sing_melody.dart';
import 'package:comet_beat/core/audio/transcription/separated_stem.dart';

Future<void> main() async {
  const rate = 44100;
  const seconds = 360;
  final left = Float32List(rate * seconds);
  final right = Float32List(left.length);
  for (var i = 0; i < left.length; i++) {
    final hz = 220 + (i ~/ rate % 5) * 55;
    final phase = 2 * math.pi * hz * i / rate;
    left[i] = 0.4 * math.sin(phase);
    right[i] = left[i] + 0.1 * math.sin(2 * phase);
  }
  final stem = SeparatedStem('vocals', left, right, rate);
  final baseline = ProcessInfo.currentRss;
  var peak = baseline;
  final sampling = Timer.periodic(const Duration(milliseconds: 10), (_) {
    peak = math.max(peak, ProcessInfo.currentRss);
  });
  final elapsed = Stopwatch()..start();
  try {
    final result = await singStemMelody(stem, useCrepe: false);
    peak = math.max(peak, ProcessInfo.currentRss);
    final extra = peak - baseline;
    stdout.writeln('DIO, ${result.notes.length} notes in ${elapsed.elapsed}, '
        'sampled RSS delta ${(extra / 1000000).toStringAsFixed(1)} MB');
    if (result.notes.length != seconds ||
        result.notes.last.offMs < (seconds - 1) * 1000) {
      throw StateError('Expected one note per second through the final window');
    }
    if (extra >= 100000000) {
      throw StateError('Additional memory exceeded 100 MB');
    }
  } finally {
    sampling.cancel();
  }
}
