import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:comet_beat/core/notation/written_rhythm.dart';
import 'package:comet_beat/core/project/project_codec.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/features/workshop/model/score_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter/foundation.dart' show listEquals;

/// Check the exact payload a project will save before replacing a track.
/// A failed comparison or an unreadable payload leaves the editor free to
/// export the work separately. Two-voice scores keep their normal edit path.
bool canUpdateScoreTrack(
  MultiPartScore original,
  MultiPartScore edited, {
  bool allowRepitch = true,
}) {
  if (!hasExtraWorkshopVoices(original.parts)) {
    return !hasExtraWorkshopVoices(edited.parts);
  }
  try {
    if (!_matches(original, edited, allowRepitch: allowRepitch)) return false;
    final codec = projectDocumentCodecFor(AppMode.score);
    if (codec == null) return false;
    final encoded = codec.encode(edited);
    if (encoded == null) return false;
    final saved = codec.decode(encoded);
    return saved is MultiPartScore &&
        _matches(edited, saved, allowRepitch: false);
  } catch (_) {
    // Unknown codec, malformed notation or a dangling anchor.
    return false;
  }
}

bool _matches(
  MultiPartScore before,
  MultiPartScore after, {
  required bool allowRepitch,
}) {
  if (before.parts.length != after.parts.length) return false;
  for (final (index, part) in before.parts.indexed) {
    final other = after.parts[index];
    if (WrittenRhythm(part).firstChangedBar(other) != null ||
        !_keepsMetadata(part.metadata, other.metadata)) {
      return false;
    }
  }
  MultiPartScore normalize(MultiPartScore score) => mapScoreParts(
        score,
        (_, part) => _comparable(part, allowRepitch),
        explicitBarlines: true,
      );
  final a = normalize(before);
  final b = normalize(after);
  if (a != b) return false;
  // The pinned Score equality omits tab barres.
  return a.parts.indexed.every(
    (entry) => listEquals(entry.$2.tabBarres, b.parts[entry.$1].tabBarres),
  );
}

/// MusicXML supplies default part names and can repeat a shared header
/// on staves with no header. Only fill missing text fields. In particular,
/// a saved file must retain explicit credits, instrument settings and the
/// unaligned verse text that ScoreMetadata equality omits.
bool _keepsMetadata(ScoreMetadata source, ScoreMetadata saved) {
  final withDefaults = source.copyWith(
    title: source.title ?? saved.title,
    subtitle: source.subtitle ?? saved.subtitle,
    arranger: source.arranger ?? saved.arranger,
    composer: source.composer ?? saved.composer,
    lyricist: source.lyricist ?? saved.lyricist,
    copyright: source.copyright ?? saved.copyright,
    instrument: source.instrument ?? saved.instrument,
  );
  return withDefaults == saved && listEquals(source.words, saved.words);
}

/// Import and MusicXML assign fresh IDs. Compare attached markings by
/// bar, voice and event instead. Only pitches in editable voices may
/// change. Opening a track and decoding a save also check those pitches.
Score _comparable(Score score, bool allowRepitch) {
  final anchors = <String, String>{};
  List<MusicElement> voice(int bar, int v) {
    final out = <MusicElement>[];
    for (final (i, element) in score.measures[bar].voiceAt(v).indexed) {
      final key = '$bar/$v/$i';
      final id = element.id;
      if (id != null) {
        if (anchors.containsKey(id)) {
          throw const FormatException('Duplicate ID');
        }
        anchors[id] = key;
      }
      out.add(
        switch (element) {
          NoteElement() when allowRepitch && v < 2 => element.copyWith(
              id: key,
              pitches: List.filled(element.pitches.length, const Pitch(Step.c)),
            ),
          NoteElement() => element.copyWith(id: key),
          RestElement() =>
            RestElement(element.duration, id: key, hidden: element.hidden),
        },
      );
    }
    return out;
  }

  final bars = [
    for (final (i, bar) in score.measures.indexed)
      bar.copyWith(
        number: i + 1,
        elements: voice(i, 0),
        voice2: voice(i, 1),
        voice3: voice(i, 2),
        voice4: voice(i, 3),
      ),
  ];
  return reanchorScore(score, bars, (id) => anchors[id]!).copyWith(
    timeSignature: score.timeSignature ?? TimeSignature.fourFour,
    // Checked separately by _keepsMetadata.
    metadata: const ScoreMetadata(),
  );
}
