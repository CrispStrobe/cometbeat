import 'package:comet_beat/core/audio/loop_engine.dart'
    show DrumRowsPattern, LoopMeter;
import 'package:comet_beat/core/audio/synth.dart' show Drum;

/// Make an editable copy with one equally sized row per voice. A saved clip
/// can have trailing silent bars. For a bare pattern choose the shortest
/// Drum Kit grid that contains all of its hits.
DrumRowsPattern drumGridForEditing(
  DrumRowsPattern pattern, {
  LoopMeter meter = LoopMeter.fourFour,
  int? bars,
}) {
  final width = meter.stepsPerBar;
  final count = bars?.clamp(1, 8) ??
      const [2, 4, 8].firstWhere(
        (n) => pattern.rows.values.every((row) => row.length <= n * width),
        orElse: () => 8,
      );
  final steps = count * width;

  List<T> fit<T>(List<T> row, T padding) => [
        for (var i = 0; i < steps; i++) i < row.length ? row[i] : padding,
      ];

  final velocities = pattern.velocities;
  return DrumRowsPattern(
    {
      for (final drum in Drum.values)
        drum: fit(pattern.rows[drum] ?? const <bool>[], false),
    },
    velocities: velocities == null
        ? null
        : {
            for (final entry in velocities.entries)
              entry.key: fit(entry.value, 1.0),
          },
  );
}
