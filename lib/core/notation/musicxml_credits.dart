import 'dart:convert';

import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

const _creditsKey = 'cometbeat.credits.v1';
const _noticeKey = 'cometbeat.attribution';

/// The first part carries the document's table. MusicXML can combine a braced
/// pair into one instrument and only writes the upper staff's metadata.
Score _writeCredits(Score score, ScoreCredits credits) {
  final metadata = score.metadata;
  if (credits.all.isEmpty && !metadata.extras.containsKey(_creditsKey)) {
    return score;
  }
  final extras = Map.of(metadata.extras)
    ..remove(_creditsKey)
    ..remove(_noticeKey);
  if (credits.all.isNotEmpty) {
    extras[_creditsKey] = jsonEncode(credits.toJson());
    final obligations = obligationsFor(credits.all);
    extras[_noticeKey] = [
      if (obligations.requiresShareAlike) obligations.shareAlikeLicense!,
      for (final work in credits.all)
        [work.creditLine, if (work.url != null) work.url].join(' — '),
    ].join('\n');
  }
  return score.copyWith(metadata: metadata.copyWith(extras: extras));
}

/// MusicXML and MXL use this same payload. Keep unrelated metadata, including
/// the original copyright, intact. Never mutate the live editor document.
String creditedMusicXml({
  required Score score,
  required ScoreCredits credits,
  required List<String> names,
  MultiPartScore? ensemble,
  String? title,
}) {
  if (ensemble == null) {
    return scoreToMusicXml(
      _writeCredits(score, credits),
      partName: title?.trim().isNotEmpty == true ? title!.trim() : 'Music',
    );
  }
  final output = mapScoreParts(
    ensemble,
    (i, part) => _writeCredits(
      part,
      i == 0 ? credits : const ScoreCredits.empty(),
    ),
  );
  return multiPartToMusicXml(output, partNames: names);
}

/// Recover the complete table or reject a damaged CometBeat attachment.
/// Assignment errors use ScoreCredits' conservative shared-credit fallback.
/// Ordinary third-party files have no such field and import as before.
ScoreCredits musicXmlCredits(MultiPartScore score) {
  if (score.parts.isEmpty) return const ScoreCredits.empty();
  final payload = score.parts.first.metadata.extras[_creditsKey];
  if (payload == null) return const ScoreCredits.empty();
  final raw = jsonDecode(payload);
  const invalid = FormatException('Invalid CometBeat score credits');
  if (raw is! Map<String, dynamic>) throw invalid;
  final extra = raw['additionalCredits'];
  if (extra != null && extra is! List) throw invalid;
  for (final row in [raw['provenance'], if (extra is List) ...extra]) {
    if (LicensedWork.tryFromJson(row) == null) throw invalid;
  }
  final credits = ScoreCredits.fromJson(raw);
  return ScoreCredits.byPart([
    for (var i = 0; i < score.parts.length; i++)
      credits.forPart(i, score.parts.length),
  ]);
}

/// The editable document tracks credits separately. Discard its old export
/// table so removed parts cannot leak their credits into future exports.
ScoreMetadata withoutMusicXmlCredits(ScoreMetadata metadata) {
  if (!metadata.extras.containsKey(_creditsKey)) return metadata;
  return metadata.copyWith(
    extras: Map.of(metadata.extras)
      ..remove(_creditsKey)
      ..remove(_noticeKey),
  );
}
