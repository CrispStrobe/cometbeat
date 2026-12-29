import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/play_along.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/cello/tuner_screen.dart';
import 'package:comet_beat/features/games/cello/tuner_session.dart';
import 'package:comet_beat/features/games/playalong/play_along_screen.dart';
import 'package:comet_beat/features/games/playalong/take_report.dart';
import 'package:crisp_notation/crisp_notation.dart' show MultiSystemView;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

const _usb = InputDevice(id: 'usb', label: 'USB mic');
const _headset = InputDevice(id: 'jack', label: 'Headset');

class _Recorder extends Fake implements AudioRecorder {
  final frames = StreamController<Uint8List>.broadcast();
  var devices = [_usb, _headset];
  bool granted = true;
  int checks = 0;
  int lists = 0;
  RecordConfig? active;

  @override
  Future<bool> hasPermission({bool request = true}) async {
    checks++;
    return granted;
  }

  @override
  Future<List<InputDevice>> listInputDevices() async {
    lists++;
    return devices;
  }

  @override
  Future<bool> isEncoderSupported(AudioEncoder encoder) async => true;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    active = config;
    return frames.stream;
  }

  @override
  Future<bool> isRecording() async => active != null;

  @override
  Future<String?> stop() async {
    active = null;
    return null;
  }

  @override
  Future<void> dispose() => frames.close();
}

class _Audio extends AudioService {
  @override
  Future<void> configurePlaybackRoute() async {}
}

class _Backing implements PlayAlongAudioBacking {
  final starts = <(Duration, Duration?)>[];
  int stops = 0;

  @override
  Future<void> start({required Duration from, Duration? until}) async =>
      starts.add((from, until));

  @override
  Future<void> stop() async => stops++;
}

// Control Play Along without platform channel or metronome timing dependencies.
class _PracticeMic extends MicrophonePitchService {
  final frames = StreamController<PitchReading>(onCancel: () async {});
  InputDevice? chosen;
  bool running = false;

  @override
  Stream<PitchReading> get readings => frames.stream;

  @override
  Future<List<InputDevice>> listInputs() async => [_usb, _headset];

  @override
  void configurePracticeInput(InputDevice? device) => chosen = device;

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> dispose() => frames.close();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a preselected loop compares completed passes after Stop',
      (tester) async {
    final mic = _PracticeMic();
    final backing = _Backing();
    final progress = ProgressService();
    await pumpGame(
      tester,
      PlayAlongScreen(
        chart: const PlayAlongChart(
          name: 'Two beats',
          bpm: 60,
          notes: [
            TargetNote(midi: 67, startBeat: 0, beats: 1),
            TargetNote(midi: 69, startBeat: 1, beats: 1),
          ],
        ),
        title: 'Play along',
        gameId: 'cello_play_along',
        sriPrefix: 'cello.play_along',
        createMicrophone: () => mic,
        audioBacking: backing,
      ),
      extraProviders: [
        Provider<AudioService>.value(value: _Audio()..soundOn = false),
        ChangeNotifierProvider.value(value: progress),
      ],
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(const Size(360, 720));
    await tester.pumpAndSettle();
    final staff = tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    staff.onElementTap!('n1');
    staff.onElementTap!('n1');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump();
    // Four count-in beats, one lead-in note, then two one-beat passes.
    await tester.pump(const Duration(seconds: 5));
    const start = Duration(seconds: 1);
    const end = Duration(seconds: 2);
    expect(backing.starts, [(start, end)]);
    expect(backing.stops, 0);
    mic.frames.add(const PitchReading(frequency: 440, clarity: 1, a4: 440));
    await tester.pump(const Duration(seconds: 1));
    expect(backing.starts, hasLength(2));
    await tester.pump(const Duration(seconds: 1));
    expect(backing.starts, [(start, end), (start, end), (start, end)]);
    expect(backing.stops, 0);
    expect(find.text('Loop 2'), findsOneWidget);
    expect(find.text('0 → 1/1'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(mic.running, isFalse);
    expect(backing.stops, 1);
    expect(progress.progressFor('cello_play_along').plays, 0);
    await tester.tap(find.text('Pitch report'));
    await tester.pumpAndSettle();
    final previous = find.textContaining('Previous');
    await tester.scrollUntilVisible(
      previous,
      160,
      scrollable: find.descendant(
        of: find.byType(TakeReport),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(previous.hitTestable(), findsOneWidget);
    expect(find.textContaining('No target pitch detected'), findsOneWidget);
    expect(find.textContaining('Mean error 0¢'), findsOneWidget);
  });

  test('default capture skips discovery, explicit routing rechecks the ID',
      () async {
    final recorder = _Recorder();
    final mic = MicrophonePitchService(recorder: recorder)..echoCancel = true;
    addTearDown(mic.dispose);
    mic.configurePracticeInput(null);
    await mic.start();
    expect(recorder.lists, 0);
    expect(recorder.active!.device, isNull);
    await mic.stop();

    mic.configurePracticeInput(_usb);
    const fresh = InputDevice(id: 'usb', label: 'USB renamed');
    recorder.devices = [_headset, fresh];
    await mic.start();
    expect(recorder.active!.device, same(fresh));
    expect(recorder.active!.echoCancel, isTrue);
    await mic.stop();
    recorder.devices = [_headset];
    await expectLater(
      mic.start(),
      throwsA(
        isA<PitchCaptureException>().having(
          (e) => e.reason,
          'reason',
          PitchCaptureError.inputUnavailable,
        ),
      ),
    );
    expect(recorder.active, isNull);
    mic.configurePracticeInput(_headset);
    await mic.start();
    expect(recorder.active!.device, _headset);
  });

  test('unplugging a selected USB input stops the tuner and allows a retry',
      () async {
    final recorder = _Recorder();
    final session = TunerSession(
      microphone: MicrophonePitchService(recorder: recorder),
      player: _Audio(),
    );
    addTearDown(session.dispose);
    final lost = Completer<void>();
    session.addListener(() {
      if (session.error?.reason == PitchCaptureError.interrupted &&
          !lost.isCompleted) {
        lost.complete();
      }
    });
    await session.start(input: _usb);
    recorder.devices = [_headset];
    await lost.future.timeout(const Duration(seconds: 8));
    expect(session.listening, isFalse);
    expect(recorder.active, isNull);
    await session.start(input: _headset);
    expect(session.error, isNull);
    expect(recorder.active!.device, _headset);
    await session.stop();
  });

  test('unexpected PCM completion interrupts a take, intentional stop does not',
      () async {
    final recorder = _Recorder();
    final mic = MicrophonePitchService(recorder: recorder);
    addTearDown(mic.dispose);
    final errors = <Object>[];
    final sub = mic.readings.listen((_) {}, onError: errors.add);
    addTearDown(sub.cancel);
    mic.configurePracticeInput(null);
    await mic.start();
    await mic.stop();
    expect(errors, isEmpty);
    await mic.start();
    await recorder.frames.close();
    await Future<void>.delayed(Duration.zero);
    expect(
      (errors.single as PitchCaptureException).reason,
      PitchCaptureError.interrupted,
    );
  });

  testWidgets('permission denial still lets the user reset to system default',
      (tester) async {
    final recorder = _Recorder()..granted = false;
    final settings = SettingsService()..practiceInput = _usb;
    await pumpGame(
      tester,
      TunerScreen(
        createSession: () => TunerSession(
          microphone: MicrophonePitchService(recorder: recorder),
        ),
      ),
      extraProviders: [ChangeNotifierProvider.value(value: settings)],
    );
    expect(recorder.checks, 0);
    await tester.tap(find.text('Microphone · USB mic'));
    await tester.pumpAndSettle();
    expect(find.textContaining('permission denied'), findsOneWidget);
    expect(recorder.lists, 0);
    await tester.tap(find.text('System default'));
    await tester.pumpAndSettle();
    expect(settings.practiceInput, isNull);
    expect(recorder.active, isNull);
  });

  testWidgets(
      'tuner choice carries into Play Along and an interruption ends the take',
      (tester) async {
    final recorder = _Recorder()
      ..devices = [
        _usb,
        _headset,
        _usb,
        const InputDevice(id: 'default', label: 'Default'),
      ];
    final settings = SettingsService();
    final providers = [
      ChangeNotifierProvider.value(value: settings),
      Provider<AudioService>.value(value: _Audio()..soundOn = false),
    ];
    await pumpGame(
      tester,
      TunerScreen(
        createSession: () => TunerSession(
          microphone: MicrophonePitchService(recorder: recorder),
        ),
      ),
      extraProviders: providers,
    );
    expect(recorder.checks, 0);
    await tester.tap(find.text('Microphone'));
    await tester.pumpAndSettle();
    expect(find.text('USB mic'), findsOneWidget);
    expect(find.text('Headset'), findsOneWidget);
    expect(find.text('Default'), findsNothing);
    await tester.tap(find.text('USB mic'));
    await tester.pumpAndSettle();
    expect(settings.practiceInput, _usb);
    expect(recorder.active, isNull);

    final mic = _PracticeMic();
    await pumpGame(
      tester,
      PlayAlongScreen(
        chart: PlayAlongCharts.celloFirstPosition,
        title: 'Play along',
        gameId: 'cello_play_along',
        sriPrefix: 'cello.play_along',
        createMicrophone: () => mic,
      ),
      extraProviders: providers,
    );
    await tester.pumpAndSettle();
    expect(find.text('Microphone · USB mic'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(mic.chosen, _usb);
    expect(mic.running, isTrue);
    mic.frames.addError(PitchCaptureException(PitchCaptureError.interrupted));
    await tester.pumpAndSettle();
    expect(mic.running, isFalse);
    expect(find.textContaining('Microphone disconnected'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.text('Microphone · USB mic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Headset'));
    await tester.pumpAndSettle();
    expect(settings.practiceInput, _headset);
    expect(mic.running, isFalse);
  });
}
