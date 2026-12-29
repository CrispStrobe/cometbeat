part of 'multi_part_document.dart';

/// Staff settings follow the imported document. Breaks and frames stay at
/// their written bar numbers, just like time and key changes in the editor.
class _ImportedLayout {
  // Weak keys let removed staves go when they leave the undo history.
  final _sourceIndex = Expando<int>();
  late final WrittenRhythm? _grid;
  late final int _gridBars;
  final Set<int> _partial, _cutaway, _cue, _systems, _pages;
  final Map<int, double> _spacers;
  final Map<int, TextFrame> _frames;
  final _chords = <({int staff, CrossStaffChord chord})>[];

  _ImportedLayout(
    MultiPartScore score,
    List<ScoreDocument> parts,
    List<Map<String, String>> ids,
  )   : _partial = score.partialParts,
        _cutaway = score.cutawayParts,
        _cue = score.cueParts,
        _systems = score.systemBreaks,
        _pages = score.pageBreaks,
        _spacers = score.spacers,
        _frames = score.textFrames {
    for (final (i, part) in parts.indexed) {
      _sourceIndex[part] = i;
    }
    _gridBars = parts.fold<int>(
      0,
      (n, part) => part.lastPreservedBar > n ? part.lastPreservedBar : n,
    );
    _grid = _gridBars == 0 || parts.length < 2
        ? null
        : WrittenRhythm(
            padScoreToBars(score.parts.first, _gridBars),
            barLimit: _gridBars,
            gridOnly: true,
          );
    for (final chord in score.crossStaffChords) {
      // Some formats use staff-local IDs. Only link an unambiguous pair.
      final matches = [
        for (var i = 0; i + 1 < ids.length; i++)
          if (ids[i][chord.upperId] case final upper?)
            if (ids[i + 1][chord.lowerId] case final lower?)
              (
                staff: i,
                chord:
                    CrossStaffChord(upper, lower, stemsDown: chord.stemsDown),
              ),
      ];
      if (matches.length == 1) _chords.add(matches.single);
    }
  }

  bool includes(ScoreDocument part) => _sourceIndex[part] != null;

  int? firstGridChange(ScoreDocument leader) =>
      _grid?.firstChangedBar(padScoreToBars(leader.buildScore(), _gridBars));

  MultiPartScore assemble(
    List<ScoreDocument> parts,
    List<Score> scores,
    List<StaffBracket> brackets,
    List<BarlineGroup> barlines,
  ) {
    final positions = {
      for (final (i, part) in parts.indexed)
        if (_sourceIndex[part] case final source?) source: i,
    };
    Set<int> staves(Set<int> source) => {
          for (final staff in source)
            if (positions[staff] case final i?) i,
        };
    bool inRange(int bar) => bar >= 0 && bar < scores.first.measures.length;
    return MultiPartScore(
      scores,
      brackets: brackets,
      barlineGroups: barlines,
      partialParts: staves(_partial),
      cutawayParts: staves(_cutaway),
      cueParts: staves(_cue),
      systemBreaks: _systems.where(inRange).toSet(),
      pageBreaks: _pages.where(inRange).toSet(),
      spacers: {
        for (final e in _spacers.entries)
          if (inRange(e.key)) e.key: e.value,
      },
      textFrames: {
        for (final e in _frames.entries)
          if (inRange(e.key)) e.key: e.value,
      },
      crossStaffChords: _alignedChords(scores, positions),
    );
  }

  // A shared stem requires adjacent staves and simultaneous notes. Check
  // the packed score, including rests and tuplets, before passing links to
  // the engraver or MusicXML writer. Undo can make a link valid again.
  List<CrossStaffChord> _alignedChords(
    List<Score> scores,
    Map<int, int> positions,
  ) {
    if (_chords.isEmpty) return const [];
    // Limit the timing scan to relevant staves and store only endpoints.
    final candidates = <CrossStaffChord>[];
    final staves = <int>{};
    final times = <String, (int, Fraction, Fraction)?>{};
    for (final (:staff, :chord) in _chords) {
      final i = positions[staff];
      if (i == null || positions[staff + 1] != i + 1) continue;
      final upper = MultiPartDocument.prefixFor(i) + chord.upperId;
      final lower = MultiPartDocument.prefixFor(i + 1) + chord.lowerId;
      candidates.add(CrossStaffChord(upper, lower, stemsDown: chord.stemsDown));
      staves.add(i);
      staves.add(i + 1);
      times[upper] = times[lower] = null;
    }
    for (final staff in staves) {
      for (final (bar, measure) in scores[staff].measures.indexed) {
        for (var voice = 0; voice < 4; voice++) {
          var onset = Fraction.zero;
          for (final (i, element) in measure.voiceAt(voice).indexed) {
            final duration = measure.effectiveDurationAt(i, voice: voice);
            if (element case NoteElement(id: final id?)
                when times.containsKey(id)) {
              times[id] = (bar, onset, duration);
            }
            onset = onset + duration;
          }
        }
      }
    }
    return [
      for (final chord in candidates)
        if (times[chord.upperId] != null &&
            times[chord.upperId] == times[chord.lowerId])
          chord,
    ];
  }
}
