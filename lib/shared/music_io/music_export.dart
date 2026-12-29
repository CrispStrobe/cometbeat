// lib/shared/music_io/music_export.dart
//
// A reusable "export this music to any format" bottom sheet. Any screen that
// holds a MultiPartScore (Song Book, trackers, Loop Mixer, …) can offer the
// whole library's writers from one place instead of copy-pasting per screen.
//
// Every format here keeps every part — MusicXML/.mxl/ABC/MEI/MuseScore/kern/
// LilyPond/MIDI/module are multi-voice, Braille is written section-by-section
// (each part labelled), and PDF engraves one system per line with all staves.

import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/music_io/file_delivery.dart';
import 'package:comet_beat/shared/music_io/license_gate.dart';
import 'package:comet_beat/shared/music_io/score_export.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter/material.dart';

const _kFormats = [
  ExportFormat.musicxml,
  ExportFormat.mxl,
  ExportFormat.abc,
  ExportFormat.mid,
  ExportFormat.module,
  ExportFormat.mei,
  ExportFormat.krn,
  ExportFormat.ly,
  ExportFormat.brf,
  ExportFormat.mscx,
  ExportFormat.mscz,
  ExportFormat.pdf,
];

/// Shows the export picker; on pick, builds the bytes and prompts for a save
/// location. [baseName] seeds the suggested filename (no extension).
Future<void> showMusicExportSheet(
  BuildContext context, {
  required MultiPartScore multiPart,
  required List<String> partNames,
  required String baseName,
  ScoreCredits credits = const ScoreCredits.empty(),
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  if (multiPart.parts.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.musicExportEmpty)));
    return;
  }
  final ScoreCredits sources;
  try {
    sources = credits.all.isEmpty ? musicXmlCredits(multiPart) : credits;
  } on FormatException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.musicExportFailed)));
    return;
  }
  // Null exports the whole score; an index exports that instrument's part
  // alone, its silent stretches drawn as multi-bar rests as a player's part
  // prints them.
  int? part;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: StatefulBuilder(
          builder: (ctx, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.musicExportTitle,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              if (multiPart.parts.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.musicExportPart,
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.musicExportAllParts),
                      selected: part == null,
                      onSelected: (_) => setSheetState(() => part = null),
                    ),
                    for (var i = 0; i < multiPart.parts.length; i++)
                      ChoiceChip(
                        label: Text(_partName(partNames, i)),
                        selected: part == i,
                        onSelected: (_) => setSheetState(() => part = i),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in _kFormats)
                    ActionChip(
                      label: Text(f.label),
                      onPressed: () async {
                        final chosen = part;
                        final works = chosen == null
                            ? sources.all
                            : sources.forPart(chosen, multiPart.parts.length);
                        if (works.isNotEmpty) {
                          final confirmed = await confirmLicenseObligations(
                            ctx,
                            obligationsFor(works),
                          );
                          if (!confirmed || !ctx.mounted || !context.mounted) {
                            return;
                          }
                        }
                        Navigator.of(ctx).pop();
                        await _exportAs(
                          context,
                          f,
                          chosen == null
                              ? multiPart
                              : partForExport(multiPart, chosen),
                          chosen == null
                              ? partNames
                              : [_partName(partNames, chosen)],
                          chosen == null
                              ? baseName
                              : '$baseName - ${_partName(partNames, chosen)}',
                          chosen == null ? sources : ScoreCredits.shared(works),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _partName(List<String> names, int i) =>
    i < names.length && names[i].trim().isNotEmpty
        ? names[i].trim()
        : 'Part ${i + 1}';

/// Part [index] of [multiPart] on its own, as an instrumental part prints:
/// runs of silent bars become multi-bar rests.
@visibleForTesting
MultiPartScore partForExport(MultiPartScore multiPart, int index) =>
    MultiPartScore([multiPart.parts[index].withMultiRests()]);

Future<void> _exportAs(
  BuildContext context,
  ExportFormat fmt,
  MultiPartScore mp,
  List<String> names,
  String baseName,
  ScoreCredits credits,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final anchor = exportShareAnchor(context);
    final bytes = await fmt.bytes(
      ScoreExport(
        score: mp.parts.first,
        ensemble: mp,
        names: names,
        credits: credits,
      ),
    );
    // deliverBytes picks the right channel per platform: a Save dialog on
    // desktop, the OS share sheet on mobile, a browser download on web.
    final result = await deliverBytes(
      bytes: bytes,
      suggestedName: '$baseName.${fmt.ext}',
      label: fmt.label,
      extension: fmt.ext,
      mimeType: fmt.mime,
      sharePositionOrigin: anchor,
      openInApps: true,
    );
    final message = switch (result.kind) {
      DeliveryKind.saved => l10n.workshopSavedTo(result.path ?? ''),
      DeliveryKind.shared || DeliveryKind.downloaded => l10n.musicExportShared,
      DeliveryKind.presented || DeliveryKind.cancelled => null,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  } catch (e, st) {
    debugPrint('[music-export] ${fmt.ext} failed: $e\n$st');
    messenger.showSnackBar(SnackBar(content: Text(l10n.musicExportFailed)));
  }
}
