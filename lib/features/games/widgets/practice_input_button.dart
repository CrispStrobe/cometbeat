import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart' show InputDevice;

/// The two practice screens share the selection, but own separate recorders.
/// Ask for devices only on tap. Keep the default available even on errors.
class PracticeInputButton extends StatelessWidget {
  const PracticeInputButton({
    super.key,
    required this.enabled,
    required this.listInputs,
  });

  final bool enabled;
  final Future<List<InputDevice>> Function() listInputs;

  Future<void> _choose(BuildContext context) async {
    final settings = context.read<SettingsService>();
    final l = AppLocalizations.of(context)!;
    late final inputs = listInputs();
    await showDialog<void>(
      context: context,
      builder: (dialog) {
        Widget option(InputDevice? device, String name) {
          final selected = device?.id == settings.practiceInput?.id;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            selected: selected,
            leading: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
            ),
            title: Text(name),
            onTap: () {
              settings.practiceInput = device;
              Navigator.pop(dialog);
            },
          );
        }

        return AlertDialog(
          scrollable: true,
          title: Text(l.micInput),
          content: SizedBox(
            width: 340,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.micInputHint),
                option(null, l.systemDefault),
                FutureBuilder<List<InputDevice>>(
                  future: inputs,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      final error = snapshot.error;
                      return Text(
                        error is PitchCaptureException &&
                                error.reason ==
                                    PitchCaptureError.permissionDenied
                            ? l.micPermissionDenied
                            : l.micInputListFailed,
                      );
                    }
                    final devices = snapshot.data;
                    if (devices == null) return const LinearProgressIndicator();
                    if (devices.isEmpty) return Text(l.micInputDefaultOnly);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (index, device) in devices.indexed)
                          option(
                            device,
                            device.label.trim().isEmpty
                                ? '${l.micInput} ${index + 1}'
                                : device.label,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final label = context.select<SettingsService, String?>(
      (settings) => settings.practiceInput?.label,
    );
    return TextButton.icon(
      onPressed: enabled ? () => _choose(context) : null,
      icon: const Icon(Icons.settings_voice_outlined),
      label: Text(
        label == null
            ? l.micInput
            : '${l.micInput} · ${label.isEmpty ? '✓' : label}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
