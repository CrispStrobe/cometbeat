import 'package:comet_beat/features/games/composition/tab_document.dart';
import 'package:crisp_notation/crisp_notation.dart' show NoteDuration;

/// Document commands return the cursor position for the edited document.
/// The screen owns undo snapshots and rendering.
class TabEditor {
  const TabEditor(this.doc, this.column, this.string);
  final TabDocument doc;
  final int column;
  final int string;

  void enter(int fret, NoteDuration duration) {
    doc.setDuration(column, duration);
    doc.setFret(column, string, fret);
  }

  void clear() => doc.clearCell(column, string);

  int addColumn() {
    doc.insertColumn(column + 1);
    return (column + 1).clamp(0, doc.columns.length - 1);
  }

  int removeColumn() {
    doc.removeColumn(column);
    return column.clamp(0, doc.columns.length - 1);
  }

  int insert(List<TabColumn> columns) {
    doc.insertColumnsAt(column + 1, columns);
    return (column + columns.length).clamp(0, doc.columns.length - 1);
  }
}

/// One forward-only playback pass. Columns are absolute even for a bar loop.
class TabPlayhead {
  final _schedule = <({int column, int end, bool note})>[];
  int _cursor = 0;
  int get totalMs => _schedule.isEmpty ? 0 : _schedule.last.end;

  void reset(List<(List<int>, int)> events, int from) {
    _cursor = 0;
    _schedule.clear();
    var col = from;
    for (final (midis, ms) in events) {
      _schedule.add((column: col++, end: totalMs + ms, note: midis.isNotEmpty));
    }
  }

  Set<String> highlight(int ms) {
    while (_cursor < _schedule.length && _schedule[_cursor].end <= ms) {
      _cursor++;
    }
    if (_cursor == _schedule.length || !_schedule[_cursor].note) {
      return const {};
    }
    return {'t${_schedule[_cursor].column}'};
  }
}
