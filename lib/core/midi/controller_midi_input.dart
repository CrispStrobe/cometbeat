import 'dart:async';

import 'package:comet_beat/core/midi/midi_input.dart';
import 'package:flutter/foundation.dart';

typedef MidiController = ({String id, String name, bool connected});
typedef MidiControllerPacket = ({String id, List<int> bytes});

abstract interface class MidiControllerBackend {
  Stream<void> get changes;
  Stream<MidiControllerPacket> get packets;
  Future<List<MidiController>> scan();
  Future<void> connect(String id);
  Future<void> disconnect(String id);
  Future<void> dispose();
}

/// One selected controller. Keep its ID while it is unplugged so the same
/// port can reconnect without falling through to a different device.
class ControllerMidiInput extends ChangeNotifier implements MidiInput {
  ControllerMidiInput(this._backend) {
    _changes = _backend.changes.listen(
      (_) => unawaited(refresh()),
      onError: _streamError,
    );
    _packets = _backend.packets.listen(_receive, onError: _streamError);
  }

  final MidiControllerBackend _backend;
  final _messages = StreamController<MidiMessage>.broadcast(sync: true);
  final _held = <(int, int)>{};
  late final StreamSubscription<void> _changes;
  late final StreamSubscription<MidiControllerPacket> _packets;
  Future<void> _pending = Future.value();
  List<MidiController> _controllers = [];
  List<MidiController> get controllers => List.unmodifiable(_controllers);
  String? _selected;
  String? get selected => _selected;
  String? _connected;
  bool _closed = false;
  bool _active = false;
  bool failed = false;
  bool busy = false;

  @override
  List<String> get devices => [for (final device in _controllers) device.name];
  @override
  bool get isAvailable => _connected != null;
  @override
  Stream<MidiMessage> get messages => _messages.stream;

  void setActive(bool value) {
    _active = value;
    if (!value) _release();
  }

  Future<void> refresh() => _enqueue(_refresh);

  Future<void> select(String? id) => _enqueue(() async {
        if (_selected != id) {
          _selected = id;
          await _disconnect();
        }
        await _refresh();
      });

  Future<void> _enqueue(Future<void> Function() update) {
    return _pending = _pending.then((_) async {
      if (_closed) return;
      busy = true;
      failed = false;
      notifyListeners();
      try {
        await update();
      } catch (error) {
        failed = true;
        debugPrint('MIDI controller: $error');
      } finally {
        busy = false;
        if (!_closed) notifyListeners();
      }
    });
  }

  Future<void> _refresh() async {
    _controllers = await _backend.scan();
    if (_closed) return;
    final device = _controllers.where((d) => d.id == _selected).firstOrNull;
    if (_connected != null && device?.connected != true) {
      await _disconnect();
    }
    if (!_closed && _connected == null && device != null) {
      await _backend.connect(device.id);
      if (_closed) {
        await _backend.disconnect(device.id);
      } else {
        _connected = device.id;
      }
    }
  }

  Future<void> _disconnect() async {
    final id = _connected;
    _connected = null;
    _release();
    if (id != null) await _backend.disconnect(id);
  }

  void _streamError(Object error) {
    if (_closed) return;
    failed = true;
    debugPrint('MIDI controller stream: $error');
    _release();
    notifyListeners();
  }

  void _receive(MidiControllerPacket packet) {
    if (!_active || _closed || _connected != packet.id) return;
    if (packet.bytes.length != 3 || packet.bytes.skip(1).any((b) => b >= 128)) {
      return;
    }
    final message = MidiMessage.fromBytes(packet.bytes);
    if (message == null) return;
    final note = (message.channel, message.note);
    if (message.isNoteOn) _held.add(note);
    if (message.isNoteOff && !_held.remove(note)) return;
    _messages.add(message);
    if (message.kind == MidiMessageKind.controlChange &&
        (message.data1 == 120 || message.data1 == 123)) {
      _release(channel: message.channel);
    }
  }

  void _release({int? channel}) {
    final notes = _held.where((note) => channel == null || note.$1 == channel);
    for (final key in notes.toList()) {
      _held.remove(key);
      _messages.add(
        MidiMessage(
          kind: MidiMessageKind.noteOff,
          channel: key.$1,
          data1: key.$2,
        ),
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    super.dispose();
    try {
      // Release the open port even if device discovery is still pending.
      await _disconnect();
    } catch (error) {
      debugPrint('MIDI controller disconnect: $error');
    } finally {
      await _changes.cancel();
      await _packets.cancel();
      await _messages.close();
      await _pending;
      await _backend.dispose();
    }
  }
}
