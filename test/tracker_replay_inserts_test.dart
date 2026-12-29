import 'dart:io';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/audio/synth.dart' show Instrument, kSampleRate;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_replayer.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:flutter_test/flutter_test.dart';

// Use the channel fader as an independent reference for a 2:1 level change.
// A power of two is exact even in the variable-tempo Float32 mixer.
const _half = FxSpec(type: FxType.gain, params: {'gainDb': -6.020599913279624});
const _rows = 16;

TrackerSong _song({
  required bool stereo,
  bool variable = false,
  bool flow = false,
  bool pool = false,
  bool insert = true,
}) {
  final song = TrackerSong(
    channels: [
      TrackerChannel(
        id: 'lead',
        instrument: const AdditiveInstrument('piano', Instrument.piano),
        rows: _rows,
        gain: insert ? 0.5 : 0.25,
        pan: stereo ? -0.75 : 0,
        fxChain: insert ? [_half] : [],
      ),
      TrackerChannel(
        id: 'other',
        instrument: const AdditiveInstrument('flute', Instrument.flute),
        rows: _rows,
        gain: 0.25,
        pan: stereo ? 0.75 : 0,
      ),
    ],
    instruments: [const AdditiveInstrument('cello', Instrument.cello)],
    timing: const TrackerTiming(),
    patternCount: 2,
  );
  song.order.add(1);
  song.engine.setCell(
    0,
    0,
    TrackerCell(midi: 61, instrument: pool ? 1 : 0),
  );
  song.engine.setCell(1, 0, const TrackerCell(midi: 68));
  song.engine.setCell(0, _rows - 1, const TrackerCell(midi: 65));
  // Leave the next pattern's first rows empty so the last note spans
  // the order boundary in the flow and variable-timing renderers.
  song.patterns[1].cells[0][9] = const TrackerCell(midi: 63);
  if (variable) {
    song.engine.setCell(
      1,
      4,
      const TrackerCell(fxCmd: kFxSetSpeed, fxParam: 150),
    );
  }
  if (flow) {
    song.engine.setCell(
      1,
      _rows - 1,
      const TrackerCell(fxCmd: kFxPatternBreak),
    );
  }
  song.syncCurrent();
  return song;
}

Future<Uint8List> _export(TrackerSong song) async {
  final dir = await Directory.systemTemp.createTemp('tracker-insert');
  try {
    final file = File('${dir.path}/render.wav');
    await song.writeSongWavStreaming(file.path);
    return await file.readAsBytes();
  } finally {
    await dir.delete(recursive: true);
  }
}

void main() {
  test('pattern mixer and tick replay apply one channel trim exactly once', () {
    final wet = _song(stereo: false);
    final reference = _song(stereo: false, insert: false);
    expect(wet.renderCurrentPatternWav(), reference.renderCurrentPatternWav());
    expect(replaySong(wet).pcm, replaySong(reference).pcm);
  });

  for (final stereo in [false, true]) {
    final mode = stereo ? 'stereo' : 'mono';
    test('$mode per-note instruments keep the rack in preview and export',
        () async {
      final song = _song(stereo: stereo, pool: true);
      final reference = _song(stereo: stereo, pool: true, insert: false);
      expect(song.usesInstruments, isTrue);
      expect(
        song.renderCurrentPatternWav(),
        reference.renderCurrentPatternWav(),
      );
      final whole = song.renderSongWav();
      expect(whole, reference.renderSongWav());
      expect(await _export(song), whole);
      song.engine.setChannelFxChain(0, [_half.copyWith(enabled: false)]);
      final bypassed = song.renderSongWav();
      expect(bypassed, isNot(orderedEquals(whole)));
      song.engine.setChannelFxChain(0, const []);
      expect(song.renderSongWav(), bypassed);
    });

    test('$mode preset and equivalent rack agree in tick replay', () {
      final song = _song(stereo: stereo, pool: true);
      song.engine.setChannelFxChain(0, const []);
      final dry = song.renderSongWav();
      song.engine.setChannelEffects(0, [TrackerChannelEffect.chorus]);
      final legacy = song.renderSongWav();
      expect(legacy, isNot(orderedEquals(dry)));
      song.engine.setChannelFxChain(
        0,
        fxChainForChannelPresets([TrackerChannelEffect.chorus]),
      );
      expect(song.renderSongWav(), legacy);
    });

    for (final variable in [false, true]) {
      final clock = variable ? 'tempo change' : 'pattern break';
      test('$mode $clock keeps channel gain across stream blocks', () async {
        final song = _song(stereo: stereo, variable: variable, flow: !variable);
        final reference = _song(
          stereo: stereo,
          variable: variable,
          flow: !variable,
          insert: false,
        );
        expect(songCanStreamFlowVariable(song, stereo: stereo), isTrue);
        final whole = song.renderSongWav();
        expect(whole, reference.renderSongWav());
        expect(await _export(song), whole);
        expect(
          whole.length,
          greaterThan(44 + kStreamChunkFrames * (stereo ? 4 : 2)),
        );
        // Only the lead can sound here. No new note starts in pattern 2
        // until row 9, so silence on row 1 means the held note was lost.
        song.toggleMute(1);
        final isolated = stereo ? replaySongStereo(song) : replaySong(song);
        final row = isolated.timing.firstWhere(
          (entry) => entry.orderIndex == 1 && entry.row == 1,
        );
        final start = row.startMs * kSampleRate ~/ 1000 * (stereo ? 2 : 1);
        expect(
          isolated.pcm.skip(start).take(512).any((sample) => sample != 0),
          isTrue,
        );
      });

      test('$mode $clock keeps a delay continuous through export', () async {
        final song = _song(stereo: stereo, variable: variable, flow: !variable);
        song.engine.setChannelFxChain(0, const []);
        final dry = song.renderSongWav();
        song.engine.setChannelEffects(0, [TrackerChannelEffect.delay]);
        expect(songCanStreamFlowVariable(song, stereo: stereo), isFalse);
        final wet = song.renderSongWav();
        expect(wet, isNot(orderedEquals(dry)));
        expect(await _export(song), wet);
      });
    }
  }
}
