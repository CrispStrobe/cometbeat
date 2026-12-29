import 'package:comet_beat/core/midi/controller_midi_input.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart' as midi;

MidiControllerBackend createMidiControllerBackend() => _NativeMidi();

class _NativeMidi implements MidiControllerBackend {
  final _command = midi.MidiCommand();
  final _devices = <String, midi.MidiDevice>{};
  final _connections = <String, midi.MidiDevice>{};

  @override
  Stream<void> get changes =>
      _command.onMidiSetupChanged?.map((_) {}) ?? const Stream.empty();

  @override
  Stream<MidiControllerPacket> get packets =>
      _command.onMidiDataReceived?.map(
        (event) => (
          id: event.device.id,
          bytes: event.message.generateData(),
        ),
      ) ??
      const Stream.empty();

  @override
  Future<List<MidiController>> scan() async {
    final devices = await _command.devices ?? [];
    _devices
      ..clear()
      ..addEntries(
        devices.where((device) {
          // ALSA and WinMM name ports from the host's perspective.
          return switch (defaultTargetPlatform) {
            TargetPlatform.linux ||
            TargetPlatform.windows =>
              device.inputPorts.isNotEmpty,
            _ => device.outputPorts.isNotEmpty,
          };
        }).map(
          (device) => MapEntry(device.id, device),
        ),
      );
    return [
      for (final device in _devices.values)
        (id: device.id, name: device.name, connected: device.connected),
    ];
  }

  @override
  Future<void> connect(String id) async {
    final device = _devices[id]!;
    if (!device.connected) {
      await _command.connectToDevice(
        device,
        awaitConnectionTimeout: const Duration(seconds: 5),
      );
    }
    _connections[id] = device;
  }

  @override
  Future<void> disconnect(String id) async {
    final device = _connections.remove(id);
    if (device != null) _command.disconnectDevice(device);
  }

  @override
  Future<void> dispose() async {}
}
