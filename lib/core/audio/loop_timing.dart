import 'package:comet_beat/core/audio/synth.dart' show kSampleRate;

/// Loop grids count eighth notes. Tempo always counts quarter notes per
/// minute, including in compound time. The pulse controls visual grouping.
enum LoopMeter {
  fourFour(4, 4, 2),
  threeFour(3, 4, 2),
  sixEight(6, 8, 3);

  const LoopMeter(this.numerator, this.denominator, this.stepsPerPulse);

  final int numerator;
  final int denominator;
  final int stepsPerPulse;

  static LoopMeter? fromSignature(Object? signature) {
    for (final meter in values) {
      if (meter.signature == signature) return meter;
    }
    return null;
  }

  int get stepsPerBar => numerator * 8 ~/ denominator;
  int get pulsesPerBar => stepsPerBar ~/ stepsPerPulse;
  int get patternSteps => stepsPerBar * 2;
  String get signature => '$numerator/$denominator';
}

/// Shared musical clock for pitched, drum and recorded patterns. The original
/// 4/4 clock retains its integer divisions for existing recordings and tokens.
class LoopTiming {
  const LoopTiming({
    required this.tempoBpm,
    this.swing = 0,
    this.bars = 2,
    this.meter = LoopMeter.fourFour,
  })  : assert(tempoBpm > 0),
        assert(bars > 0);

  final int tempoBpm;
  final double swing;
  final int bars;
  final LoopMeter meter;

  /// Legacy constants for fixed 4/4 grids such as the built-in presets.
  static const beatsPerBar = 4;
  static const stepsPerBar = beatsPerBar * 2;

  int get totalSteps => meter.stepsPerBar * bars;

  /// Nominal quarter and eighth durations. Use [boundaryMs] for note placement.
  int get beatMs => 60000 ~/ tempoBpm;
  int get stepMs => beatMs ~/ 2;

  // Ten milliseconds is an integer 441 samples. Round each new meter's bar
  // once, then place steps relative to that bar so copies tile exactly.
  int get barMs => meter == LoopMeter.fourFour
      ? stepsPerBar * stepMs
      : (3000 * meter.stepsPerBar / tempoBpm).round() * 10;

  /// Space the count-in evenly over one bar, preserving the legacy tick.
  Duration get pulseDuration => meter == LoopMeter.fourFour
      ? Duration(milliseconds: beatMs)
      : Duration(microseconds: (barMs * 1000 / meter.pulsesPerBar).round());

  int get totalMs => barMs * bars;
  int get totalSamples => (totalMs * kSampleRate) ~/ 1000;
  Duration get loopLength => Duration(milliseconds: totalMs);

  /// Paired swing would delay the second dotted-quarter pulse of a 6/8 bar.
  /// Keep compound eighths straight and all bar boundaries fixed.
  int boundaryMs(int step) {
    final delay = step.isOdd && meter.stepsPerPulse == 2
        ? (stepMs * swing / 10).round() * 10
        : 0;
    if (meter == LoopMeter.fourFour) return step * stepMs + delay;
    final width = meter.stepsPerBar;
    final offset = (barMs * (step % width) / (10 * width)).round() * 10;
    return (step ~/ width) * barMs + offset + delay;
  }

  /// Invert the actual note boundaries, including delayed offbeats. The
  /// loop seam (and every whole number of passes) returns to step zero.
  int stepAtMs(int elapsedMs) {
    final phase = elapsedMs % totalMs;
    var low = 0;
    var high = totalSteps;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (boundaryMs(mid) <= phase) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }
}

/// Two bars in the fixed 4/4 style library and the KU1 groove format.
const kPatternSteps = LoopTiming.stepsPerBar * 2;
