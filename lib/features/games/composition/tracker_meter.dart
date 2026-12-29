import 'package:comet_beat/core/audio/loop_timing.dart' show LoopMeter;
import 'package:comet_beat/core/audio/tracker_engine.dart' show TrackerTiming;

/// How a pattern's rows group into beats and bars, for drawing.
///
/// [rowsPerBeat] normally comes from the pattern's own `stepsPerBeat`; the
/// tracker also lets it be overridden, because FT2's row-highlight spacing is a
/// reading aid people set to taste (every 4 rows in a busy pattern, every 8 in
/// a sparse one) and is not always the musical beat.
class TrackerMeter {
  const TrackerMeter({
    this.rowsPerBeat = 4,
    this.beatsPerBar = 4,
    this.compoundBarRows,
  })  : assert(rowsPerBeat > 0),
        assert(beatsPerBar > 0),
        assert(compoundBarRows == null || compoundBarRows > 0);

  factory TrackerMeter.fromTiming(TrackerTiming timing) {
    final meter = timing.meter;
    return TrackerMeter(
      rowsPerBeat: (timing.rowsPerBar / meter.pulsesPerBar).round(),
      beatsPerBar: meter.pulsesPerBar,
      compoundBarRows: meter == LoopMeter.sixEight ? timing.rowsPerBar : null,
    );
  }

  /// In 6/8 a dotted quarter can fall between rows at odd resolutions.
  /// Round that pulse within each bar so following bars stay aligned.
  final int? compoundBarRows;
  final int rowsPerBeat;
  final int beatsPerBar;

  /// Rows between bar lines.
  int get rowsPerBar => compoundBarRows ?? rowsPerBeat * beatsPerBar;

  /// Whether a beat line belongs at [row].
  bool isBeat(int row) => row >= 0 && (row % rowsPerBar) % rowsPerBeat == 0;

  /// Whether a BAR line belongs at [row] — the stronger of the two.
  ///
  /// Every bar row is also a beat row; callers that draw both should test this
  /// one first, or the bar is drawn as a beat and the meter reads as 4/4 no
  /// matter what it is.
  bool isBar(int row) => row >= 0 && row % rowsPerBar == 0;

  /// Which bar [row] falls in, counting from 1 as musicians do.
  int barOf(int row) => row < 0 ? 1 : (row ~/ rowsPerBar) + 1;

  /// The beat within its bar, counting from 1.
  int beatInBar(int row) =>
      row < 0 ? 1 : ((row % rowsPerBar) ~/ rowsPerBeat) + 1;

  TrackerMeter copyWith({int? rowsPerBeat, int? beatsPerBar}) => TrackerMeter(
        rowsPerBeat: rowsPerBeat ?? this.rowsPerBeat,
        beatsPerBar: beatsPerBar ?? this.beatsPerBar,
        compoundBarRows:
            compoundBarRows != null && (beatsPerBar ?? this.beatsPerBar) == 2
                ? (rowsPerBeat == null ? compoundBarRows : rowsPerBeat * 2)
                : null,
      );

  String get label => compoundBarRows != null
      ? '6/8 · 2 pulses in $rowsPerBar rows'
      : '$beatsPerBar/4 · $rowsPerBeat rows a beat';

  @override
  bool operator ==(Object other) =>
      other is TrackerMeter &&
      other.rowsPerBeat == rowsPerBeat &&
      other.beatsPerBar == beatsPerBar &&
      other.compoundBarRows == compoundBarRows;

  @override
  int get hashCode => Object.hash(rowsPerBeat, beatsPerBar, compoundBarRows);
}

/// The meters worth offering. Deliberately short: this is a reading aid, and a
/// list of every conceivable meter would bury the two people actually want.
const List<TrackerMeter> kCommonMeters = [
  TrackerMeter(),
  TrackerMeter(beatsPerBar: 3),
  TrackerMeter(rowsPerBeat: 6, beatsPerBar: 2, compoundBarRows: 12),
  TrackerMeter(beatsPerBar: 6),
  TrackerMeter(rowsPerBeat: 3),
  TrackerMeter(rowsPerBeat: 8),
];
