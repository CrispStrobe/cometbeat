import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/notation/music_file.dart'
    show musicFileExtensions;
import 'package:comet_beat/features/library/content_source.dart';
import 'package:comet_beat/features/library/license_policy.dart';

/// The teaching browser uses the published score collection. A local file
/// never becomes a catalog candidate through its embedded credits.
bool isTeachingScore(LibraryItem item) =>
    item.collection == 'score' &&
    item.title.trim().isNotEmpty &&
    musicFileExtensions.contains(item.format.toLowerCase()) &&
    _eligible(item.declaredLicense, item.composer);

bool _eligible(String license, String? creator) {
  final kind = const LicensePolicy().classify(license);
  return kind.isUnconditional ||
      kind == LicenseKind.ccBy && (creator?.trim().isNotEmpty ?? false);
}

/// A catalog declaration supplements, and cannot replace, the credits in
/// the downloaded document. Keep distinct credit assignments for each part.
ScoreCredits catalogScoreCredits(
  LibraryItem item,
  ScoreCredits embedded,
  int partCount, {
  bool teachingOnly = false,
}) {
  if (partCount < 1) throw const FormatException('No parts in catalog score');
  if (teachingOnly &&
      (!isTeachingScore(item) ||
          embedded.all.any((w) => !_eligible(w.license, w.creator)))) {
    throw const FormatException('Ineligible teaching score');
  }
  if (item.declaredLicense.trim().isEmpty) return embedded;
  final work = LicensedWork.fromLibraryItem(item);
  if (embedded.all.isEmpty) return ScoreCredits.shared([work]);
  return ScoreCredits.byPart([
    for (var i = 0; i < partCount; i++)
      [work, ...embedded.forPart(i, partCount)],
  ]);
}
