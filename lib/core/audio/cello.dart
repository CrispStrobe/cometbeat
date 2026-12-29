import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/score_voice.dart';
import 'package:comet_beat/core/audio/synth.dart';

/// Render one voice of the built-in cello. Slurred pitches share one bow
/// envelope and continuous oscillator phases. A pluck excites the partials
/// according to its position along the string, then each decays independently
/// in wall-clock time, regardless of the written length.
Float64List renderCello(
  List<ScoreStrike> strikes, {
  int sampleRate = kSampleRate,
}) {
  final timbre = timbreFor(Instrument.cello);
  final ends = <int>[0];
  var ms = 0;
  for (final strike in strikes) {
    ms += strike.ms;
    ends.add((ms * sampleRate / 1000).round());
  }

  final samples = Float64List(ends.last);
  for (var first = 0; first < strikes.length;) {
    final head = strikes[first];
    if (head.midis.isEmpty) {
      first++;
      continue;
    }
    final pizz = head.stroke == CelloStroke.pizzicato;
    var limit = first + 1;
    while (!pizz &&
        limit < strikes.length &&
        strikes[limit].stroke == CelloStroke.legato &&
        strikes[limit].midis.length == head.midis.length) {
      limit++;
    }
    final start = ends[first];
    final stop = ends[limit];
    // Resume the oscillator and decay at the loop entry. Only the audible
    // span needs a buffer, even for a long tied note.
    final skip = (head.skipMs * sampleRate / 1000).round();
    final trim = (strikes[limit - 1].trimMs * sampleRate / 1000).round();
    final duration = stop - start + skip + trim;
    final phases = List<double>.filled(head.midis.length, 0);
    for (var i = first; i < limit; i++) {
      final strike = strikes[i];
      for (final (index, midi) in strike.midis.indexed) {
        final step = 2 * math.pi * midiToFrequency(midi) / sampleRate;
        if (i == first) phases[index] = step * skip;
        for (final (h, level) in timbre.harmonics.indexed) {
          final harmonic = h + 1;
          final omega = step * harmonic;
          if (omega >= math.pi) break;
          final phase = phases[index] * harmonic;
          // Pluck about one fifth of the way along the string. The fifth
          // partial has a node here. Higher modes lose energy more quickly.
          const point = math.pi / 5;
          final weight =
              pizz ? math.sin(point * harmonic) / math.sin(point) : 1.0;
          final decay = pizz ? math.exp(-(5 + h * 3) / sampleRate) : 1.0;
          final initial = pizz && skip > 0 ? math.pow(decay, skip) : 1.0;
          final amplitude = strike.gain * level * weight * initial;
          // Damped sine recurrence avoids a trig call for every sample.
          var previous = amplitude * math.sin(phase - omega) / decay;
          var current = amplitude * math.sin(phase);
          final coefficient = 2 * math.cos(omega) * decay;
          final squared = decay * decay;
          for (var j = ends[i]; j < ends[i + 1]; j++) {
            samples[j] += current;
            final next = coefficient * current - squared * previous;
            previous = current;
            current = next;
          }
        }
        phases[index] += step * (ends[i + 1] - ends[i]);
      }
    }

    final attack = math.min(
      (pizz ? 2 : timbre.attackMs) * sampleRate / 1000,
      duration / 3,
    );
    final release = math.min(sampleRate * 0.003, (stop - start) / 3);
    final damping = pizz ? 1.0 : math.exp(-timbre.decay / duration);
    var gain = math.pow(damping, skip).toDouble();
    for (var j = start; j < stop; j++) {
      final entry = skip > 0 ? math.min(1.0, (j - start) / release) : 1.0;
      final fadeIn = math.min(1.0, (j - start + skip) / attack);
      final fadeOut = math.min(1.0, (stop - 1 - j) / release);
      samples[j] *= gain * fadeIn * fadeOut * entry;
      gain *= damping;
    }
    first = limit;
  }
  return samples;
}
