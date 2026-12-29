import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/mod/module_convert.dart'
    show convertToMod;
import 'package:comet_beat/core/audio/mod/module_notation.dart'
    show multiPartToModuleDoc;
import 'package:comet_beat/core/licensing/license_obligations.dart'
    show ScoreCredits;
import 'package:comet_beat/core/notation/multi_part_export.dart'
    show ensembleToKern, multiPartToAbc, multiPartToMidi;
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/features/games/composition/tab_gp_plan.dart'
    show gpFretPlanFor;
import 'package:comet_beat/features/workshop/export/score_pdf.dart'
    show exportMultiPartToPdf, exportScoreToPdf;
import 'package:crisp_notation/crisp_notation.dart';

/// Both pickers render from this immutable snapshot. Generic exports always
/// supply an ensemble, even when the user selected just one instrument.
class ScoreExport {
  const ScoreExport({
    required this.score,
    required this.names,
    this.ensemble,
    this.credits = const ScoreCredits.empty(),
    this.title,
    this.composer,
    this.lyricist,
    this.grand,
    this.staffSpace = 13,
    this.theme = CrispNotationTheme.standard,
  });
  final Score score;
  final MultiPartScore? ensemble;
  final ScoreCredits credits;
  final List<String> names;
  final String? title;
  final String? composer;
  final String? lyricist;
  final GrandStaff? grand;
  final double staffSpace;
  final CrispNotationTheme theme;

  String musicXml() => creditedMusicXml(
        score: score,
        credits: credits,
        names: names,
        ensemble: ensemble,
        title: title,
      );
}

enum ExportFormat {
  musicxml('MusicXML', 'musicxml', 'application/vnd.recordare.musicxml+xml'),
  mxl(
    'MusicXML (compressed)',
    'mxl',
    'application/vnd.recordare.musicxml',
    binary: true,
  ),
  mid('MIDI', 'mid', 'audio/midi', binary: true),
  abc('ABC', 'abc', 'text/vnd.abc'),
  mei('MEI', 'mei', 'application/mei+xml'),
  krn('Humdrum **kern', 'krn', 'application/x-humdrum'),
  mscx('MuseScore', 'mscx', 'application/x-musescore'),
  mscz('MuseScore (.mscz)', 'mscz', 'application/x-musescore', binary: true),
  gp('GP tab (.gp)', 'gp', 'application/x-guitar-pro', binary: true),
  ly('LilyPond', 'ly', 'application/x-lilypond'),
  brf('Braille music', 'brf', 'text/plain'),
  svg('SVG (vector)', 'svg', 'image/svg+xml', multiPart: false),
  png('PNG (image)', 'png', 'image/png', binary: true, multiPart: false),
  pdf('PDF (print)', 'pdf', 'application/pdf', binary: true),
  landscapePdf(
    'PDF (print, landscape)',
    'pdf',
    'application/pdf',
    binary: true,
    landscape: true,
  ),
  module('Module (.mod)', 'mod', 'application/octet-stream', binary: true);

  const ExportFormat(
    this.label,
    this.ext,
    this.mime, {
    this.binary = false,
    this.multiPart = true,
    this.landscape = false,
  });
  final String label;
  final String ext;
  final String mime;
  final bool binary;
  final bool multiPart;
  final bool landscape;

  Future<Uint8List> bytes(ScoreExport input) async {
    final (data, text) = await render(input);
    return data ?? Uint8List.fromList(utf8.encode(text!));
  }

  Future<(Uint8List?, String?)> render(ScoreExport input) async {
    final score = input.score;
    final mp = input.ensemble;
    final names = input.names;
    final grand = input.grand;
    switch (this) {
      case musicxml:
        return (null, input.musicXml());
      case mxl:
        return (writeMusicXmlToMxl(input.musicXml()), null);
      case mid:
        return (mp == null ? scoreToMidi(score) : multiPartToMidi(mp), null);
      case module:
        return (
          convertToMod(
            multiPartToModuleDoc(
              mp ?? MultiPartScore([score]),
              title: 'SONG',
            ),
          ),
          null
        );
      case abc:
        return (
          null,
          mp == null ? scoreToAbc(score) : multiPartToAbc(mp, partNames: names)
        );
      case mei:
        return (
          null,
          mp == null ? scoreToMei(score) : multiPartToMei(mp, partNames: names)
        );
      case krn:
        return (
          null,
          mp == null ? scoreToKern(score) : ensembleToKern(mp, partNames: names)
        );
      case mscx:
      case mscz:
        final xml = mp == null
            ? scoreToMscx(score)
            : multiPartToMscx(mp, partNames: names);
        return this == mscz ? (writeMsczFromMscx(xml), null) : (null, xml);
      case ly:
        return (
          null,
          mp == null
              ? scoreToLilyPond(score)
              : multiPartToLilyPond(mp, partNames: names)
        );
      case brf:
        return (
          null,
          mp == null
              ? scoreToBraille(score)
              : multiPartToBraille(mp, partNames: names)
        );
      case gp:
        final tuning = Tuning.standardGuitar;
        final gpif = mp == null
            ? scoreToGpif(
                score,
                tuning: tuning,
                frettings: gpFretPlanFor(score, tuning),
              )
            : multiPartToGpif(
                mp,
                tunings: [for (final _ in mp.parts) tuning],
                names: names,
                frettings: [
                  for (final p in mp.parts) gpFretPlanFor(p, tuning),
                ],
              );
        return (writeGpFromGpif(gpif), null);
      case svg:
        return (
          null,
          grand == null
              ? await exportScoreToSvg(
                  score,
                  theme: input.theme,
                  staffSpace: input.staffSpace,
                )
              : await exportGrandStaffToSvg(
                  grand,
                  theme: input.theme,
                  staffSpace: input.staffSpace,
                )
        );
      case png:
        return (
          grand == null
              ? await exportScoreToPng(
                  score,
                  theme: input.theme,
                  staffSpace: input.staffSpace,
                )
              : await exportGrandStaffToPng(
                  grand,
                  theme: input.theme,
                  staffSpace: input.staffSpace,
                ),
          null
        );
      case pdf:
      case landscapePdf:
        return (
          await (mp == null
              ? exportScoreToPdf(
                  score,
                  title: input.title,
                  composer: input.composer,
                  lyricist: input.lyricist,
                  theme: input.theme,
                  landscape: landscape,
                  balanceSystems: true,
                )
              : exportMultiPartToPdf(
                  mp,
                  title: input.title,
                  composer: input.composer,
                  lyricist: input.lyricist,
                  theme: input.theme,
                  landscape: landscape,
                )),
          null
        );
    }
  }
}

const kExportFormats = [
  ExportFormat.musicxml,
  ExportFormat.mxl,
  ExportFormat.mid,
  ExportFormat.abc,
  ExportFormat.mei,
  ExportFormat.krn,
  ExportFormat.mscx,
  ExportFormat.mscz,
  ExportFormat.gp,
  ExportFormat.ly,
  ExportFormat.brf,
  ExportFormat.svg,
  ExportFormat.png,
  ExportFormat.pdf,
  ExportFormat.landscapePdf,
];
