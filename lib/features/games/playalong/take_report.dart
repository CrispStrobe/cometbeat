import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/play_along_take.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/note_reading/note_names.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/music_io/deliver_export.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Compare by position rather than pitch so repeated notes stay distinct.
class TakeReport extends StatelessWidget {
  const TakeReport({super.key, required this.current, this.previous});

  final PlayAlongTake current;
  final PlayAlongTake? previous;

  Future<void> _export(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    await deliverExport(
      ScaffoldMessenger.of(context),
      bytes: Uint8List.fromList(utf8.encode(current.csv(previous: previous))),
      suggestedName: 'play-along.csv',
      label: 'CSV',
      extension: 'csv',
      mimeType: 'text/csv',
      savedMessage: l.tabSavedTo,
      sharedMessage: l.musicExportShared,
      failedMessage: l.musicExportFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final naming = context.watch<SettingsService>().noteNaming;
    final text = Theme.of(context).textTheme;
    final old =
        previous != null && current.comparableTo(previous!) ? previous : null;

    Widget measurement(String label, NoteMeasurement note) {
      final signed = note.signedCents?.round();
      final value = signed == null
          ? l.takeUnmeasured
          : '${signed > 0 ? '+' : ''}$signed¢  ·  '
              '${l.takeAbsolute} ${note.absoluteCents!.round()}¢  ·  '
              '${l.takeMeasured} ${(note.coverage * 100).round()}%';
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text('$label   $value'),
      );
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          itemCount: current.notes.length + 1,
          separatorBuilder: (_, __) => const Divider(height: 24),
          itemBuilder: (_, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    children: [
                      Text(l.takeReport, style: text.titleLarge),
                      TextButton.icon(
                        onPressed: () => _export(context),
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(l.takeCsv),
                      ),
                    ],
                  ),
                  Text(
                    '${current.bpm} BPM  ·  A4 = ${current.a4} Hz  ·  ±${current.tolerance.round()}¢',
                  ),
                  const SizedBox(height: 8),
                  Text(l.takeLegend),
                  if (old == null)
                    Text(l.takeRepeatHint, style: text.bodySmall),
                ],
              );
            }
            final n = current.notes[index - 1];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$index  ·  ${spelledMidiNameWith(l, naming, n.midi)}',
                  style: text.titleMedium,
                ),
                measurement(l.takeCurrent, n),
                if (old != null)
                  measurement(l.takePrevious, old.notes[index - 1]),
              ],
            );
          },
        ),
      ),
    );
  }
}
