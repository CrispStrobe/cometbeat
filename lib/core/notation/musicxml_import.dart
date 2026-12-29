import 'package:crisp_notation_core/crisp_notation_core.dart';

/// The reader marks an implicit opening measure as a pickup, but only
/// supplies an explicit length for certain bar rests. Playback also needs
/// the sounding length of a pickup made of notes, including tuplets.
Fraction? pickupDuration(Measure bar) {
  if (!bar.pickup) return null;
  if (bar.actualDuration != null) return bar.actualDuration;

  var longest = Fraction.zero;
  for (var voice = 0; voice < 4; voice++) {
    final elements = bar.voiceAt(voice);
    // A whole-bar rest in one voice follows the length of the other voices.
    if (elements.length == 1 &&
        elements.single is RestElement &&
        elements.single.duration == const NoteDuration(DurationBase.whole)) {
      continue;
    }
    var length = Fraction.zero;
    for (var i = 0; i < elements.length; i++) {
      length = length + bar.effectiveDurationAt(i, voice: voice);
    }
    if (length > longest) longest = length;
  }
  return longest == Fraction.zero ? null : longest;
}

Score _withPickup(Score score) {
  if (score.measures.isEmpty) return score;
  final first = score.measures.first;
  if (!first.pickup || first.actualDuration != null) return score;
  final length = pickupDuration(first);
  if (length == null) return score;
  return score.copyWith(
    measures: [
      first.copyWith(actualDuration: length),
      ...score.measures.skip(1),
    ],
  );
}

Score readMusicXmlScore(String xml) => _withPickup(scoreFromMusicXml(xml));

MultiPartScore readMusicXmlParts(String xml) {
  final score = multiPartScoreFromMusicXml(xml);
  if (!score.parts
      .any((p) => p.measures.isNotEmpty && p.measures.first.pickup)) {
    return score;
  }
  return mapScoreParts(score, (_, part) => _withPickup(part));
}

/// Keep the original layout when changing a part's metadata or pickup.
/// MusicXML can spell an implicit full-width barline as an explicit group.
/// Use [explicitBarlines] when comparing the layout after a round trip.
MultiPartScore mapScoreParts(
  MultiPartScore score,
  Score Function(int index, Score part) transform, {
  bool explicitBarlines = false,
}) {
  final parts = [
    for (final (index, part) in score.parts.indexed) transform(index, part),
  ];
  final groups =
      explicitBarlines ? score.effectiveBarlineGroups : score.barlineGroups;
  if (identical(groups, score.barlineGroups) &&
      parts.indexed.every((e) => identical(e.$2, score.parts[e.$1]))) {
    return score;
  }
  return MultiPartScore(
    parts,
    brackets: score.brackets,
    barlineGroups: groups,
    partialParts: score.partialParts,
    cutawayParts: score.cutawayParts,
    cueParts: score.cueParts,
    systemBreaks: score.systemBreaks,
    pageBreaks: score.pageBreaks,
    spacers: score.spacers,
    textFrames: score.textFrames,
    crossStaffChords: score.crossStaffChords,
  );
}
