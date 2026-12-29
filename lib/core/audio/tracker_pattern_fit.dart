// WS-X2 — fitting a FOREIGN pattern into the one on screen.
//
// A dropped document arrives as a whole `TrackerSong` with its own shape: its
// own channel count, its own row count, its own tempo. The pattern it is landing
// in has none of those things in common, and `TrackerEngine.setChannelCells`
// **asserts that the cell list matches the row count** — every existing caller
// satisfies that by construction (they edit the pattern they are in), so nothing
// had ever handed it a grid from somewhere else. That is the third time in this
// arc that accepting a foreign document has broken an invariant a surface's own
// callers happened to keep; the fix is to fit deliberately, and to say what
// fitting cost.
//
// Pure Dart, no engine and no widgets: the arithmetic of what fits is exactly
// the part worth testing, and the Tracker screen cannot be tested at speed
// (its playhead Ticker never stops, so `pumpAndSettle` hangs on it).

import 'package:comet_beat/core/audio/tracker_engine.dart';

/// A foreign grid, cut to a target pattern's shape, plus what that cost.
class FittedPattern {
  const FittedPattern({
    required this.cells,
    required this.droppedChannels,
    required this.droppedRows,
    required this.droppedNotes,
    this.changedVoices = false,
  });

  /// Exactly `channels × rows` cells, ready for `setChannelCells`.
  final List<List<TrackerCell>> cells;

  /// Channels the target has no room for.
  final int droppedChannels;

  /// Rows past the end of the target pattern.
  final int droppedRows;

  /// Notes actually lost — the number worth showing a person.
  ///
  /// Channels and rows describe the SHAPE; a song can be 32 rows long and only
  /// use the first four, in which case "16 rows trimmed" is technically true and
  /// practically alarming for no reason. This counts what really went.
  final int droppedNotes;

  /// Notes will play through a different destination instrument.
  final bool changedVoices;

  /// Whether anything was lost, i.e. whether a drop needs to say so.
  bool get isLossy => droppedNotes > 0 || changedVoices;
}

/// Cut [source] (a channel-major grid, as `TrackerEngine.exportCells` returns)
/// to [channels] × [rows].
///
/// Extra channels and extra rows are dropped rather than wrapped or squeezed:
/// wrapping a 32-row pattern into 16 would interleave the second half of the
/// music with the first, which is unrecognisable rather than merely shorter, and
/// squeezing would silently change the rhythm. A short source is padded with
/// empty cells so the result always matches the target exactly.
FittedPattern fitCellsToPattern(
  List<List<TrackerCell>> source, {
  required int channels,
  required int rows,
  bool changedVoices = false,
}) {
  if (channels <= 0 || rows <= 0) {
    return const FittedPattern(
      cells: [],
      droppedChannels: 0,
      droppedRows: 0,
      droppedNotes: 0,
    );
  }
  var droppedNotes = 0;
  final out = <List<TrackerCell>>[];
  for (var channel = 0; channel < channels; channel++) {
    final from =
        channel < source.length ? source[channel] : const <TrackerCell>[];
    out.add([
      for (var row = 0; row < rows; row++)
        row < from.length ? from[row] : TrackerCell.empty,
    ]);
    for (var row = rows; row < from.length; row++) {
      if (from[row].midi != null) droppedNotes++;
    }
  }
  for (var channel = channels; channel < source.length; channel++) {
    for (final cell in source[channel]) {
      if (cell.midi != null) droppedNotes++;
    }
  }
  final sourceRows = source.fold<int>(
    0,
    (widest, channel) => channel.length > widest ? channel.length : widest,
  );
  return FittedPattern(
    cells: out,
    droppedChannels: source.length > channels ? source.length - channels : 0,
    droppedRows: sourceRows > rows ? sourceRows - rows : 0,
    droppedNotes: droppedNotes,
    changedVoices: changedVoices,
  );
}

/// A drum cell stores a drum index, not a MIDI pitch. Keep matching channel
/// positions first, then route displaced parts to compatible free channels.
/// Several drum columns can share a drum lane until hits coincide.
FittedPattern fitChannelsToPattern(
  List<TrackerChannel> source,
  List<TrackerChannel> target, {
  required int rows,
}) {
  final columns = List<List<TrackerCell>>.generate(target.length, (_) => []);
  final free = {for (var i = 0; i < target.length; i++) i};
  final pending = <TrackerChannel>[];
  var changedVoices = false;

  bool drums(TrackerChannel c) => c.instrument is PercussionInstrument;
  final drumLanes = [
    for (final i in free)
      if (drums(target[i])) i,
  ];
  bool compatible(TrackerChannel c, int i) {
    final voice = target[i].instrument;
    if (voice is SampleInstrument && voice.sample.isEmpty) return false;
    return drums(c) == drums(target[i]);
  }

  void place(TrackerChannel c, int i) {
    free.remove(i);
    if (!drums(c) && c.instrument.id != target[i].instrument.id) {
      changedVoices = true;
    }
    // Only drum columns can receive additional hits below.
    columns[i] = drums(c) ? List.of(c.cells) : c.cells;
  }

  for (final (i, c) in source.indexed) {
    if (!c.hasAnyNote) continue;
    if (i < target.length && compatible(c, i)) {
      place(c, i);
    } else {
      pending.add(c);
    }
  }
  for (final c in pending) {
    final lane = free.where((i) => compatible(c, i)).firstOrNull;
    if (lane != null) {
      place(c, lane);
      continue;
    }
    // Pass only the remaining collisions to the ordinary trim counter.
    final excess = List.of(c.cells);
    if (drums(c)) {
      for (final (row, cell) in c.cells.indexed) {
        if (cell.isEmpty) continue;
        for (final i in drumLanes) {
          if (row >= columns[i].length || !columns[i][row].isEmpty) continue;
          columns[i][row] = cell;
          excess[row] = TrackerCell.empty;
          break;
        }
      }
    }
    if (excess.any((cell) => !cell.isEmpty)) columns.add(excess);
  }
  return fitCellsToPattern(
    columns,
    channels: target.length,
    rows: rows,
    changedVoices: changedVoices,
  );
}
