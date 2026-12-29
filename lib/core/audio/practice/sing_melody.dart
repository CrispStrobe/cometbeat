// lib/core/audio/practice/sing_melody.dart
//
// The sung melody of a separated vocal stem, found OFF the UI isolate.
//
// A whole song's vocal stem is minutes of audio: F0 + note segmentation over a
// 4-minute track measured ~36 s, which on the UI isolate is a frozen screen.
// Everything here therefore runs inside one [Isolate.run], and the F0 engine
// is opened INSIDE it — an FFI session or ONNX handle cannot cross isolates.
//
// Engine: CREPE via CrispASR's ggml FFI when its model is already cached (the
// same engine the transcription framework prefers), else WORLD DIO — the
// pure-Dart, model-free F0 the framework falls back to. No download is ever
// started from here.

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/transcription/contracts.dart'
    show NoteEvent, PitchFrame;
import 'package:comet_beat/core/audio/transcription/crispasr_ffi_pitch.dart'
    show crispasrFfiCrepeF0;
import 'package:comet_beat/core/audio/transcription/dio.dart' show dioEstimator;
import 'package:comet_beat/core/audio/transcription/route.dart'
    show notesFromPitchTrack;
import 'package:comet_beat/core/audio/transcription/separated_stem.dart';

/// Which F0 engine [singMelody] used.
enum SingF0Engine { crepe, dio }

typedef SingingMelody = ({List<NoteEvent> notes, SingF0Engine engine});

/// A mono recording that is already in memory.
Future<SingingMelody> singMelody(
  Float64List mono,
  int sampleRate, {
  bool useCrepe = true,
}) =>
    _transcribe(mono, null, sampleRate, useCrepe, null);

/// Read a stereo stem one window at a time. The owner keeps any memory maps
/// alive until this future completes. Cancellation stops further reads.
Future<SingingMelody> singStemMelody(
  SeparatedStem stem, {
  bool useCrepe = true,
  bool Function()? cancelled,
}) =>
    _transcribe(stem.left, stem.right, stem.sampleRate, useCrepe, cancelled);

typedef _Request = ({int from, int to, SendPort reply});
typedef _Window = (List<double>, List<double>?);

Future<SingingMelody> _transcribe(
  List<double> left,
  List<double>? right,
  int sampleRate,
  bool useCrepe,
  bool Function()? cancelled,
) async {
  if (sampleRate <= 0) throw ArgumentError.value(sampleRate, 'sampleRate');
  final frames = math.min(left.length, right?.length ?? left.length);
  final requests = ReceivePort();
  (Object, StackTrace)? failure;
  requests.cast<_Request>().listen((request) {
    _Window? window;
    try {
      if (!(cancelled?.call() ?? false)) {
        // A view could send the entire backing buffer across isolates. Copy
        // just the requested slices, preserving Float32 storage for stereo.
        window = (
          left.sublist(request.from, request.to),
          right?.sublist(request.from, request.to),
        );
      }
    } catch (error, stack) {
      // Always answer, even on failure, so the worker can finish.
      failure = (error, stack);
    }
    request.reply.send(window);
  });
  try {
    final result = await _run(requests.sendPort, frames, sampleRate, useCrepe);
    if (failure case (final error, final stack)) {
      Error.throwWithStackTrace(error, stack);
    }
    return result;
  } finally {
    requests.close();
  }
}

// Keep the closure in a separate scope so it cannot capture the original
// stem or the widget that owns the mapping.
Future<SingingMelody> _run(
  SendPort source,
  int frames,
  int sampleRate,
  bool useCrepe,
) =>
    Isolate.run(() async {
      final crepe = useCrepe ? await crispasrFfiCrepeF0() : null;
      final estimator = crepe ?? dioEstimator();
      final engine = crepe == null ? SingF0Engine.dio : SingF0Engine.crepe;
      final track = <PitchFrame>[];
      // Three seconds plus both margins keeps DIO's 16 kHz FFT at 65536.
      // Discard context frames and segment once so held notes span joins.
      final step = 3 * sampleRate;
      final margin = sampleRate ~/ 4;
      for (var start = 0; start < frames; start += step) {
        final end = math.min(frames, start + step);
        final from = math.max(0, start - margin);
        final to = math.min(frames, end + margin);
        final reply = ReceivePort();
        source.send((from: from, to: to, reply: reply.sendPort));
        final window = await reply.first as _Window?;
        if (window == null) return (notes: <NoteEvent>[], engine: engine);
        final (left, right) = window;
        final mono =
            right == null ? left as Float64List : Float64List(to - from);
        if (right != null) {
          for (var i = 0; i < mono.length; i++) {
            mono[i] = (left[i] + right[i]) * 0.5;
          }
        }
        final pitch = await estimator(mono, sampleRate);
        final offset = from * 1000 / sampleRate;
        for (final frame in pitch) {
          final timeMs = frame.timeMs + offset;
          if (timeMs < start * 1000 / sampleRate) continue;
          if (end < frames && timeMs >= end * 1000 / sampleRate) break;
          track.add(
            (
              timeMs: timeMs,
              f0Hz: frame.f0Hz,
              voicedProb: frame.voicedProb,
            ),
          );
        }
      }
      return (
        notes: [for (final p in notesFromPitchTrack(track)) p.note],
        engine: engine,
      );
    });
