// The Multitrack (DAW) arranger surface: add clips from modules, bake the
// arrangement, mute tracks. Audio is a no-op in the headless binding; assertions
// are on the arrangement + the bake.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_sources.dart'
    show ScoreSource, TrackerSource;
import 'package:comet_beat/core/audio/daw_timeline.dart'
    show DawClipEffectType, DawFadeCurve, SampleSource, kDawSampleRate;
import 'package:comet_beat/core/audio/tracker_engine.dart' show TrackerCell;
import 'package:comet_beat/core/audio/tracker_song.dart' show TrackerSong;
import 'package:comet_beat/core/midi/midi_input.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart'
    show AdvancedTrackerScreen, AdvancedTrackerTester;
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:comet_beat/features/sound_lab/sample_clip_store.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart';
import 'package:comet_beat/shared/music_io/audio_export.dart';
import 'package:comet_beat/shared/widgets/piano_keyboard.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

DawTester _daw(WidgetTester tester) =>
    tester.state<State<DawScreen>>(find.byType(DawScreen)) as DawTester;

Future<void> _pumpDaw(WidgetTester tester, {TransportService? transport}) =>
    pumpGame(
      tester,
      const DawScreen(),
      extraProviders: [
        ChangeNotifierProvider(create: (_) => DawService()),
        if (transport != null)
          ChangeNotifierProvider<TransportService>.value(value: transport),
      ],
    );

class _FakeFileSelector extends FileSelectorPlatform
    with MockPlatformInterfaceMixin {
  _FakeFileSelector(this._file);

  final XFile? _file;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async =>
      _file;
}

Float64List _tone(int n) => Float64List.fromList([
      for (var i = 0; i < n; i++)
        0.4 * math.sin(2 * math.pi * 220 * i / kDawSampleRate),
    ]);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('WS-W2 — the Audio Editor publishes its clock', () {
    testWidgets('play, seek and stop all reach the shared transport',
        (tester) async {
      final transport = TransportService();
      await _pumpDaw(tester, transport: transport);
      final daw = _daw(tester);
      daw.addDemoBeat();
      await tester.pump();

      expect(transport.isPlaying, isFalse);
      daw.play();
      await tester.pump();
      expect(daw.isPlaying, isTrue);
      expect(
        transport.isPlaying,
        isTrue,
        reason: 'the shared transport followed the Audio Editor',
      );

      daw.seekTo(1000);
      await tester.pump();
      expect(transport.positionMs, closeTo(1000, 1));

      daw.stop();
      await tester.pump();
      expect(transport.isPlaying, isFalse);
      expect(
        transport.positionMs,
        closeTo(1000, 1),
        reason: 'this transport rests at the seek marker, so the shared one is '
            'PAUSED there rather than stopped back to zero',
      );
    });

    testWidgets('the playhead is published as it moves', (tester) async {
      final transport = TransportService();
      await _pumpDaw(tester, transport: transport);
      final daw = _daw(tester);
      daw.addDemoBeat();
      await tester.pump();

      daw.play();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(transport.positionMs, greaterThan(0));
      expect(transport.positionMs, closeTo(daw.playheadMs, 1));
      daw.stop();
      await tester.pump();
    });

    testWidgets('mounts and plays with NO transport provided', (tester) async {
      await _pumpDaw(tester);
      final daw = _daw(tester);
      daw.addDemoBeat();
      await tester.pump();
      daw.play();
      await tester.pump();
      expect(daw.isPlaying, isTrue);
      daw.stop();
      await tester.pump();
    });
  });

  testWidgets('starts empty with two tracks', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    expect(daw.trackCount, 2);
    expect(daw.clipCount, 0);
    expect(daw.debugBakeLength(), 0); // nothing to bake
  });

  testWidgets('adding clips from modules bakes real, layered audio',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);

    daw.addDemoBeat(); // a DrumSource on track A
    daw.addDemoTune(); // a ScoreSource on track B, 2 s later
    await tester.pump();
    expect(daw.clipCount, 2);

    // The arrangement bakes to a non-empty buffer that runs at least until the
    // second clip's placement (2 s in).
    final len = daw.debugBakeLength();
    expect(len, greaterThan(2 * 44100));
  });

  testWidgets('muting a track shortens/changes the bake', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat(); // track A at 0
    await tester.pump();
    final withBeat = daw.debugBakeLength();
    expect(withBeat, greaterThan(0));

    daw.toggleTrackMute(0);
    await tester.pump();
    expect(daw.isTrackMuted(0), isTrue);
    expect(daw.debugBakeLength(), 0); // the only track is muted → silence
  });

  testWidgets('merge all flattens the arrangement into one baked take',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    daw.addDemoTune();
    await tester.pump();
    expect(daw.clipCount, 2);
    final before = daw.debugBakeLength();

    daw.mergeAll();
    await tester.pump();
    expect(daw.clipCount, 1);
    expect(daw.trackCount, 2); // lanes stay; only the clips collapse
    expect(daw.isClipFrozen(0, 0), isTrue);
    // Merging preserves the arrangement, so the bake length is unchanged.
    expect(daw.debugBakeLength(), before);
  });

  testWidgets('freeze converts a live clip to audio; remove drops it',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat(); // a live DrumSource
    await tester.pump();
    expect(daw.isClipFrozen(0, 0), isFalse);

    daw.freezeClip(0, 0);
    await tester.pump();
    expect(daw.isClipFrozen(0, 0), isTrue);
    expect(daw.debugBakeLength(), greaterThan(0));

    daw.removeClip(0, 0);
    await tester.pump();
    expect(daw.clipCount, 0);
  });

  testWidgets('clips draw to scale and can be dragged along the lane',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat(); // track A @ 0 ms
    await tester.pump();

    // A real, non-zero duration (drawn to scale), and it starts at 0.
    expect(daw.clipDurationMs(0, 0), greaterThan(0));
    expect(daw.clipStartMs(0, 0), 0);
    expect(daw.canExport, isTrue);

    // Long-press then drag the clip box to the right → later in time.
    final center = tester.getCenter(find.text('🥁'));
    final gesture = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 600)); // arm the long press
    await gesture.moveBy(const Offset(160, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(daw.clipStartMs(0, 0), greaterThan(0));
  });

  testWidgets('export is gated on having content', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    expect(daw.canExport, isFalse);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.canExport, isTrue);
  });

  testWidgets('export dialog previews mix and opens format chooser',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester)..addDemoBeat();
    daw.setTrackGain(0, 0.2);
    await tester.pump();

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    expect(find.text('Export mix'), findsOneWidget);
    expect(find.text('Full mix'), findsOneWidget);
    expect(find.text('Marked range'), findsOneWidget);
    expect(find.textContaining('Duration'), findsOneWidget);
    expect(find.textContaining('Peak'), findsOneWidget);
    expect(find.text('Normalize peak'), findsOneWidget);
    expect(find.text('Export peak 0.98'), findsNothing);

    await tester.tap(find.text('Normalize peak'));
    await tester.pumpAndSettle();
    expect(find.text('Export peak 0.98'), findsOneWidget);

    await tester.tap(find.text('Choose format'));
    await tester.pumpAndSettle();
    expect(find.text('Format'), findsOneWidget);
    expect(find.text('WAV (uncompressed)'), findsOneWidget);
    expect(find.text('MP3 (smaller)'), findsOneWidget);
    expect(find.text('Sample rate'), findsOneWidget);
    expect(find.text('44.1 kHz'), findsOneWidget);
    expect(find.text('48 kHz'), findsOneWidget);
    expect(find.text('32 kHz'), findsOneWidget);
    expect(find.text('Bit depth'), findsOneWidget);
    expect(find.text('8-bit'), findsOneWidget);
    expect(find.text('16-bit'), findsOneWidget);
    expect(find.text('24-bit'), findsOneWidget);
    expect(find.text('32-bit'), findsOneWidget);
    expect(find.text('Export WAV'), findsOneWidget);

    await tester.tap(find.text('MP3 (smaller)'));
    await tester.pumpAndSettle();
    expect(find.text('Bitrate'), findsOneWidget);
    expect(find.text('128 kbps'), findsOneWidget);
    expect(find.text('192 kbps'), findsOneWidget);
    expect(find.text('320 kbps'), findsOneWidget);
    expect(find.text('Export MP3'), findsOneWidget);
    expect(daw.canExport, isTrue);
  });

  testWidgets('export dialog can target the marked range', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester)..addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pump();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pump();

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marked range'));
    await tester.pumpAndSettle();

    expect(find.textContaining('0.50 s'), findsWidgets);
    expect(find.text('Choose format'), findsOneWidget);
  });

  testWidgets('Add clip can import an audio file directly', (tester) async {
    FileSelectorPlatform.instance = _FakeFileSelector(
      XFile.fromData(pcmFloatToWav(_tone(4410)), name: 'Direct Loop.wav'),
    );
    await _pumpDaw(tester);
    final daw = _daw(tester);

    await tester.tap(find.text('Add clip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import audio file'));
    await tester.pumpAndSettle();

    expect(daw.clipCount, 1);
    expect(daw.debugBakeLength(), 4410);
  });

  testWidgets('track menu edits an ordered FX chain with sliders',
      (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.byTooltip('Select track for FX').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Deselect track for FX'), findsOneWidget);

    await tester.tap(find.text('A').first);
    await tester.pumpAndSettle();
    expect(find.text('Track FX'), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distortion').last);
    await tester.pumpAndSettle();

    expect(service.trackEffects(0).single.type, DawClipEffectType.distortion);
    await tester.tap(find.text('Distortion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Drive'), findsOneWidget);

    await tester.tap(find.byTooltip('Copy chain to selected tracks'));
    await tester.pumpAndSettle();
    expect(service.trackEffects(1).single.type, DawClipEffectType.distortion);

    await tester.tap(find.byTooltip('Add effect to selected tracks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High-pass').last);
    await tester.pumpAndSettle();
    expect(service.trackEffects(0).single.type, DawClipEffectType.distortion);
    expect(
      service.trackEffects(1).map((fx) => fx.type),
      [DawClipEffectType.distortion, DawClipEffectType.highpass],
    );
  });

  testWidgets('master FX dialog edits the output bus chain', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    expect(find.text('Output bus'), findsOneWidget);
    expect(find.text('No master effects'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distortion').last);
    await tester.pumpAndSettle();

    expect(service.masterEffects().single.type, DawClipEffectType.distortion);
    await tester.tap(find.text('Distortion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Drive'), findsOneWidget);
  });

  testWidgets('voice FX modules expose a wet/dry mix slider', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    // The effect menu grows as the rack does, so the voice entries are far
    // enough down to need scrolling into view before they can be tapped.
    await tester.ensureVisible(find.text('Robot').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Robot').last);
    await tester.pumpAndSettle();

    expect(service.masterEffects().single.type, DawClipEffectType.voiceRobot);
    await tester.tap(find.text('Robot'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mix'), findsOneWidget);
  });

  testWidgets('voice shape FX exposes adjustable shaping sliders',
      (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    // The effect menu grows as the rack does, so the voice entries are far
    // enough down to need scrolling into view before they can be tapped.
    await tester.ensureVisible(find.text('Voice shape').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voice shape').last);
    await tester.pumpAndSettle();

    expect(service.masterEffects().single.type, DawClipEffectType.voiceShape);
    await tester.tap(find.text('Voice shape'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Formant'), findsOneWidget);
    expect(find.textContaining('Carrier Hz'), findsOneWidget);
    expect(find.textContaining('Ring mod'), findsOneWidget);
    expect(find.textContaining('Grit'), findsOneWidget);
    expect(find.textContaining('Band-limit'), findsOneWidget);
    expect(find.textContaining('Mix'), findsWidgets);
  });

  testWidgets('pitch and time FX expose CrispAudio-style sliders',
      (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pitch shift').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Time stretch').last);
    await tester.pumpAndSettle();

    expect(
      service.masterEffects().map((fx) => fx.type),
      [DawClipEffectType.pitchShift, DawClipEffectType.timeStretch],
    );
    await tester.tap(find.text('Pitch shift'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Semitones'), findsOneWidget);
    await tester.tap(find.text('Time stretch'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Speed'), findsOneWidget);
  });

  testWidgets('tremolo and vocoder FX expose voice control sliders',
      (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tremolo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tremolo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vocoder').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocoder').last);
    await tester.pumpAndSettle();

    expect(
      service.masterEffects().map((fx) => fx.type),
      [DawClipEffectType.tremolo, DawClipEffectType.vocoder],
    );
    await tester.tap(find.text('Tremolo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rate Hz'), findsOneWidget);
    await tester.tap(find.text('Vocoder'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Carrier Hz'), findsOneWidget);
    expect(find.textContaining('Depth'), findsWidgets);
  });

  testWidgets('gain FX exposes output gain sliders', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gain').last);
    await tester.pumpAndSettle();

    expect(service.masterEffects().single.type, DawClipEffectType.gain);
    await tester.tap(find.text('Gain'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gain dB'), findsOneWidget);
    expect(find.textContaining('Mix'), findsOneWidget);
  });

  testWidgets('compressor FX exposes its soft knee control', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compressor').last);
    await tester.pumpAndSettle();

    expect(service.masterEffects().single.type, DawClipEffectType.compressor);
    await tester.tap(find.text('Compressor'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Knee dB'), findsOneWidget);
  });

  testWidgets('noise gate exposes attack and release controls', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noise gate').last);
    await tester.pumpAndSettle();
    expect(service.masterEffects().single.type, DawClipEffectType.gate);
    await tester.tap(find.text('Noise gate'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Attack ms'), findsOneWidget);
    expect(find.textContaining('Release ms'), findsOneWidget);
  });

  testWidgets('FX slider auto writes marked-range automation points',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Master FX'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tremolo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tremolo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tremolo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto').first);
    await tester.pumpAndSettle();
    expect(find.text('Automate Rate Hz'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final points = service.masterEffects().single.automation['rateHz'];
    expect(points, hasLength(2));
    expect(points!.first.ms, 250);
    expect(points.last.ms, 750);
    expect(find.textContaining('Rate Hz automation:'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Rate Hz automation'), findsOneWidget);
    await tester.tap(find.text('Add point'));
    await tester.pumpAndSettle();
    expect(find.text('3 points'), findsOneWidget);
    await tester.tap(
      find.byType(DropdownButtonFormField<DawFadeCurve>).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('S-Curve').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(service.masterEffects().single.automation['rateHz'], hasLength(3));
    expect(
      service.masterEffects().single.automation['rateHz']!.first.curve,
      DawFadeCurve.sCurve,
    );

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(service.masterEffects().single.automation['rateHz'], isNull);
    expect(find.textContaining('Rate Hz automation:'), findsNothing);
  });

  testWidgets('bus dialog routes selected tracks and edits bus FX',
      (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.byTooltip('Select track for FX').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buses'));
    await tester.pumpAndSettle();
    expect(find.text('No buses'), findsOneWidget);

    await tester.tap(find.text('Add bus'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Route selected tracks to this bus'));
    await tester.pumpAndSettle();
    expect(service.trackBus(1), 0);

    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distortion').last);
    await tester.pumpAndSettle();

    expect(service.busEffects(0).single.type, DawClipEffectType.distortion);
    await tester.tap(find.text('Distortion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Drive'), findsOneWidget);
  });

  testWidgets('bus dialog edits selected-track send amount', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.byTooltip('Select track for FX').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add bus'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected send'), findsOneWidget);
    expect(find.text('Mixer'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('bus-send-1-0')),
      const Offset(160, 0),
    );
    await tester.pumpAndSettle();

    expect(service.trackSend(1, 0), greaterThan(0));
  });

  testWidgets('bus mixer matrix routes individual tracks', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Buses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add bus'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('bus-route-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bus 1').last);
    await tester.pumpAndSettle();

    expect(service.trackBus(0), 0);
    expect(service.trackBus(1), isNull);
  });

  testWidgets('bus dialog renames buses for mixer routes', (tester) async {
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    await tester.tap(find.text('Buses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add bus'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Rename bus'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Vocal Plate');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    expect(service.buses().single.name, 'Vocal Plate');
    expect(find.text('Vocal Plate'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('bus-route-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocal Plate').last);
    await tester.pumpAndSettle();
    expect(service.trackBus(0), 0);
  });

  testWidgets('tapping a clip opens the inspector; gain slider changes gain',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.clipGain(0, 0), 1.0);

    // Tap the clip box → the inspector sheet. Besides the gutter track faders
    // in the body, the inspector adds 7 sliders (gain, pan, width, 2 fades, 2 trims); the
    // modal renders after the body, so those are the LAST 7.
    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    final sliders = find.byType(Slider);
    final total = tester.widgetList(sliders).length;
    expect(total, greaterThanOrEqualTo(7));

    // Drag the gain slider (first of the inspector's 7) down; gain drops.
    await tester.drag(sliders.at(total - 7), const Offset(-80, 0));
    await tester.pump();
    expect(daw.clipGain(0, 0), lessThan(1.0));
  });

  testWidgets('clip inspector targets selected clips with FX', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw
      ..addDemoBeat()
      ..addDemoTune();
    await tester.pump();

    await tester.tap(find.byTooltip('Select clip for FX').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Deselect clip for FX'), findsOneWidget);

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    expect(find.text('Clip FX'), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distortion').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy FX to selected clips'));
    await tester.pumpAndSettle();
    expect(service.clipEffects(1, 0).single.type, DawClipEffectType.distortion);

    await tester.tap(find.byTooltip('Add effect to selected clips'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High-pass').last);
    await tester.pumpAndSettle();
    expect(service.clipEffects(0, 0).single.type, DawClipEffectType.distortion);
    expect(
      service.clipEffects(1, 0).map((fx) => fx.type),
      [DawClipEffectType.distortion, DawClipEffectType.highpass],
    );
  });

  test('the effect menu offers every effect that exists', () {
    // kDawClipEffectTypes is hand-ordered so the menu groups sensibly, which
    // means it can fall behind the enum. An effect appended to DawClipEffectType
    // and forgotten there still exists and still renders — it is simply
    // unreachable in the app, and nothing anywhere fails. (The label switch is
    // exhaustive, so the compiler already covers that half.)
    final missing = DawClipEffectType.values.toSet()
      ..removeAll(kDawClipEffectTypes);
    expect(
      missing,
      isEmpty,
      reason: 'these effects exist but no menu offers them: '
          '${missing.map((e) => e.name).join(", ")}',
    );
    // ...and nothing listed twice, which would show a duplicate menu row.
    expect(kDawClipEffectTypes.toSet(), hasLength(kDawClipEffectTypes.length));
  });

  testWidgets('Tracker MIDI edits replace the clip only on send',
      (tester) async {
    await _pumpDaw(tester);
    final service = tester.element(find.byType(DawScreen)).read<DawService>();
    final song = TrackerSong();
    song.engine.setCell(0, 4, const TrackerCell(midi: 60));
    service.addClip(TrackerSource(song), track: 1, startMs: 2000);
    expect(service.trimClipEdge(1, 0, leading: true, deltaMs: 100), 100);
    final original = service.timeline.tracks[1].clips.single;
    final originalSong = (original.source as TrackerSource).song;
    await tester.pumpAndSettle();

    Future<AdvancedTrackerTester> openClip() async {
      await tester.tap(find.text('🎹'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open in editor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final screen = find.byType(AdvancedTrackerScreen);
      if (find.byType(BottomSheet).evaluate().isNotEmpty) {
        Navigator.of(tester.element(screen)).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      return tester.state<State<AdvancedTrackerScreen>>(screen)
          as AdvancedTrackerTester;
    }

    var tracker = await openClip();
    tracker.debugMidiInput.send(
      const MidiMessage(kind: MidiMessageKind.noteOn, data1: 64, data2: 100),
    );
    await tester.pump();
    expect(tracker.noteCount, 2);
    expect(originalSong.engine.cellAt(0, 0).midi, isNull);

    Navigator.of(tester.element(find.byType(AdvancedTrackerScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(service.timeline.tracks[1].clips.single, same(original));

    tracker = await openClip();
    expect(tracker.noteCount, 1);
    tracker.debugMidiInput.send(
      const MidiMessage(kind: MidiMessageKind.noteOn, data1: 67, data2: 100),
    );
    await tester.pump();
    tracker.sendToDaw();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final edited = service.timeline.tracks[1].clips.single;
    expect((edited.source as TrackerSource).song.engine.cellAt(0, 0).midi, 67);
    expect(edited.startMs, original.startMs);
    expect(edited.trimStartMs, original.trimStartMs);
    expect(service.clipCount, 1);
    service.undo();
    expect(
      service.timeline.tracks[1].clips.single.source,
      same(original.source),
    );
    expect(originalSong.engine.cellAt(0, 0).midi, isNull);
  });

  testWidgets('a blank Score lands on the chosen lane at the playhead',
      (tester) async {
    await _pumpDaw(tester);
    final service = tester.element(find.byType(DawScreen)).read<DawService>();
    service.setBpm(150);
    final daw = _daw(tester);
    daw.seekTo(2400);
    await tester.pump();

    await tester.tap(find.text('B').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('daw-lane-new-score')));
    await tester.pumpAndSettle();
    final finder = find.byType(CompositionWorkshopScreen);
    final score = tester.state<State<CompositionWorkshopScreen>>(finder)
        as CompositionWorkshopTester;
    expect(score.noteCount, 0);
    final keys = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    keys.onKeyTap!(65);
    await tester.pump();
    expect(score.noteCount, 1);
    expect(service.clipCount, 0);

    score.sendToDaw();
    await tester.pumpAndSettle();
    final clip = service.timeline.tracks[1].clips.single;
    expect(clip.startMs, 2400);
    expect((clip.source as ScoreSource).quarterMs, 400);
    expect(service.timeline.tracks.first.clips, isEmpty);
    service.undo();
    expect(service.clipCount, 0);
    service.redo();
    expect(service.trimClipEdge(1, 0, leading: true, deltaMs: 100), 100);
    final trimmed = service.timeline.tracks[1].clips.single;
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('daw-clip-1-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open in editor'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(ListTile, 'Score Workshop'),
    );
    await tester.pumpAndSettle();
    final reopened = tester.state<State<CompositionWorkshopScreen>>(finder)
        as CompositionWorkshopTester;
    expect(reopened.noteCount, 1);
    tester.widget<PianoKeyboard>(find.byType(PianoKeyboard)).onKeyTap!(69);
    await tester.pump();
    expect(reopened.noteCount, 2);
    reopened.sendToDaw();
    await tester.pumpAndSettle();

    final edited = service.timeline.tracks[1].clips.single;
    expect(edited.startMs, trimmed.startMs);
    expect(edited.trimStartMs, trimmed.trimStartMs);
    expect((edited.source as ScoreSource).quarterMs, 400);
    service.undo();
    expect(
      service.timeline.tracks[1].clips.single.source,
      same(trimmed.source),
    );
  });

  testWidgets('a plain audio clip offers no way back — nothing to hand back',
      (tester) async {
    // The other half of the rule: a bounced/imported waveform is NOT notes, so
    // offering "Open in editor" there would promise a conversion we would have
    // to invent. Transcription stays an explicit, separate feature.
    //
    // ⚠ This used to use a demo BEAT as the stand-in for "plain audio", which
    // was true when a drum clip had no way home. C2 gave it one (it still holds
    // its grid, so going back is exact retrieval), so the fixture had to become
    // what the test actually describes: a real waveform, which has no model to
    // hand to anything.
    await _pumpDaw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    service.addClip(SampleSource(_tone(kDawSampleRate * 2)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('🎵'));
    await tester.pumpAndSettle();
    expect(find.text('Open in editor'), findsNothing);
  });

  testWidgets('copy and paste selected clips preserves lane timing',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw
      ..addDemoBeat()
      ..addDemoTune();
    daw.seekTo(10000);
    await tester.pump();

    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy selected clips'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Paste clips at playhead'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(2));
    expect(service.timeline.tracks[1].clips, hasLength(2));
    expect(service.clipStartMs(0, 1), closeTo(10000, 0.1));
    expect(service.clipStartMs(1, 1), closeTo(12000, 0.1));
    expect(find.byTooltip('Deselect clip for FX'), findsNWidgets(2));
  });

  testWidgets('cut selected clips removes them and keeps paste available',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw
      ..addDemoBeat()
      ..addDemoTune();
    daw.seekTo(9000);
    await tester.pump();

    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cut selected clips'));
    await tester.pumpAndSettle();
    expect(service.timeline.tracks[0].clips, isEmpty);
    expect(service.timeline.tracks[1].clips, isEmpty);

    await tester.tap(find.byTooltip('Paste clips at playhead'));
    await tester.pumpAndSettle();
    expect(service.timeline.tracks[0].clips, hasLength(1));
    expect(service.timeline.tracks[1].clips, hasLength(1));
    expect(service.clipStartMs(0, 0), closeTo(9000, 0.1));
    expect(service.clipStartMs(1, 0), closeTo(11000, 0.1));
  });

  testWidgets('range FX splits and effects the marked clip segment',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Range 0.25-0.75 s'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Effect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distortion').last);
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(3));
    expect(service.clipEffects(0, 0), isEmpty);
    expect(service.clipEffects(0, 1).single.type, DawClipEffectType.distortion);
    expect(service.clipEffects(0, 2), isEmpty);
  });

  testWidgets('range gain splits and scales the marked clip segment',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Range Gain'));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(3));
    expect(service.clipGain(0, 0), closeTo(1, 1e-9));
    expect(service.clipGain(0, 1), closeTo(0.5, 1e-9));
    expect(service.clipGain(0, 2), closeTo(1, 1e-9));
  });

  testWidgets('track automation writes gain ramp points over the marked range',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Track Auto'));
    await tester.pumpAndSettle();
    expect(find.text('Track Automation'), findsOneWidget);
    expect(find.text('Start 100%'), findsOneWidget);
    expect(find.text('End 50%'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].gainAutomation, hasLength(2));
    expect(service.timeline.tracks[0].gainAutomation.first.ms, 250);
    expect(service.timeline.tracks[0].gainAutomation.last.ms, 750);
    expect(
      service.timeline.tracks[0].gainAutomation.last.value,
      closeTo(0.5, 1e-9),
    );
    expect(service.timeline.tracks[1].gainAutomation, hasLength(2));
  });

  testWidgets('range fade applies a curve to the marked clip segment',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Range Fade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fade In Exponential'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(3));
    expect(service.clipFadeInMs(0, 0), 0);
    expect(service.clipFadeInMs(0, 1), closeTo(500, 0.1));
    expect(service.clipFadeInCurve(0, 1), DawFadeCurve.exponential);
    expect(service.clipFadeInMs(0, 2), 0);
  });

  testWidgets('range mute silences only the marked clip segment',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Range Mute'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mute'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(3));
    expect(service.timeline.tracks[0].clips[0].muted, isFalse);
    expect(service.timeline.tracks[0].clips[1].muted, isTrue);
    expect(service.timeline.tracks[0].clips[2].muted, isFalse);
  });

  testWidgets('Split cuts a clip in two at the playhead', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.clipCount, 1);

    // Put the playhead inside the clip, then open the inspector.
    daw.seekTo(daw.clipDurationMs(0, 0) / 2);
    await tester.pump();
    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();

    // Tap Split → the one clip becomes two.
    await tester.tap(find.text('Split'));
    await tester.pumpAndSettle();
    expect(daw.clipCount, 2);
  });

  testWidgets('Reverse bakes the clip to a backwards take', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.isClipFrozen(0, 0), isFalse); // a live DrumSource

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reverse'));
    await tester.pumpAndSettle();

    expect(daw.clipCount, 1); // reverse replaces in place
    expect(daw.isClipFrozen(0, 0), isTrue); // now a baked SampleSource take
  });

  testWidgets('Trim silence is reachable from the inspector and bakes',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.isClipFrozen(0, 0), isFalse);

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    final item = find.text('Trim silence');
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();

    expect(daw.clipCount, 1); // edits in place
    expect(daw.isClipFrozen(0, 0), isTrue); // now a baked take
  });

  testWidgets('Amplify… opens a dB dialog and bakes on Apply', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    final item = find.text('Amplify…');
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();

    expect(find.text('+3.0 dB'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(daw.clipCount, 1);
    expect(daw.isClipFrozen(0, 0), isTrue);
  });

  testWidgets('Crop to range keeps only the marked segment', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();

    final menu = find.text('Range Edit');
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crop to range'));
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, hasLength(1));
    expect(service.clipStartMs(0, 0), closeTo(250, 0.1));
    expect(service.clipDurationMs(0, 0), closeTo(500, 0.1));
  });

  testWidgets('the inspector reports the clip\'s measured level',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();

    // The stats line reads "<n.nn> s · mono · peak -x.x dBFS · RMS -y.y dBFS".
    final stats = find.textContaining('dBFS');
    expect(stats, findsOneWidget);
    final text = tester.widget<Text>(stats).data!;
    expect(text, contains('peak'));
    expect(text, contains('RMS'));
    expect(text, contains(' s · ')); // duration first

    // And it agrees with the service's own measurement.
    final s = daw.clipStats(0, 0);
    expect(text, contains(s.peakDb.toStringAsFixed(1)));
  });

  testWidgets('Generate… builds a tone clip on its own new lane',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final tracksBefore = daw.trackCount;
    expect(daw.clipCount, 0);

    final button = find.text('Generate…');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    // Default is a 440 Hz sine, 2.0 s.
    expect(find.text('Frequency 440 Hz'), findsOneWidget);
    expect(find.text('Length 2.0 s'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(daw.clipCount, 1);
    expect(daw.trackCount, tracksBefore + 1); // its own lane
    final stats = daw.clipStats(tracksBefore, 0);
    expect(stats.durationMs, closeTo(2000, 1));
    expect(stats.peak, closeTo(0.5, 0.01));
  });

  testWidgets('zoom in/out/fit rescale the timeline', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    final base = daw.pxPerSecond;

    await tester.ensureVisible(find.text('Fit'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(daw.pxPerSecond, greaterThan(base));

    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pumpAndSettle();
    expect(daw.pxPerSecond, closeTo(base, 1e-9)); // back where it started

    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pumpAndSettle();
    expect(daw.pxPerSecond, lessThan(base));

    // Fit sizes the arrangement to the viewport rather than to a step.
    await tester.tap(find.text('Fit'));
    await tester.pumpAndSettle();
    expect(daw.pxPerSecond, greaterThan(0));
  });

  testWidgets('a marked range turns loop into a loop-the-selection',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.loopsMarkedRange, isFalse); // no range, no loop

    daw.seekTo(250);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(750);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();
    expect(daw.loopsMarkedRange, isFalse); // range marked, loop still off

    daw.toggleLoop();
    await tester.pump();
    expect(daw.loopsMarkedRange, isTrue); // both → the range is the loop

    daw.toggleLoop();
    await tester.pump();
    expect(daw.loopsMarkedRange, isFalse);
  });

  testWidgets(
      'looping a marked range wraps at the range end, not the arrangement end',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.clipDurationMs(0, 0), greaterThan(900)); // room to loop inside

    daw.seekTo(200);
    await tester.pump();
    await tester.tap(find.text('Mark In'));
    await tester.pumpAndSettle();
    daw.seekTo(600);
    await tester.pump();
    await tester.tap(find.text('Mark Out'));
    await tester.pumpAndSettle();
    daw.toggleLoop();
    await tester.pump();

    daw.play();
    await tester.pump();
    // Run past the range end but well short of the arrangement end: the
    // playhead must have wrapped back inside the range rather than run on.
    await tester.pump(const Duration(milliseconds: 800));
    expect(daw.isPlaying, isTrue);
    expect(daw.playheadMs, lessThan(700));

    daw.stop();
  });

  testWidgets('the level meter reads 0 when stopped and rises when playing',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    expect(daw.playbackLevel.peak, 0); // stopped → nothing sounding

    daw.play();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final level = daw.playbackLevel;
    expect(level.peak, greaterThan(0));
    expect(level.rms, greaterThan(0));
    expect(level.rms, lessThanOrEqualTo(level.peak)); // RMS can't exceed peak

    daw.stop();
    await tester.pump();
    expect(daw.playbackLevel.peak, 0);
  });

  testWidgets('markers can be added at the playhead and shown on the ruler',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat();
    await tester.pump();

    daw.seekTo(400);
    await tester.pump();

    final menu = find.text('Markers');
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add marker'));
    await tester.pumpAndSettle();

    // By KEY: the screen hosts the shared transport bar now, which has a tempo
    // field, so `byType(TextField)` names two things.
    await tester.enterText(
      find.byKey(const ValueKey('daw-marker-name')),
      'chorus',
    );
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(service.markers, hasLength(1));
    expect(service.markers.single.label, 'chorus');
    expect(service.markers.single.ms, closeTo(400, 1));
    // And the flag is drawn on the ruler.
    expect(find.text('chorus'), findsOneWidget);
  });

  testWidgets('a clip can be moved to another lane from the inspector',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addDemoBeat(); // lane A
    await tester.pump();
    expect(service.timeline.tracks[0].clips, hasLength(1));

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    final move = find.text('Move to lane');
    await tester.ensureVisible(move);
    await tester.pumpAndSettle();
    await tester.tap(move);
    await tester.pumpAndSettle();
    await tester.tap(find.text('B').last); // the other lane
    await tester.pumpAndSettle();

    expect(service.timeline.tracks[0].clips, isEmpty);
    expect(service.timeline.tracks[1].clips, hasLength(1));
    expect(daw.clipCount, 1); // moved, not copied

    service.undo();
    await tester.pump();
    expect(service.timeline.tracks[0].clips, hasLength(1));
  });

  testWidgets('the export dialog can target one track as a stem',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    // The source dropdown ("Full mix") is separate from the time-window
    // segments ("Whole length" / "Marked range").
    expect(find.text('Full mix'), findsOneWidget);
    expect(find.text('Whole length'), findsOneWidget);

    // Pick the first lane instead of the mix.
    await tester.tap(find.text('Full mix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Only: A').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('This track:'), findsOneWidget);
  });

  testWidgets('the export dialog offers batch stems, and per selection',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    // Nothing selected in the gutter → the action offers every lane.
    expect(find.text('All as stems'), findsOneWidget);
    expect(find.text('Selected as stems'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a stem holds one lane and skips the master limiter',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    final stem = daw.bakeTrack(0);
    expect(stem, isNotEmpty);
    // The only lane with content, so its stem covers the whole arrangement.
    expect(stem.length, daw.debugBakeLength());
    expect(daw.bakeTrack(1), isEmpty); // the empty lane stems to nothing
  });

  testWidgets('a recorded take lands on its own new lane', (tester) async {
    // The mic can't run under the headless binding, so the capture itself is
    // injected; what's under test is the placement and that it's undoable.
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    final tracksBefore = daw.trackCount;
    expect(daw.isRecording, isFalse);
    expect(find.text('Record'), findsOneWidget);

    daw.debugAddRecordedClip(_tone(kDawSampleRate ~/ 2)); // 500 ms
    await tester.pump();

    expect(daw.clipCount, 1);
    expect(daw.trackCount, tracksBefore + 1);
    expect(daw.clipDurationMs(tracksBefore, 0), closeTo(500, 2));
    // It carries the short anti-click fade the generator's clips get.
    expect(service.clipFadeInMs(tracksBefore, 0), greaterThan(0));

    service.undo();
    await tester.pump();
    expect(daw.clipCount, 0);
  });

  testWidgets('an empty recording is ignored', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.debugAddRecordedClip(Float64List(0));
    await tester.pump();
    expect(daw.clipCount, 0);
  });

  testWidgets('Spectrum opens a spectrogram of the clip', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    final item = find.text('Spectrum');
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();

    expect(find.byType(CustomPaint), findsWidgets);
    // The legend states the axes, so the picture isn't just colours.
    expect(find.textContaining('kHz'), findsOneWidget);
    expect(find.textContaining('dBFS'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kHz'), findsNothing);
  });

  testWidgets('Faster resamples the clip to a shorter baked take',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    final before = daw.clipDurationMs(0, 0);

    await tester.tap(find.text('🥁'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Faster'));
    await tester.pumpAndSettle();

    expect(daw.isClipFrozen(0, 0), isTrue); // baked take
    expect(daw.clipDurationMs(0, 0), closeTo(before / 2, before * 0.1)); // ~½
  });

  testWidgets('the snap toggle flips snapping and a ruler labels the timeline',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    // The time ruler labels seconds (0s at the origin).
    expect(find.text('0s'), findsOneWidget);
    expect(find.text('1s'), findsWidgets);

    // The grid button toggles snapping.
    expect(daw.snapOn, isFalse);
    await tester.tap(find.byTooltip('Snap to grid'));
    await tester.pump();
    expect(daw.snapOn, isTrue);
  });

  testWidgets('undo/redo reverse and replay edits', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    expect(daw.canUndo, isFalse);

    daw.addDemoBeat();
    daw.addDemoTune();
    await tester.pump();
    expect(daw.clipCount, 2);
    expect(daw.canUndo, isTrue);

    daw.undo();
    await tester.pump();
    expect(daw.clipCount, 1);

    daw.redo();
    await tester.pump();
    expect(daw.clipCount, 2);
  });

  testWidgets('clear empties every track', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    daw.addDemoTune();
    await tester.pump();
    expect(daw.clipCount, 2);

    daw.clear();
    await tester.pump();
    expect(daw.clipCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('touch multi-select via clip checkboxes + batch delete',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    daw.addDemoTune();
    await tester.pumpAndSettle();
    expect(daw.clipCount, 2);

    // Tap each clip's on-box selection checkbox (a touch target). Track headers
    // have their own checkbox, so target the clip one by tooltip; after the
    // first is selected its tooltip flips, so the remaining clip is next.
    expect(find.byTooltip('Select clip for FX'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Deselect clip for FX'), findsNWidgets(2));

    // Batch-delete the selection from the toolbar removes both clips.
    await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
    await tester.pumpAndSettle();
    expect(daw.clipCount, 0);
  });

  testWidgets('keyboard: Space toggles play, Delete removes selected clips',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    daw.addDemoTune();
    await tester.pumpAndSettle();

    // Space starts playback (use pump, not pumpAndSettle — the ticker runs).
    expect(daw.isPlaying, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(daw.isPlaying, isTrue);
    // Space again stops it.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(daw.isPlaying, isFalse);

    // Select both clips, then Delete removes them.
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select clip for FX').first);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(daw.clipCount, 0);
  });

  testWidgets("an imported sample's licence reaches the export gate",
      (tester) async {
    // The end-to-end SA-propagation path: a share-alike sample is imported,
    // its licence rides in on the clip, and the export dialog says the whole
    // mix is now share-alike. If provenance is dropped anywhere along here,
    // the obligation leaves the app silently.
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );

    daw.addSampleClip(
      SampleClip(
        name: 'Auld Lang Syne (DE)',
        sampleRate: kDawSampleRate,
        pcm: _tone(kDawSampleRate ~/ 4),
        source: 'Kinder wollen singen',
        license: 'CC-BY-SA-4.0',
        sourceUrl: 'https://www.kinder-wollen-singen.de',
      ),
    );
    await tester.pump();

    final ob = service.licenseObligations();
    expect(ob.requiresShareAlike, isTrue);
    expect(ob.shareAlikeLicense, 'CC BY-SA 4.0');
    expect(ob.hasProblem, isFalse); // SA is exportable, just infectious

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('the whole of it is licensed CC BY-SA 4.0'),
      findsOneWidget,
    );
    // Exportable — the notice informs, it doesn't block.
    expect(find.text('Choose format'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('an unlicensed import carries no obligation', (tester) async {
    // A file off the user's own disk declares nothing and owes nothing.
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addSampleClip(
      SampleClip(
        name: 'my recording',
        sampleRate: kDawSampleRate,
        pcm: _tone(1000),
      ),
    );
    await tester.pump();
    expect(service.licenseObligations().isClear, isTrue);
    expect(service.timeline.tracks.last.clips.single.provenance, isNull);
  });

  testWidgets('NC material blocks the export outright', (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    final service = Provider.of<DawService>(
      tester.element(find.byType(DawScreen)),
      listen: false,
    );
    daw.addSampleClip(
      SampleClip(
        name: 'IDMT eval loop',
        sampleRate: kDawSampleRate,
        pcm: _tone(kDawSampleRate ~/ 4),
        license: 'CC-BY-NC-4.0',
      ),
    );
    await tester.pump();
    expect(service.licenseObligations().hasProblem, isTrue);

    await tester.tap(find.byTooltip('Export sound'));
    await tester.pumpAndSettle();
    // WS-X6 — the download button now opens the one export door; the audio
    // dialog these tests are about is behind its "Mix" option.
    await tester.tap(find.text('Mix'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cannot export'), findsOneWidget);
    // The gate must actually refuse, not merely warn.
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Choose format'),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a My Samples clip is arranged, resampled to the timeline rate',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);

    // 0.5 s at HALF the timeline rate → after resampling it should bake to
    // ~0.5 s at the timeline rate (twice as many samples as the source).
    const half = kDawSampleRate ~/ 2;
    final src = Float64List.fromList([
      for (var i = 0; i < half ~/ 2; i++)
        0.3 * math.sin(2 * math.pi * 220 * i / half),
    ]);
    daw.addSampleClip(
      SampleClip(name: 'zap', sampleRate: half, pcm: src),
    );

    expect(daw.clipCount, 1);
    expect(daw.trackCount, greaterThan(2)); // landed on a fresh lane
    // The bake spans the resampled clip: ~2x the source length (half-rate → full).
    expect(daw.debugBakeLength(), greaterThan(src.length));
  });

  testWidgets('the playhead advances during play and resets on stop',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat(); // gives the arrangement some length
    await tester.pump();

    expect(daw.playheadMs, 0);
    daw.play();
    expect(daw.isPlaying, isTrue);

    // The Ticker drives the playhead off its own elapsed, so tester.pump
    // advances it deterministically (no wall-clock). The first frame after
    // start() establishes the baseline (elapsed 0); it grows after that.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(daw.playheadMs, greaterThan(0));
    final mid = daw.playheadMs;
    await tester.pump(const Duration(milliseconds: 250));
    expect(daw.playheadMs, greaterThan(mid)); // it moved forward

    daw.stop();
    expect(daw.isPlaying, isFalse);
    expect(daw.playheadMs, 0); // reset
  });

  testWidgets('playback auto-stops when the playhead reaches the end',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();
    daw.play();

    // Pump well past the arrangement length; the ticker should trip stop().
    await tester.pump(); // baseline frame
    await tester.pump(const Duration(seconds: 30));
    expect(daw.isPlaying, isFalse);
    expect(daw.playheadMs, 0);
  });

  testWidgets('loop keeps playing past the end instead of stopping',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    expect(daw.loopOn, isFalse);
    daw.toggleLoop();
    expect(daw.loopOn, isTrue);

    daw.play();
    await tester.pump(); // baseline
    // Pump well past the arrangement length: without loop it would stop; with
    // loop it restarts and is still playing.
    await tester.pump(const Duration(seconds: 20));
    expect(daw.isPlaying, isTrue);

    daw.stop();
    expect(daw.isPlaying, isFalse);
  });

  testWidgets('seekTo moves the playhead and playback starts from it',
      (tester) async {
    await _pumpDaw(tester);
    final daw = _daw(tester);
    daw.addDemoBeat();
    await tester.pump();

    // Click-to-seek (via the seam): the resting playhead moves to the marker.
    daw.seekTo(400);
    await tester.pump();
    expect(daw.playheadMs, 400);

    // Playback begins from the marker (not 0), so after a baseline frame the
    // playhead is already at/after the seek point.
    daw.play();
    await tester.pump(); // ticker baseline
    expect(daw.playheadMs, greaterThanOrEqualTo(400));

    // Stop rests back at the marker, not 0.
    daw.stop();
    expect(daw.playheadMs, 400);
  });
}
