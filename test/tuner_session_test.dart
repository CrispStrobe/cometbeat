import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/tuner.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/features/games/cello/tuner_session.dart';
import 'package:flutter_test/flutter_test.dart';

class _Mic extends MicrophonePitchService {
  _Mic(this.events);

  final List<String> events;
  final frames = StreamController<PitchReading>.broadcast(sync: true);
  bool running = false;
  bool denied = false;
  Completer<void>? permission;

  @override
  bool get isRunning => running;

  @override
  Stream<PitchReading> get readings => frames.stream;

  @override
  Future<void> start() async {
    events.add('start');
    await permission?.future;
    if (denied) throw PitchCaptureException(PitchCaptureError.permissionDenied);
    running = true;
  }

  @override
  Future<void> stop() async {
    events.add('stop');
    running = false;
  }

  @override
  Future<void> dispose() async {
    if (running) await stop();
    await frames.close();
    events.add('disposed');
  }
}

class _Player extends AudioService {
  _Player(this.events);

  final List<String> events;
  Uint8List? wav;
  final started = Completer<void>();
  Completer<void>? ready;

  @override
  Future<void> startPlayer(Uint8List bytes) async {
    events.add('tone');
    wav = bytes;
    started.complete();
    await ready?.future;
  }

  @override
  Future<void> configurePlaybackRoute() async => events.add('route');

  @override
  Future<void> stop() async {
    events.add('quiet');
    await super.stop();
  }
}

void main() {
  const pitch = PitchReading(frequency: 440, clarity: 1, a4: 440);
  late List<String> events;
  late _Mic mic;
  late _Player player;
  late TunerSession session;

  setUp(() {
    events = [];
    mic = _Mic(events);
    player = _Player(events);
    session = TunerSession(microphone: mic, player: player);
  });

  Future<void> waitForToneEnd() {
    final done = Completer<void>();
    void check() {
      if (session.playing || session.busy) return;
      session.removeListener(check);
      done.complete();
    }

    session.addListener(check);
    check();
    return done.future.timeout(const Duration(seconds: 5));
  }

  testWidgets('a tone without capture never requests microphone access',
      (tester) async {
    session.configure(a4: 442, target: 57, soundOn: true);
    await session.playReference();
    expect(player.wav, tunerReferenceWav(442, target: 57));
    expect(session.playing, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(session.playing, isFalse);
    expect(session.listening, isFalse);
    expect(events, ['tone', 'quiet']);
    session.dispose();
  });

  test('capture resumes after playback starts and the speaker decays',
      () async {
    await session.start();
    mic.frames.add(pitch);
    expect(session.meter.frequency, 440);
    player.ready = Completer<void>();
    final playing = session.playReference();
    await player.started.future.timeout(const Duration(seconds: 5));
    expect(events, ['start', 'stop', 'route', 'tone']);
    expect(mic.frames.hasListener, isFalse);
    mic.frames.add(pitch);
    expect(session.meter.frequency, isNull);
    player.ready!.complete();
    await playing;
    expect(session.playing, isTrue);
    await waitForToneEnd();
    expect(events, ['start', 'stop', 'route', 'tone', 'quiet', 'start']);
    expect(session.history.frames, isEmpty);
    mic.frames.add(pitch);
    expect(session.history.inTunePercent(5), 100);
    session.configure(a4: 415, target: 69, soundOn: true);
    expect(session.history.frames, isEmpty);
    await session.stop();
    session.dispose();
  });

  test('stop during a tone cancels the pending restart', () async {
    await session.start();
    await session.playReference();
    await session.stop();
    await waitForToneEnd();
    expect(events.where((e) => e == 'start'), hasLength(1));
    expect(mic.isRunning, isFalse);
    expect(session.listening, isFalse);
    expect(session.playing, isFalse);
    session.dispose();
  });

  testWidgets('mute blocks a tone and stops an active one', (tester) async {
    session.configure(a4: 440, target: null, soundOn: false);
    await session.playReference();
    expect(events, isEmpty);
    session.configure(a4: 440, target: null, soundOn: true);
    await session.playReference();
    session.configure(a4: 440, target: null, soundOn: false);
    await tester.pump();
    expect(events, ['tone', 'quiet']);
    expect(session.playing, isFalse);
    session.dispose();
  });

  testWidgets('leaving during the permission prompt releases a late start',
      (tester) async {
    mic.permission = Completer<void>();
    final pending = session.start();
    session.dispose();
    mic.permission!.complete();
    await pending;
    await tester.pump();
    expect(events, ['start', 'stop', 'disposed']);
    expect(mic.frames.hasListener, isFalse);
  });

  test('permission loss on resume leaves the session retryable', () async {
    await session.start();
    await session.playReference();
    mic.denied = true;
    await waitForToneEnd();
    expect(session.error?.reason, PitchCaptureError.permissionDenied);
    expect(session.listening, isFalse);
    expect(session.busy, isFalse);
    mic.denied = false;
    await session.start();
    expect(session.error, isNull);
    expect(mic.isRunning, isTrue);
    session.dispose();
  });
}
