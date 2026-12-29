part of 'advanced_tracker_screen.dart';

/// Commands shared by the pattern grid, keyboard and touch menus.
extension _TrackerCommands on _AdvancedTrackerScreenState {
  /// Move the cursor and drop any selection (a plain move / click).
  void _moveCursorClearing(int channel, int row) {
    _entry.resetColumns();
    _rebuild(
      () => _cursor.moveClearing(
        channel,
        row,
        channels: _song.channelCount,
        rows: _song.rows,
      ),
    );
    _ensureCursorVisible();
  }

  /// Extend the selection to (channel,row): arm the anchor at the current cursor
  /// if none, then move the cursor to the new corner.
  void _extendTo(int channel, int row) {
    _entry.resetColumns();
    _rebuild(
      () => _cursor.extendTo(
        channel,
        row,
        channels: _song.channelCount,
        rows: _song.rows,
      ),
    );
    _ensureCursorVisible();
  }

  void _unmark() => _rebuild(() {
        _cursor.clearSelection();
        _marking = false;
      });

  void _selectTrack() {
    _rebuild(() => _cursor.selectChannel(rows: _song.rows));
    _ensureCursorVisible();
  }

  void _selectPattern() {
    _rebuild(
      () => _cursor.selectAll(channels: _song.channelCount, rows: _song.rows),
    );
    _ensureCursorVisible();
  }

  void _copyBlock() {
    final s = _cursor.rect;
    _clipboard = _song.copyBlock(s.cLo, s.rLo, s.cHi, s.rHi);
  }

  void _cutBlock() {
    final s = _cursor.rect;
    _copyBlock();
    _pushUndo();
    _rebuild(() => _song.clearBlock(s.cLo, s.rLo, s.cHi, s.rHi));
    _syncPlayback();
  }

  void _pasteBlock({bool mix = false}) {
    if (_clipboard == null) return;
    _pushUndo();
    _rebuild(
      () =>
          _song.pasteBlock(_clipboard!, _cursor.channel, _cursor.row, mix: mix),
    );
    _syncPlayback();
  }

  void _clearBlock() {
    final s = _cursor.rect;
    _pushUndo();
    _rebuild(() => _song.clearBlock(s.cLo, s.rLo, s.cHi, s.rHi));
    _syncPlayback();
  }

  void _transposeBlock(int semitones) {
    final s = _cursor.rect;
    _pushUndo();
    _rebuild(() => _song.transposeBlock(s.cLo, s.rLo, s.cHi, s.rHi, semitones));
    _syncPlayback();
  }

  /// FT2 "interpolate": linearly ramps each selected channel's note volumes from
  /// the top selected row to the bottom (a fade/swell over the block).
  /// Inserts a blank row at the cursor across every channel — the rows below
  /// shift down one and the last row falls off (row count stays fixed).
  void _insertRow() {
    _pushUndo();
    _rebuild(() {
      for (var c = 0; c < _song.channelCount; c++) {
        for (var r = _song.rows - 1; r > _cursor.row; r--) {
          _song.engine.setCell(c, r, _song.engine.cellAt(c, r - 1));
        }
        _song.engine.clearCell(c, _cursor.row);
      }
    });
    _syncPlayback();
  }

  /// Deletes the cursor row across every channel — the rows below shift up one
  /// and the last row becomes blank.
  void _deleteRow() {
    _pushUndo();
    _rebuild(() {
      for (var c = 0; c < _song.channelCount; c++) {
        for (var r = _cursor.row; r < _song.rows - 1; r++) {
          _song.engine.setCell(c, r, _song.engine.cellAt(c, r + 1));
        }
        _song.engine.clearCell(c, _song.rows - 1);
      }
    });
    _syncPlayback();
  }

  void _interpolateBlock() {
    if (!_cursor.hasSelection) return;
    final s = _cursor.rect;
    if (s.rHi <= s.rLo) return;
    _pushUndo();
    _rebuild(() {
      for (var c = s.cLo; c <= s.cHi; c++) {
        final v0 = _song.engine.cellAt(c, s.rLo).volume ?? 1.0;
        final v1 = _song.engine.cellAt(c, s.rHi).volume ?? 1.0;
        for (var r = s.rLo; r <= s.rHi; r++) {
          if (_song.engine.cellAt(c, r).midi == null) continue;
          final t = (r - s.rLo) / (s.rHi - s.rLo);
          final v = (v0 + (v1 - v0) * t).clamp(0.0, 1.0);
          _song.engine.setCellVolume(c, r, v >= 0.999 ? null : v);
        }
      }
    });
    _syncPlayback();
  }

  /// Fill each selected channel's per-cell instrument from its TOP selected
  /// row down over the block (the cursor cell alone when nothing is marked) —
  /// set a voice once at the top, then stamp it across the whole column. Like
  /// interpolate, it works per-channel; empty cells are left untouched.
  void _fillInstrumentBlock() {
    final s = _cursor.rect;
    _pushUndo();
    _rebuild(() {
      for (var c = s.cLo; c <= s.cHi; c++) {
        final inst = _song.engine.cellAt(c, s.rLo).instrument;
        for (var r = s.rLo; r <= s.rHi; r++) {
          if (_song.engine.cellAt(c, r).midi == null) continue;
          _song.engine.setCellInstrument(c, r, inst);
        }
      }
    });
    _syncPlayback();
  }

  /// Fills a chromatic run down the selection: from each channel's top selected
  /// note to its bottom selected note (a glissando). No-op without a marked
  /// block spanning ≥2 rows.
  void _interpolateNotesBlock() {
    if (!_cursor.hasSelection) return;
    final s = _cursor.rect;
    if (s.rHi <= s.rLo) return;
    _pushUndo();
    _rebuild(
      () => _song.interpolateNotesBlock(s.cLo, s.rLo, s.cHi, s.rHi),
    );
    _syncPlayback();
  }

  /// Stamps a chord at the cursor: root pitch-class [pc] + [octave] set the root
  /// MIDI, [intervals] the chord shape. [arp] lays it down the cursor column at
  /// the edit-step spacing; otherwise across consecutive tracks. New notes take
  /// the active pool voice.
  void _applyChordAtCursor(
    int pc,
    int octave,
    List<int> intervals, {
    required bool arp,
  }) {
    final rootMidi = ((octave + 1) * 12 + pc).clamp(0, 127);
    _pushUndo();
    _rebuild(() {
      if (arp) {
        final step = _editStep < 1 ? 1 : _editStep;
        _song.stampArpeggio(
          _cursor.channel,
          _cursor.row,
          rootMidi,
          intervals,
          step: step,
          instrument: _activeInstrument,
        );
      } else {
        _song.stampChordAcross(
          _cursor.channel,
          _cursor.row,
          rootMidi,
          intervals,
          instrument: _activeInstrument,
        );
      }
    });
    _syncPlayback();
  }
}
