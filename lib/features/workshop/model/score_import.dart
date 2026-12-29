import 'dart:typed_data';

import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

// ---- File I/O (unified, multi-format) ------------------------------------

/// Every score file type the Workshop can open (one picker, auto-detected by
/// extension). All parsers are pure Dart (web-safe).
const workshopImportExtensions = musicFileExtensions;

/// Workshop can edit the first two voices. Count rests as well as notes
/// because removing a silent voice can change the length of a measure.
bool hasExtraWorkshopVoices(Iterable<Score> parts) => parts.any(
      (part) => part.measures.any(
        (bar) => bar.voice3.isNotEmpty || bar.voice4.isNotEmpty,
      ),
    );

/// Parses an opened file into a [Score] by its extension. Pure (given the raw
/// [bytes]) so it is unit-testable without a file picker. Throws a
/// [FormatException] on an unknown extension and rethrows any parser error.
Score importScore(String fileName, Uint8List bytes) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  String text() => decodeMusicText(bytes);
  return switch (ext) {
    'musicxml' || 'xml' => readMusicXmlScore(text()),
    'mxl' => readMusicXmlScore(readMusicXmlFromMxl(bytes)),
    'mid' || 'midi' => scoreFromMidi(bytes),
    'abc' => scoreFromAbc(text()),
    'mei' => scoreFromMei(text()),
    'krn' => scoreFromKern(text()),
    'mscx' => scoreFromMscx(text()),
    'mscz' => scoreFromMscx(readMscxFromMscz(bytes)),
    'ly' => scoreFromLilyPond(text()),
    _ => decodeMusicFile(fileName, bytes).parts.first,
  };
}

/// Keep all parts, including individual staves of an imported ensemble.
MultiPartScore importMultiPart(String fileName, Uint8List bytes) =>
    decodeMusicFile(fileName, bytes);

/// Parses pasted **bekern** ("basic extended kern") tokens — the flat text the
/// OMR model emits (`<s>`/`<t>`/`<b>` markers) — into a [MultiPartScore], one
/// part per spine. Pure (no picker), so it is unit-testable. Reuses
/// crisp_notation's pure-Dart `bekernToStaffSystem`; throws on malformed input.
MultiPartScore importBekern(String text) =>
    MultiPartScore.fromStaffSystem(bekernToStaffSystem(text.trim()));

/// Music typed or pasted as text, in whichever notation it is written —
/// what an older pupil types instead of clicking notes in:
///
/// - **ABC** — a tune with its `X:`/`K:` header, or just the notes
///   (`GABc|d2B2|`), read in C major 4/4;
/// - **note names** — crisp_notation's note string (`c4:q d4 e4:h | g4:w`);
/// - **LilyPond** — `{ c'4 d' e' }` or `\relative c' { … }`;
/// - **OMR tokens** — bekern, as the scanner emits them.
///
/// Pure, so it is unit-testable; throws a [FormatException] when the text is
/// none of these.
MultiPartScore importTypedMusic(String text) {
  final source = text.trim();
  if (source.isEmpty) throw const FormatException('Nothing typed');
  if (source.contains('**kern') || source.contains('<b>')) {
    return importBekern(source);
  }
  if (RegExp(r'^[XK]:', multiLine: true).hasMatch(source)) {
    return multiPartScoreFromAbc(source);
  }
  if (source.contains(r'\relative') ||
      source.contains(r'\new') ||
      source.startsWith('{')) {
    return multiPartFromLilyPond(source);
  }
  // The note string (its full grammar: ties, slurs, voices, directives) —
  // ABC notes like `GABc` are not valid there, so a failure falls through.
  try {
    return MultiPartScore([Score.simple(notes: source)]);
  } on FormatException {
    // Not the note string.
  } on ArgumentError {
    // Not the note string.
  }
  // Otherwise ABC notes without a header.
  return multiPartScoreFromAbc('X:1\nM:4/4\nL:1/8\nK:C\n$source\n');
}
