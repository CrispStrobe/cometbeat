import 'package:comet_beat/core/audio/play_along.dart';

export 'package:comet_beat/core/audio/play_along.dart' show NoteMeasurement;

/// A completed pass. Keep the measurements and target positions, never the
/// recording or microphone identity. Mutating the engine cannot change a take.
class PlayAlongTake {
  PlayAlongTake._(
    this.bpm,
    this.a4,
    this.octaveAgnostic,
    this.tolerance,
    this.hitCoverage,
    List<NoteMeasurement> measurements,
  ) : notes = List.unmodifiable(measurements);

  factory PlayAlongTake.completed(
    PlayAlongEngine engine, {
    required double a4,
  }) {
    if (!engine.finished || engine.judged != engine.notes.length) {
      throw StateError('Only a completed take can be compared');
    }
    return PlayAlongTake._snapshot(
      engine,
      a4,
      [for (final n in engine.notes) n.measurement],
    );
  }

  factory PlayAlongTake.loop(
    PlayAlongEngine engine,
    LoopPass pass, {
    required double a4,
  }) =>
      PlayAlongTake._snapshot(engine, a4, pass.notes);

  factory PlayAlongTake._snapshot(
    PlayAlongEngine engine,
    double a4,
    List<NoteMeasurement> notes,
  ) =>
      PlayAlongTake._(
        engine.chart.bpm,
        a4,
        engine.chart.octaveAgnostic,
        engine.centsTolerance,
        engine.hitCoverage,
        notes,
      );

  final int bpm;
  final double a4;
  final bool octaveAgnostic;
  final double tolerance;
  final double hitCoverage;
  final List<NoteMeasurement> notes;

  // Game progress is rewritten on each game result. Bound each retained
  // comparison, while allowing an immediate report and CSV for any length.
  static const maxSavedNotes = 512;

  bool comparableTo(PlayAlongTake other) {
    if (bpm != other.bpm ||
        a4 != other.a4 ||
        octaveAgnostic != other.octaveAgnostic ||
        tolerance != other.tolerance ||
        hitCoverage != other.hitCoverage ||
        notes.length != other.notes.length) {
      return false;
    }
    for (final (i, note) in notes.indexed) {
      final old = other.notes[i];
      if (note.midi != old.midi ||
          note.beat != old.beat ||
          note.duration != old.duration) {
        return false;
      }
    }
    return true;
  }

  Map<String, Object> toJson() => {
        'bpm': bpm,
        'a4': a4,
        'octaves': octaveAgnostic,
        'tolerance': tolerance,
        'hitCoverage': hitCoverage,
        'notes': [
          for (final n in notes)
            [
              n.midi,
              n.beat,
              n.duration,
              n.hit,
              n.coverage,
              n.signedCents,
              n.absoluteCents,
            ],
        ],
      };

  /// A malformed optional comparison must not invalidate stars or play counts.
  static PlayAlongTake? tryRead(Object? value) {
    if (value
        case {
          'bpm': final int bpm,
          'a4': final num a4,
          'octaves': final bool octaves,
          'tolerance': final num tolerance,
          'hitCoverage': final num threshold,
          'notes': final List<dynamic> rows,
        }) {
      if (bpm <= 0 ||
          !a4.isFinite ||
          a4 <= 0 ||
          !tolerance.isFinite ||
          tolerance < 0 ||
          !threshold.isFinite ||
          threshold < 0 ||
          threshold > 1 ||
          rows.length > maxSavedNotes) {
        return null;
      }
      final notes = <NoteMeasurement>[];
      for (final row in rows) {
        if (row
            case [
              final int midi,
              final num beat,
              final num duration,
              final bool hit,
              final num coverage,
              final num? signed,
              final num? absolute
            ]) {
          if (midi < 0 ||
              midi > 127 ||
              !beat.isFinite ||
              !duration.isFinite ||
              duration <= 0 ||
              !coverage.isFinite ||
              coverage < 0 ||
              coverage > 1 ||
              (coverage == 0) != (signed == null) ||
              (signed == null) != (absolute == null) ||
              (signed != null && !signed.isFinite) ||
              (absolute != null && (!absolute.isFinite || absolute < 0))) {
            return null;
          }
          notes.add(
            (
              midi: midi,
              beat: beat.toDouble(),
              duration: duration.toDouble(),
              hit: hit,
              coverage: coverage.toDouble(),
              signedCents: signed?.toDouble(),
              absoluteCents: absolute?.toDouble(),
            ),
          );
        } else {
          return null;
        }
      }
      return PlayAlongTake._(
        bpm,
        a4.toDouble(),
        octaves,
        tolerance.toDouble(),
        threshold.toDouble(),
        notes,
      );
    }
    return null;
  }

  /// Only fixed labels and numeric values enter the CSV. Empty cells mean no
  /// evidence of target pitch, which is different from zero cents of error.
  String csv({PlayAlongTake? previous}) {
    final text = StringBuffer(
      'take,note,beat,duration_beats,midi,bpm,a4_hz,octave_agnostic,tolerance_cents,hit_coverage,hit,measured_coverage,signed_cents,mean_absolute_cents\r\n',
    );
    void write(String label, PlayAlongTake take) {
      for (final (i, n) in take.notes.indexed) {
        text.write(
          [
            label,
            i + 1,
            n.beat,
            n.duration,
            n.midi,
            take.bpm,
            take.a4,
            take.octaveAgnostic,
            take.tolerance,
            take.hitCoverage,
            n.hit,
            n.coverage.toStringAsFixed(4),
            n.signedCents?.toStringAsFixed(2) ?? '',
            n.absoluteCents?.toStringAsFixed(2) ?? '',
          ].join(','),
        );
        text.write('\r\n');
      }
    }

    if (previous != null && comparableTo(previous)) write('previous', previous);
    write('current', this);
    return text.toString();
  }
}
