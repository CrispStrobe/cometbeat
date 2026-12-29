// The import pipeline: LibraryItem → license gate → fetch → decode to MusicXML
// → ImportedSong (with provenance). Kept free of Flutter/network specifics
// (the source + http are injected) so the whole path is unit-testable with a
// fake source.

import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:comet_beat/features/games/songs/imported_song.dart';
import 'package:comet_beat/features/library/content_source.dart';
import 'package:comet_beat/features/library/license_policy.dart';
import 'package:comet_beat/features/library/teaching_scores.dart';

export 'package:comet_beat/core/notation/music_file.dart' show bytesToMusicXml;

/// Runs one [item] through the pipeline and returns an [ImportedSong] ready for
/// `UserSongsService.addSong`. Throws [LicenseBlocked] if the item isn't
/// permissively licensed (before any download), or a [FormatException] if the
/// bytes don't decode/parse.
///
/// [idSuffix] disambiguates the stored id (e.g. a timestamp) — passed in so the
/// function stays pure/deterministic for tests.
Future<ImportedSong> importLibraryItem(
  LibraryItem item,
  ContentSource source, {
  LicensePolicy policy = const LicensePolicy(),
  String idSuffix = '',
}) async {
  policy.gate(item); // throws before we fetch anything non-permissive
  final bytes = await source.fetch(item);
  final xml = bytesToMusicXml(item.format, bytes);
  final score = readMusicXmlParts(xml);
  final embedded = musicXmlCredits(score);
  final credits = catalogScoreCredits(item, embedded, score.parts.length);
  return ImportedSong(
    id: 'lib_${item.sourceId}_${item.id}$idSuffix',
    title: item.title,
    musicXml: xml,
    attribution: [
      policy.attributionFor(item),
      for (final work in credits.all.skip(1)) work.creditLine,
    ].join('\n'),
    credits: credits,
    sourceUrl: item.sourceUrl,
  );
}
