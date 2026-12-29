import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/harmony/band_voice.dart';
import 'package:comet_beat/core/harmony/chart_text.dart';
import 'package:comet_beat/core/harmony/form_realizer.dart';
import 'package:comet_beat/core/harmony/style_library.dart';
import 'package:comet_beat/core/services/band_stream_player.dart';
import 'package:comet_beat/features/harmony/streamed_band.dart';
import 'package:flutter_test/flutter_test.dart';

/// BB-U3 — the live per-role mix rule.
void main() {
  test(
      'the live pump splices counted repeats and closes after the next section',
      () async {
    final player = _RecordingPlayer();
    final band = StreamedBand(player: player, leadMs: 30000);
    addTearDown(band.stop);
    final order = <int>[];
    player.onBar = () {
      final t = band.transport;
      order.add(t.queue.last.bar);
      if (order.length == 1) {
        t.repeatSection(t.currentSection!, repeats: 2);
      }
    };
    final started = await band.play(
      parseChartText('tempo: 200\n[A]\n| C | F |\n[B]\n| G | C |').chart,
      BandSettings(
        style: styleFor('straight'),
        form: const FormOptions(countIn: false, ending: false),
      ),
    );
    expect(started, isTrue);
    await player.ended.future.timeout(const Duration(seconds: 15));
    expect(order, [0, 1, 0, 1, 0, 1, 2, 3]);
    expect(band.transport.loop, isNull);
    expect(band.transport.canLoopSection, isFalse);
    expect(band.cache.hits, greaterThanOrEqualTo(2));
    expect(band.cache.windowBytes, lessThanOrEqualTo(64 * 1024 * 1024));
  });

  test('only the most recent live voice change can replace the plan', () async {
    final player = _RecordingPlayer()..onBar = () {};
    final band = StreamedBand(player: player, leadMs: 0);
    addTearDown(band.stop);
    BandSettings settings(String id) => BandSettings(
          style: styleFor('straight'),
          form: const FormOptions(countIn: false, ending: false),
          compVoice: BandVoice.builtIn(id),
        );
    final chart = parseChartText('| C | F |').chart;
    expect(await band.play(chart, settings('piano')), isTrue);
    final generation = band.transport.generation;
    final results = await Future.wait([
      band.replan(settings: settings('pluck')),
      band.replan(settings: settings('ePiano')),
    ]);
    expect(results, [false, true]);
    expect(band.transport.generation, generation + 1);
  });

  test('levels pass through; mute silences one role', () {
    final mix = BandRoleMix()..setLevel(BandRole.bass, 0.5);
    expect(mix.volumeOf(BandRole.bass), 0.5);
    expect(mix.volumeOf(BandRole.comp), 1);
    mix.muted.add(BandRole.comp);
    expect(mix.volumeOf(BandRole.comp), 0);
    expect(mix.volumeOf(BandRole.drums), 1);
  });

  test('solo silences the others, and mute still wins on a soloed role', () {
    final mix = BandRoleMix()..soloed.add(BandRole.drums);
    expect(mix.volumeOf(BandRole.drums), 1);
    expect(mix.volumeOf(BandRole.comp), 0);
    expect(mix.volumeOf(BandRole.bass), 0);
    mix.soloed.add(BandRole.bass);
    expect(mix.volumeOf(BandRole.bass), 1);
    mix.muted.add(BandRole.drums);
    expect(mix.volumeOf(BandRole.drums), 0);
  });

  test('levels are clamped to a sane range', () {
    final mix = BandRoleMix()
      ..setLevel(BandRole.comp, 9)
      ..setLevel(BandRole.bass, -1);
    expect(mix.levelOf(BandRole.comp), 2);
    expect(mix.levelOf(BandRole.bass), 0);
  });
}

/// Consume the real isolate-rendered buffers without opening an audio device.
class _RecordingPlayer extends BandStreamPlayer {
  final ended = Completer<void>();
  late void Function() onBar;

  @override
  Future<bool> start(
    int sampleRate, {
    int voices = 3,
    bool stereo = false,
  }) async =>
      true;

  @override
  void add(List<Float32List> perVoice) {
    expect(perVoice, hasLength(BandRole.values.length));
    expect(perVoice.first, isNotEmpty);
    for (final voice in perVoice) {
      expect(voice.length, perVoice.first.length);
    }
    onBar();
  }

  @override
  void end() => ended.complete();
}
