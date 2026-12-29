import 'dart:async';

import 'package:comet_beat/core/midi/controller_midi_input.dart';
import 'package:comet_beat/core/midi/midi_controller_native.dart'
    if (dart.library.js_interop) 'package:comet_beat/core/midi/midi_controller_web.dart';
import 'package:comet_beat/core/midi/midi_input.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Owns the selected controller for an editor route and releases held notes
/// when that route is covered by another screen or a dialog.
class MidiInputButton extends StatefulWidget {
  const MidiInputButton({
    super.key,
    required this.onMessage,
    this.backendFactory,
  });

  final ValueChanged<MidiMessage> onMessage;
  final MidiControllerBackend Function()? backendFactory;

  @override
  State<MidiInputButton> createState() => _MidiInputButtonState();
}

class _MidiInputButtonState extends State<MidiInputButton> {
  ControllerMidiInput? _controller;
  StreamSubscription<MidiMessage>? _subscription;
  ModalRoute<dynamic>? _route;

  bool get _isCurrent => _route?.isCurrent ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    final controller = _controller;
    if (controller != null) {
      // A synthesized release can write a key-off into a Tracker pattern.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.setActive(_isCurrent);
      });
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    final controller = _controller;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.piano_outlined),
        tooltip: AppLocalizations.of(context)!.trackerMidiInput,
        onPressed: _showControllers,
      );

  Future<void> _showControllers() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = _controller ??= ControllerMidiInput(
      (widget.backendFactory ?? createMidiControllerBackend)(),
    );
    _subscription ??= controller.messages.listen((message) {
      if (mounted && (_isCurrent || message.isNoteOff)) {
        widget.onMessage(message);
      }
    });
    unawaited(controller.refresh());
    await showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => AlertDialog(
          title: Text(l10n.trackerMidiInput),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (controller.busy) const LinearProgressIndicator(),
                  if (controller.failed)
                    Text(l10n.trackerMidiUnavailable)
                  else if (!controller.busy && controller.controllers.isEmpty)
                    Text(l10n.trackerMidiEmpty),
                  for (final device in controller.controllers)
                    ListTile(
                      title: Text(device.name),
                      selected: controller.selected == device.id,
                      trailing: controller.selected == device.id &&
                              controller.isAvailable
                          ? const Icon(Icons.check)
                          : null,
                      onTap: controller.busy
                          ? null
                          : () => unawaited(controller.select(device.id)),
                    ),
                  if (controller.selected != null &&
                      !controller.isAvailable &&
                      !controller.busy &&
                      !controller.failed)
                    Text(l10n.trackerMidiWaiting),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: controller.busy || controller.selected == null
                  ? null
                  : () => unawaited(controller.select(null)),
              child: Text(l10n.trackerMidiDisconnect),
            ),
            TextButton(
              onPressed: controller.busy
                  ? null
                  : () => unawaited(controller.refresh()),
              child: Text(l10n.trackerMidiRefresh),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.trackerClose),
            ),
          ],
        ),
      ),
    );
  }
}
