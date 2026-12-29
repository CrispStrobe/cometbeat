part of 'score_document.dart';

/// Voices outside the two editable streams keep their written bar and
/// element indices, including rests and nested tuplet spans. Undo snapshots
/// share this value until the document is cleared or another score loads.
class _PreservedVoices {
  const _PreservedVoices(this.bars, this.ids, this.dynamics, this.rhythm);

  static const empty = _PreservedVoices([], [], [], null);
  final List<Measure> bars;
  final List<String> ids;
  final List<DynamicMarking> dynamics;
  final WrittenRhythm? rhythm;

  static _PreservedVoices read(
    Score score,
    String Function() newId,
    Map<String, String> remap,
  ) {
    final last = score.measures.lastIndexWhere(
      (m) => m.voice3.isNotEmpty || m.voice4.isNotEmpty,
    );
    if (last < 0) return empty;

    final ids = <String>[];
    final marks = <DynamicMarking>[];
    final dynamics = {for (final d in score.dynamics) d.elementId: d};
    MusicElement copy(MusicElement element) {
      final id = newId();
      ids.add(id);
      final old = element.id;
      // A malformed duplicate must not steal an editable note's anchors.
      if (old != null && !remap.containsKey(old)) {
        remap[old] = id;
        final mark = dynamics[old];
        if (mark != null) {
          marks.add(reanchorDynamic(mark, id));
        }
      }
      return switch (element) {
        NoteElement() => element.copyWith(id: id),
        RestElement() =>
          RestElement(element.duration, id: id, hidden: element.hidden),
      };
    }

    final bars = [
      for (final m in score.measures.take(last + 1))
        m.copyWith(
          elements: const [],
          voice2: const [],
          voice3: List.unmodifiable(m.voice3.map(copy)),
          voice4: List.unmodifiable(m.voice4.map(copy)),
          tuplets: List.unmodifiable(m.tuplets.where((t) => t.voice >= 2)),
        ),
    ];
    return _PreservedVoices(
      List.unmodifiable(bars),
      List.unmodifiable(ids),
      List.unmodifiable(marks),
      WrittenRhythm(score, barLimit: last + 1),
    );
  }

  List<Measure> merge(List<Measure> edited) {
    if (bars.isEmpty) return edited;
    final result = List.of(edited);
    for (final (index, saved) in bars.indexed) {
      if (index >= edited.length) {
        // The editable material can end before the other voices do.
        result.add(saved);
      } else if (saved.voice3.isNotEmpty || saved.voice4.isNotEmpty) {
        final current = edited[index];
        result[index] = current.copyWith(
          voice3: saved.voice3,
          voice4: saved.voice4,
          tuplets: [...current.tuplets, ...saved.tuplets],
        );
      }
    }
    return result;
  }
}
