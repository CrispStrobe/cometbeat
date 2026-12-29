import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:comet_beat/core/midi/controller_midi_input.dart';
import 'package:web/web.dart' as web;

MidiControllerBackend createMidiControllerBackend() => _WebMidi();

class _WebMidi implements MidiControllerBackend {
  final _changes = StreamController<void>.broadcast();
  final _packets = StreamController<MidiControllerPacket>.broadcast();
  final _inputs = <String, web.MIDIInput>{};
  web.MIDIAccess? _access;
  web.MIDIInput? _connected;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Stream<MidiControllerPacket> get packets => _packets.stream;

  @override
  Future<List<MidiController>> scan() async {
    if (_access == null) {
      final navigator = web.window.navigator;
      if (!(navigator as JSObject).has('requestMIDIAccess')) {
        throw UnsupportedError('Web MIDI requires HTTPS and browser support.');
      }
      final access = await navigator
          .requestMIDIAccess(web.MIDIOptions(sysex: false))
          .toDart;
      access.onstatechange = ((web.Event _) => _changes.add(null)).toJS;
      _access = access;
    }
    final iterator =
        (_access!.inputs as JSObject).callMethod<JSObject>('values'.toJS);
    _inputs.clear();
    while (true) {
      final entry = iterator.callMethod<JSObject>('next'.toJS);
      if ((entry['done'] as JSBoolean).toDart) break;
      final port = entry['value'] as web.MIDIInput;
      if (port.state == 'connected') _inputs[port.id] = port;
    }
    return [
      for (final port in _inputs.values)
        (
          id: port.id,
          name: port.name?.isNotEmpty == true ? port.name! : port.id,
          connected: port.connection == 'open',
        ),
    ];
  }

  @override
  Future<void> connect(String id) async {
    final port = _inputs[id]!;
    await port.open().toDart;
    _connected = port;
    port.onmidimessage = ((web.Event event) {
      final data = (event as web.MIDIMessageEvent).data;
      if (data != null) _packets.add((id: id, bytes: data.toDart));
    }).toJS;
  }

  @override
  Future<void> disconnect(String id) async {
    final port = _connected;
    _connected = null;
    if (port == null) return;
    port.onmidimessage = null;
    await port.close().toDart;
  }

  @override
  Future<void> dispose() async {
    _access?.onstatechange = null;
    await _changes.close();
    await _packets.close();
  }
}
