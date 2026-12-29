import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/notation/multi_part_export.dart'
    show multiTrackMidiToMultiPart;
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

/// The Song Book, Workshop, music picker and CLI share these readers.
const musicFileExtensions = [
  'musicxml', 'xml', 'mxl',
  'abc', 'mei', 'krn', 'kern',
  'mid', 'midi',
  'mscx', 'mscz',
  'gp', 'gpx', 'gpif', 'gp3', 'gp4', 'gp5',
  'gabc', 'ly', 'lily', 'lilypond',
  'json', // MusicRender
];

/// Text scores are normally UTF-8. Some publishers use UTF-16 with a
/// byte-order mark. Read relative to the view, including unaligned slices.
String decodeMusicText(Uint8List bytes) {
  if (bytes.length < 2) return utf8.decode(bytes);
  final data = ByteData.sublistView(bytes);
  final endian = switch (data.getUint16(0)) {
    0xfffe => Endian.little,
    0xfeff => Endian.big,
    _ => null,
  };
  if (endian == null) return utf8.decode(bytes);
  if (bytes.length.isOdd) {
    throw const FormatException('Truncated UTF-16 music file');
  }
  final codes = Uint16List(bytes.length ~/ 2 - 1);
  for (var i = 0; i < codes.length; i++) {
    codes[i] = data.getUint16(2 + 2 * i, endian);
  }
  return String.fromCharCodes(codes);
}

/// Use the multipart readers even when a caller initially displays one staff.
MultiPartScore decodeMusicFile(String fileName, Uint8List bytes) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  String text() => decodeMusicText(bytes);
  return switch (ext) {
    'musicxml' || 'xml' => readMusicXmlParts(text()),
    'mxl' => readMusicXmlParts(readMusicXmlFromMxl(bytes)),
    'abc' => multiPartScoreFromAbc(text()),
    'mei' => multiPartScoreFromMei(text()),
    'krn' || 'kern' => multiPartScoreFromKern(text()),
    'mid' || 'midi' => multiTrackMidiToMultiPart(bytes),
    'mscx' => multiPartScoreFromMscx(text()),
    'mscz' => multiPartScoreFromMscx(readMscxFromMscz(bytes)),
    'gp' => _readGpif(readGpifFromGp(bytes)),
    'gpx' => _readGpif(readGpifFromGpx(bytes)),
    'gpif' => _readGpif(text()),
    'gp3' || 'gp4' || 'gp5' => gpToMultiPart(bytes),
    'ly' || 'lily' || 'lilypond' => multiPartFromLilyPond(text()),
    'gabc' =>
      MultiPartScore.fromStaffSystem(StaffSystem([scoreFromGabc(text())])),
    'json' => multiPartScoreFromMusicRender(text()),
    _ => throw FormatException('Unsupported music format: .$ext'),
  };
}

// The core reader exposes track names separately from the parsed staves.
// Attach them here so the editor, CLI part selector and re-export agree.
MultiPartScore _readGpif(String xml) {
  final score = multiPartScoreFromGpif(xml);
  final names = gpifTrackNames(xml);
  return mapScoreParts(score, (index, part) {
    if (index >= names.length) return part;
    final name = names[index].trim();
    if (name.isEmpty || name == part.metadata.instrument) return part;
    return part.copyWith(metadata: part.metadata.copyWith(instrument: name));
  });
}

/// Store XML sources verbatim, including fields that a writer might omit.
String bytesToMusicXml(String format, Uint8List bytes) =>
    switch (format.toLowerCase()) {
      'mxl' => readMusicXmlFromMxl(bytes),
      'musicxml' || 'xml' => decodeMusicText(bytes),
      _ => multiPartToMusicXml(decodeMusicFile('score.$format', bytes)),
    };
