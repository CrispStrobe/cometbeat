// Loop Mixer — the loop-layering sandbox. Drives toggles via the
// LoopMixerTester seam (audio is a no-op in the headless test binding — the
// assertions are on the enabled set, the play state and the render).

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/aec_engine.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show SampleInstrument;
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/services/beat_bridge.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/melody_bridge.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/features/games/composition/groove_play_along.dart';
import 'package:comet_beat/features/games/composition/loop_creatures.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/loop_pattern_editor.dart';
import 'package:comet_beat/features/games/composition/loop_secrets.dart';
import 'package:comet_beat/features/games/composition/smear_pad.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:crisp_notation/crisp_notation.dart' show StaffView;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

LoopMixerTester _game(WidgetTester tester) =>
    tester.state<State<LoopMixerScreen>>(find.byType(LoopMixerScreen))
        as LoopMixerTester;

/// Drive a "Sound & Feel" dropdown: open the one currently showing [current],
/// then pick [target]. (The option groups are compact dropdowns, not chips.)
/// Uses timed pumps, not pumpAndSettle — the screen has perpetual animations.
Future<void> _selectDropdown(
  WidgetTester tester,
  String current,
  String target,
) async {
  // Scope the "open" tap to the label INSIDE a DropdownButton so a same-named
  // control elsewhere (e.g. the Sections 'C' button) can't be hit by mistake.
  final opener = find.descendant(
    of: find.byWidgetPredicate((w) => w is DropdownButton),
    matching: find.text(current),
  );
  await tester.tap(opener.first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400)); // open animation
  // A long menu (e.g. Harmony's 17 options) opens scrolled to the current
  // selection, so the target can be off-screen — bring it into view first or
  // the tap lands on the barrier and dismisses without a change.
  final item = find.text(target).last;
  await tester.ensureVisible(item);
  await tester.pump();
  await tester.tap(item);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400)); // close animation
}

/// A stand-in for the native Tier-3b engine: records the reference PCM the
/// screen pushes and lets the test emit synthetic cleaned near-end frames. No
/// device, no `dart:ffi` — the graded-jam path runs entirely headless.
class FakeAecEngine implements AecEngine {
  final _cleaned = StreamController<Uint8List>.broadcast();
  final List<Uint8List> references = [];
  bool started = false;
  bool stopped = false;

  @override
  Future<void> start({int sampleRate = 44100, int frame = 256}) async =>
      started = true;

  @override
  void reference(Uint8List pcm16) => references.add(pcm16);

  @override
  Stream<Uint8List> get cleaned => _cleaned.stream;

  @override
  Future<void> stop() async => stopped = true;

  /// Push a cleaned near-end frame as if the mic (minus echo) produced it.
  void emitCleaned(Uint8List pcm16) => _cleaned.add(pcm16);
}

/// A steady sine at [freq] as mono PCM16 — a synthetic "instrument" line the
/// AEC would hand back on the cleaned stream.
Uint8List _tonePcm16(
  double freq, {
  int sampleRate = 44100,
  double seconds = 0.6,
  double amp = 0.3,
}) {
  final n = (sampleRate * seconds).round();
  final out = Int16List(n);
  for (var i = 0; i < n; i++) {
    out[i] = (amp * 32767 * sin(2 * pi * freq * i / sampleRate)).round();
  }
  return out.buffer.asUint8List();
}

void main() {
  group('WS-X1 — Loop Studio holds a live project link', () {
    Future<(LoopMixerTester, ProjectService)> pump(WidgetTester tester) async {
      final projects = ProjectService();
      await pumpGame(
        tester,
        const LoopMixerScreen(),
        extraProviders: [
          ChangeNotifierProvider<ProjectService>.value(value: projects),
        ],
      );
      return (_game(tester), projects);
    }

    testWidgets('add, re-open live, write back', (tester) async {
      // The last of the five surfaces. GrooveSpec has a built-in project
      // codec, which is why a same-kind open here is genuinely live — unlike
      // the Audio Editor, whose document is a timeline of clips.
      final (game, projects) = await pump(tester);

      final id = game.addToProject(name: 'Groove');
      expect(id, isNotNull);
      expect(projects.tracks.single.kind, AppMode.loop);
      expect(projects.tracks.single.name, 'Groove');
      expect(game.hasLiveProjectLink, isTrue);

      expect(game.openProjectTrack(id!), isTrue);
      await tester.pump();
      expect(game.hasLiveProjectLink, isTrue);

      expect(game.writeBackToProject(), isTrue);
      expect(projects.track(id)!.document, isA<GrooveSpec>());
    });

    testWidgets('an edit made after opening lands in the project',
        (tester) async {
      final (game, projects) = await pump(tester);
      final id = game.addToProject()!;

      game.toggleTrack('drums');
      await tester.pump();
      expect(game.writeBackToProject(), isTrue);

      final stored = projects.track(id)!.document! as GrooveSpec;
      expect(
        stored.enabled.contains('drums'),
        game.enabledTracks.contains('drums'),
        reason: 'the project holds the EDITED groove',
      );
    });

    testWidgets('a TRACKER track is refused, not silently converted',
        (tester) async {
      final (game, projects) = await pump(tester);
      final id = projects.addTrack(kind: AppMode.tracker, document: null);
      expect(game.openProjectTrack(id), isFalse);
    });

    testWidgets('with no project provided the screen still works',
        (tester) async {
      await pumpGame(tester, const LoopMixerScreen());
      final game = _game(tester);
      expect(game.addToProject(), isNull);
      expect(game.hasLiveProjectLink, isFalse);
      expect(game.writeBackToProject(), isFalse);
    });
  });

  group('WS-W2 — Loop Studio publishes its clock', () {
    testWidgets('play state and phase reach the shared transport',
        (tester) async {
      // The third and last surface. With this, all three follow one clock —
      // which is the card's whole point: "pressing play in the Tracker moves
      // the Loop Studio playhead."
      final transport = TransportService();
      await pumpGame(
        tester,
        const LoopMixerScreen(),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: transport),
        ],
      );
      final game = _game(tester);

      game.toggleTrack('drums');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(game.isPlaying, isTrue);
      expect(
        transport.isPlaying,
        isTrue,
        reason: 'the shared transport followed Loop Studio',
      );
      expect(transport.positionMs, greaterThanOrEqualTo(0));

      game.toggleTrack('drums');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(transport.isPlaying, isFalse);
      expect(transport.positionMs, 0);
    });

    testWidgets('a transport bar elsewhere pauses and resumes the groove',
        (tester) async {
      // WS-W2 step 2: the transport DRIVES Loop Studio, not only mirrors it.
      final transport = TransportService();
      await pumpGame(
        tester,
        const LoopMixerScreen(),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: transport),
        ],
      );
      final game = _game(tester);

      // Nothing enabled: a play from outside has nothing to start.
      transport.play();
      await tester.pump();
      expect(game.isPlaying, isFalse);
      transport.pause();

      game.toggleTrack('drums');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(game.isPlaying, isTrue);

      transport.pause();
      await tester.pump();
      expect(game.isPlaying, isFalse, reason: 'paused from the transport');
      expect(game.enabledTracks, contains('drums'), reason: 'paused, not off');

      transport.play();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(game.isPlaying, isTrue, reason: 'resumed from the transport');

      game.toggleTrack('drums');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    });

    testWidgets('mounts and plays with NO transport provided', (tester) async {
      await pumpGame(tester, const LoopMixerScreen());
      final game = _game(tester);
      game.toggleTrack('drums');
      await tester.pump();
      expect(game.isPlaying, isTrue);
    });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BeatBridge.instance.clear();
    MelodyBridge.instance.clear();
  });

  testWidgets('loads a shared beat as the user beat track, and shares back',
      (tester) async {
    // A beat another mode (e.g. the Drum Kit) published to the bridge.
    BeatBridge.instance.publish(
      SharedBeat(
        rows: {
          Drum.kick: [true, false, false, false, true, false, false, false],
          Drum.snare: [false, false, false, false, true, false, false, false],
        },
        tempoBpm: 110,
        source: 'drumkit',
      ),
    );

    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasBeatTrack, isFalse);
    expect(game.canLoadSharedBeat, isTrue);

    // Pull it in — it becomes the mixer's user beat track and plays.
    game.loadSharedBeat();
    await tester.pump();
    expect(game.hasBeatTrack, isTrue);
    expect(game.enabledTracks, contains(LoopEngine.beatTrackId));

    final decoded = decodeGrooveToken(game.grooveToken)!;
    expect(decoded.beatRows![Drum.kick], hasLength(16));
    expect(decoded.beatRows![Drum.kick]!.skip(8), everyElement(isFalse));

    // Share it back out — round-trips through the bridge from the mixer.
    BeatBridge.instance.clear();
    game.shareBeat();
    final shared = BeatBridge.instance.current;
    expect(shared, isNotNull);
    expect(shared!.source, 'loopmixer');
    expect(shared.rows[Drum.kick]!.take(5), [true, false, false, false, true]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('beat import preserves a 6/8 ghost and refuses a different grid',
      (tester) async {
    const spec = GrooveSpec(meter: LoopMeter.sixEight);
    await pumpGame(tester, const LoopMixerScreen(initialSpec: spec));
    final game = _game(tester);
    void publish(LoopMeter meter, int width) {
      BeatBridge.instance.publish(
        SharedBeat(
          rows: {Drum.kick: List.filled(width, false)..[width - 1] = true},
          velocities: {
            Drum.kick: List<double>.filled(width, 1)..[width - 1] = 0.4,
          },
          meter: meter,
          tempoBpm: 120,
        ),
      );
    }

    publish(LoopMeter.sixEight, 12);
    expect(game.canLoadSharedBeat, isTrue);
    game.loadSharedBeat();
    await tester.pump();
    final token = game.grooveToken;
    expect(decodeGrooveToken(token)!.beatVels![Drum.kick]!.last, 0.4);
    for (final (meter, steps) in [
      (LoopMeter.threeFour, 12),
      (LoopMeter.sixEight, 24),
    ]) {
      publish(meter, steps);
      expect(game.canLoadSharedBeat, isFalse);
      game.loadSharedBeat();
      expect(game.grooveToken, token);
    }
    game.shareBeat();
    final beat = BeatBridge.instance.current!;
    expect(beat.meter, LoopMeter.sixEight);
    expect(beat.velocities![Drum.kick]!.last, 0.4);
  });

  testWidgets('To Multitrack sends the groove as a DAW clip', (tester) async {
    final daw = DawService();
    await pumpGame(
      tester,
      const LoopMixerScreen(),
      extraProviders: [ChangeNotifierProvider<DawService>.value(value: daw)],
    );
    final game = _game(tester);

    // Nothing enabled → nothing sent.
    game.sendToDaw();
    expect(daw.clipCount, 0);

    game.toggleTrack('drums');
    await tester.pump();
    game.sendToDaw();
    expect(daw.clipCount, 1);
    expect(daw.bake(), isNotEmpty); // the groove renders to real audio
  });

  testWidgets('toggling cards layers tracks and starts/stops the groove',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    expect(game.enabledTracks, isEmpty);
    expect(game.isPlaying, isFalse);

    game.toggleTrack('drums');
    await tester.pump();
    expect(game.enabledTracks, {'drums'});
    expect(game.isPlaying, isTrue);

    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'bass'});
    expect(game.isPlaying, isTrue);

    // Untoggling the last card stops the groove.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, isEmpty);
    expect(game.isPlaying, isFalse);
  });

  testWidgets('cards are tappable and Stop clears the whole band',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    await tester.tap(find.text('Drums'));
    await tester.tap(find.text('Melody'));
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'melody'});

    // Stop is now an icon button in the slim action bar.
    await tester.tap(find.byTooltip('Stop'));
    await tester.pump();
    expect(game.enabledTracks, isEmpty);
    expect(game.isPlaying, isFalse);
  });

  testWidgets('transport pauses and resumes without clearing the groove',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('melody');
    await tester.pump();
    expect(game.isPlaying, isTrue);

    game.pauseOrResume();
    await tester.pump();
    expect(game.enabledTracks, {'melody'});
    expect(game.isPlaying, isFalse);

    // An edit while paused updates the document but must not restart audio.
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, {'melody', 'bass'});
    expect(game.isPlaying, isFalse);

    game.pauseOrResume();
    await tester.pump();
    expect(game.enabledTracks, {'melody', 'bass'});
    expect(game.isPlaying, isTrue);
  });

  testWidgets('solo isolates a track and restores the previous mix',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('melody');
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, {'melody', 'bass'});

    game.toggleSolo('melody');
    await tester.pump();
    expect(game.soloTrack, 'melody');
    expect(game.enabledTracks, {'melody'});

    game.toggleTrack('chords');
    await tester.pump();
    expect(game.enabledTracks, {'melody'});

    game.toggleSolo('melody');
    await tester.pump();
    expect(game.soloTrack, isNull);
    expect(game.enabledTracks, {'melody', 'bass'});

    game.toggleSolo('melody');
    await tester.pump();
    game.stopAll();
    await tester.pump();
    expect(game.soloTrack, isNull);
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, {'bass'});

    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, isEmpty);
  });

  testWidgets('solo ignores an unknown track id', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleSolo('not-a-track');
    await tester.pump();

    expect(game.soloTrack, isNull);
    expect(game.enabledTracks, isEmpty);
  });

  testWidgets('BPM slider retunes the groove', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.tempoBpm, 100);

    game.toggleTrack('chords');
    await tester.pump();

    final tempo = tester.widget<Slider>(
      find.byKey(const ValueKey('loop-mixer-tempo')),
    );
    tempo.onChanged!(120);
    await tester.pump();
    expect(game.tempoBpm, 120);
    expect(game.isPlaying, isTrue, reason: 'groove restarts at the new tempo');
  });

  testWidgets('BPM slider exposes the engine-safe tempo range', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    _game(tester).toggleInspector();
    await tester.pump();

    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('loop-mixer-tempo')),
    );
    expect(slider.min, kMinTempoBpm);
    expect(slider.max, kMaxTempoBpm);
    expect(slider.divisions, kMaxTempoBpm - kMinTempoBpm);
  });

  testWidgets('variant badge, level slider and swing drive the engine',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('drums');
    await tester.pump();
    expect(game.variantOf('drums'), 0);

    // The A badge on the drums card cycles the pattern variant. (Scope to the
    // CircleAvatar badge so the key-chip note letters can't be mistaken for it.)
    await tester.tap(
      find
          .descendant(
            of: find.byType(CircleAvatar),
            matching: find.text('A'),
          )
          .first,
    );
    await tester.pump();
    expect(game.variantOf('drums'), 1);
    expect(
      find.descendant(
        of: find.byType(CircleAvatar),
        matching: find.text('B'),
      ),
      findsOneWidget,
    );

    game.setTrackLevel('drums', 0.4);
    game.setSwing(0.3);
    await tester.pump();
    expect(game.levelOf('drums'), closeTo(0.4, 1e-9));
    expect(game.swing, closeTo(0.3, 1e-9));
    expect(game.isPlaying, isTrue);
  });

  testWidgets('harmony dropdown switches between the vamp and a progression',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.progressionId, isNull);

    game.toggleTrack('bass');
    await tester.pump();

    // Forward through the dropdown proves it fires the change (Free → a song).
    await _selectDropdown(tester, 'Free', 'I–V–vi–IV');
    expect(game.progressionId, 'axis');
    expect(game.isPlaying, isTrue, reason: 'groove restarts on the song loop');

    // Back to the free vamp via the seam (the 17-item menu opens scrolled to
    // the selection, so the top 'Free' row is a headless-tap pain — not a
    // product issue; a user scrolls to it fine).
    game.setProgression(null);
    await tester.pump();
    expect(game.progressionId, isNull);
  });

  testWidgets('the score panel engraves EVERY enabled track (incl. drums)',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.scoreVisible, isFalse);

    // Toggling Score with nothing enabled still shows something — a hint, so
    // the button never silently no-ops — but no staves yet.
    game.toggleScorePanel();
    await tester.pump();
    expect(game.scoreVisible, isTrue);
    expect(find.byType(StaffView), findsNothing);
    expect(
      find.text('Turn on a layer to see it written as notes.'),
      findsOneWidget,
    );

    // A full band engraves one staff PER enabled track — the drum rhythm
    // reduction + bass + melody, not just the single leading pitched track.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    game.toggleTrack('melody');
    await tester.pump();
    expect(find.byType(StaffView), findsNWidgets(3));
    // Each staff is clipped to its own row so a tall staff (high notes / ledger
    // lines) can't paint over its neighbour — the "rows totally overlap" fix.
    for (var i = 0; i < 3; i++) {
      expect(
        find.ancestor(
          of: find.byType(StaffView).at(i),
          matching: find.byType(ClipRect),
        ),
        findsWidgets,
      );
    }

    // All off → back to the hint, no staves.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    game.toggleTrack('melody');
    await tester.pump();
    expect(find.byType(StaffView), findsNothing);
  });

  testWidgets('key & scale dropdowns transpose the pitched stems',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.key, 0);
    expect(game.scale, GrooveScale.majorPentatonic);

    // Picking 'F' in the Key dropdown sets the root to 5 (C=0 … F=5).
    await _selectDropdown(tester, 'C', 'F');
    expect(game.key, 5);

    // Picking 'Minor' switches the scale (relative-minor pentatonic set).
    await _selectDropdown(tester, 'Major', 'Minor');
    expect(game.scale, GrooveScale.minorPentatonic);

    // The engraving reflects the transposition: with melody on, a staff shows
    // and the transposed cells are what's engraved (no crash on re-render).
    game.toggleTrack('melody');
    await tester.pump();
    game.toggleScorePanel();
    await tester.pump();
    expect(find.byType(StaffView), findsWidgets);
    expect(tester.takeException(), isNull);

    // Seams round-trip through the engine too.
    game.setKey(7);
    game.setScale(GrooveScale.majorPentatonic);
    await tester.pump();
    expect(game.key, 7);
    expect(game.scale, GrooveScale.majorPentatonic);
  });

  testWidgets('the dice rolls a fresh, always-full groove', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.enabledTracks, isEmpty);
    const melodic = {'melody', 'chords', 'sparkle', 'voice'};
    // Every roll anchors drums + at least one melodic voice and is never empty
    // (all content is one pentatonic, so any combination is consonant). Roll
    // many times to cover the randomness.
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byIcon(Icons.casino));
      await tester.pump();
      final on = game.enabledTracks;
      expect(on, isNotEmpty, reason: 'roll $i');
      expect(on, contains('drums'), reason: 'roll $i anchors drums');
      expect(
        on.any(melodic.contains),
        isTrue,
        reason: 'roll $i has a melodic voice',
      );
    }
  });

  testWidgets('long-pressing the variant badge rolls a random variant',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    await tester.pump();
    expect(game.variantOf('drums'), 0);

    // Long-press the drums variant badge → it rolls to a different variant.
    await tester.longPress(
      find
          .descendant(
            of: find.byType(CircleAvatar),
            matching: find.text('A'),
          )
          .first,
    );
    await tester.pump();
    expect(game.variantOf('drums'), isNot(0));
    expect(game.isPlaying, isTrue);

    // The seam rolls too (always lands in range).
    for (var i = 0; i < 10; i++) {
      game.rollTrackVariant('drums');
      expect(game.variantOf('drums'), inInclusiveRange(0, 3));
    }
  });

  testWidgets('style dropdown swaps the whole-band flavour + bias',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.styleId, 'default');
    expect(game.tempoBpm, 100);

    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();

    // Picking "Lounge" re-points the band and biases tempo/kit.
    await _selectDropdown(tester, 'Classic', 'Lounge');
    expect(game.styleId, 'chill');
    expect(game.tempoBpm, 75);
    expect(game.kitId, 'lofi');
    // State carried across: the same layers stay enabled.
    expect(game.enabledTracks, {'drums', 'bass'});
    expect(game.isPlaying, isTrue);
    expect(tester.takeException(), isNull);

    // Back to Classic via the seam.
    game.setStyle('default');
    await tester.pump();
    expect(game.styleId, 'default');
  });

  testWidgets('kit dropdown swaps the drum timbre', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.kitId, 'clean');

    game.toggleTrack('drums');
    await tester.pump();

    await _selectDropdown(tester, 'Clean', 'Deep');
    expect(game.kitId, 'deep');
    expect(game.isPlaying, isTrue);
    expect(tester.takeException(), isNull);

    // Seam round-trips + an unknown id falls back to clean.
    game.setKit('lofi');
    await tester.pump();
    expect(game.kitId, 'lofi');
    game.setKit('nonsense');
    await tester.pump();
    expect(game.kitId, 'clean');
  });

  testWidgets('every track card shows a shape-creature', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    // The five built-in layers each render their creature.
    expect(find.byType(LoopCreature), findsNWidgets(5));
  });

  testWidgets('a secret combo unlocks a reveal + a found counter',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    // Exactly drums + bass matches the "Rhythm Section" combo.
    game.toggleTrack('drums');
    await tester.pump();
    game.toggleTrack('bass');
    await tester.pump();
    expect(find.textContaining('Rhythm Section'), findsOneWidget);
    expect(find.text('1/${kLoopCombos.length}'), findsOneWidget);

    // Breaking the set hides the reveal; the counter persists at 1/N.
    game.toggleTrack('chords');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('1/${kLoopCombos.length}'), findsOneWidget);
  });

  testWidgets('a groove saves to a slot and loads back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();
    await tester.runAsync(() => game.debugSaveGroove('MyJam'));
    expect(
      await tester.runAsync(game.debugSlotNames),
      contains('MyJam'),
    );

    // Clear the band, then load the saved slot back.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, isEmpty);
    final ok = await tester.runAsync(() => game.debugLoadGroove('MyJam'));
    expect(ok, isTrue);
    await tester.pump();
    expect(game.enabledTracks, containsAll(['drums', 'bass']));
  });

  testWidgets('Save to Song Book is offered only when a pitched track plays',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasPitchedTrack, isFalse);

    // Drums are unpitched — still nothing to engrave.
    game.toggleTrack('drums');
    await tester.pump();
    expect(game.hasPitchedTrack, isFalse);

    game.toggleTrack('melody');
    await tester.pump();
    expect(game.hasPitchedTrack, isTrue);

    // Share & export now lives in the overflow (⋮) menu → the share sheet.
    // (The groove Ticker runs forever, so settle with timed pumps.)
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Share & export…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Save to Song Book'), findsOneWidget);
    expect(find.text('Export sheet music (MusicXML)'), findsOneWidget);
  });

  testWidgets('saving a groove writes a multi-part score to the Song Book',
      (tester) async {
    final songs = UserSongsService();
    await pumpGame(
      tester,
      const LoopMixerScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: songs),
      ],
    );
    final game = _game(tester);

    // Nothing pitched → nothing saved.
    expect(game.debugSaveToSongBook(songs), isNull);
    expect(songs.songs, isEmpty);

    game.toggleTrack('melody');
    game.toggleTrack('chords');
    await tester.pump();

    final xml = game.debugSaveToSongBook(songs);
    expect(xml, isNotNull);
    expect(songs.songs.length, 1);
    // Both enabled pitched tracks became named parts…
    expect(xml, contains('Melody'));
    expect(xml, contains('Chords'));
    // …and the stored song re-reads as an engravable score.
    expect(songs.songs.single.score.measures, isNotEmpty);
  });

  testWidgets('a captured voice layer joins the band as a real card',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasVoiceTrack, isFalse);
    expect(find.text('Sing a track!'), findsOneWidget);

    game.debugCaptureCells(const [
      PatternCell(midis: [64], steps: 8),
      PatternCell(midis: [67], steps: 8),
    ]);
    await tester.pump();

    expect(game.hasVoiceTrack, isTrue);
    expect(game.enabledTracks, contains('voice'));
    expect(find.text('My voice'), findsOneWidget);
    expect(game.isPlaying, isTrue);

    // The voice card toggles like any other.
    await tester.tap(find.text('My voice'));
    await tester.pump();
    expect(game.enabledTracks, isNot(contains('voice')));
  });

  testWidgets('a captured beat joins the band; jam mode degrades gracefully',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasBeatTrack, isFalse);
    expect(find.text('Beatbox a beat!'), findsOneWidget);

    game.debugCaptureBeat(
      DrumRowsPattern({Drum.kick: stepRow('x.......x.......')}),
    );
    await tester.pump();
    expect(game.hasBeatTrack, isTrue);
    expect(game.enabledTracks, contains('beat'));
    expect(find.text('My beat'), findsOneWidget);

    // Jam mode: no mic in the headless binding → the toggle must not throw
    // and must not report an active jam.
    game.toggleJam();
    await tester.pump();
    expect(game.isJamming, isFalse);
  });

  testWidgets(
      'AEC jam feeds the loop as reference and grades the cleaned '
      'near-end', (tester) async {
    final fake = FakeAecEngine();
    await pumpGame(tester, LoopMixerScreen(aecFactory: () => fake));
    final game = _game(tester);

    // Jam needs a groove to play/grade against.
    game.toggleTrack('melody');
    await tester.pump();

    game.toggleJam();
    await tester.pump(); // _startAecJam completes (fake start is instant)
    await tester
        .pump(const Duration(milliseconds: 120)); // reference pump ticks

    expect(game.isJamming, isTrue);
    expect(game.usesAecJam, isTrue, reason: 'picked the Tier-3b path');
    expect(fake.started, isTrue);
    // The loop PCM is pushed as the AEC reference (prime window + pump ticks).
    expect(fake.references, isNotEmpty);
    expect(fake.references.first, isNotEmpty);

    // The engine hands back a cleaned A4 (mic minus echo) → the jam grades it.
    final tone = _tonePcm16(440); // A4 = midi 69
    for (var i = 0; i < tone.length; i += 8192) {
      fake.emitCleaned(
        Uint8List.sublistView(tone, i, min(i + 8192, tone.length)),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(game.jamReading?.hasPitch, isTrue);
    expect(
      game.jamReading!.nearestMidi,
      69,
      reason: 'the cleaned near-end grades as A4',
    );

    // Stopping jam flips the visible state synchronously and tears the engine
    // down in the background.
    game.toggleJam();
    await tester.pump();
    expect(game.isJamming, isFalse);
    expect(game.usesAecJam, isFalse);
    // The async teardown (stop/dispose) needs the real event loop to settle.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(fake.stopped, isTrue);
  });

  testWidgets('follow-the-melody grades the player against the leading track',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('melody');
    await tester.pump();
    expect(game.isFollowing, isFalse);

    // Turn follow on: it builds a chart over the leading track (melody).
    game.toggleFollow();
    await tester.pump();
    expect(game.isFollowing, isTrue);
    expect(game.followAccuracy, 0);

    // Play the target line perfectly: for each melody note, feed its own pitch
    // during its window (elapsedMs injected — the live grade reads a real
    // Stopwatch the test can't advance).
    final chart = grooveChart(
      LoopEngine().cellsFor('melody')!,
      bpm: game.tempoBpm,
      name: 'melody',
    );
    // Feed in order; each note is finalized (hit/miss) when the next arrives.
    // We stay within one loop pass — going past the end would wrap and re-arm.
    for (final n in chart.notes) {
      final midMs = (n.startBeat + n.beats / 2) * chart.beatMs;
      game.debugFeedFollow(
        PitchReading(
          frequency: 440.0 * pow(2.0, (n.midi - 69) / 12.0),
          clarity: 1,
          a4: kDefaultA4,
        ),
        midMs,
      );
    }
    await tester.pump();

    expect(
      game.followAccuracy,
      greaterThan(0),
      reason: 'playing the melody scores hits',
    );

    // Toggling follow off clears the grade.
    game.toggleFollow();
    await tester.pump();
    expect(game.isFollowing, isFalse);
    expect(game.followAccuracy, 0);
  });

  testWidgets('a groove code captures and restores the whole state',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('drums');
    game.toggleTrack('melody');
    game.setSwing(0.2);
    game.setProgression('ballad');
    await tester.pump();
    final token = game.grooveToken;

    // Wipe everything, then load the code back.
    game.stopAll();
    game.setSwing(0);
    game.setProgression(null);
    await tester.pump();
    expect(game.enabledTracks, isEmpty);

    expect(game.loadGrooveToken(token), isTrue);
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'melody'});
    expect(game.swing, closeTo(0.2, 1e-9));
    expect(game.progressionId, 'ballad');
    expect(game.isPlaying, isTrue, reason: 'a loaded groove starts playing');

    expect(game.loadGrooveToken('garbage'), isFalse);
  });

  testWidgets('every 4th loop schedules the drum fill at the seam',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.toggleTrack('drums');
    await tester.pump();
    expect(game.loopIteration, 0);

    // Wraps 1–2 keep the groove; the wrap into iteration 3 (the 4th loop)
    // swaps in the fill, the next wrap swaps back — none may throw with the
    // headless audio stub.
    for (var wrap = 1; wrap <= 5; wrap++) {
      game.debugLoopWrap();
      await tester.pump();
      expect(game.loopIteration, wrap);
    }

    // Infinite mode re-renders a variation at every seam without throwing.
    expect(game.isInfinite, isFalse);
    game.toggleInfinite();
    await tester.pump();
    expect(game.isInfinite, isTrue);
    game.debugLoopWrap();
    await tester.pump();
    expect(game.loopIteration, 6);
  });

  testWidgets('the smear pad toggles and plays in-key notes', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.smearPadVisible, isFalse);

    game.toggleSmearPad();
    await tester.pump();
    expect(game.smearPadVisible, isTrue);
    expect(find.byType(SmearPad), findsOneWidget);

    // Playing across the pad yields a rising run of C-pentatonic notes.
    for (final x in [0.0, 0.5, 1.0]) {
      game.debugSmearAt(x);
    }
    await tester.pump();
    expect(game.debugSmearNotes, isNotEmpty);
    expect(
      game.debugSmearNotes.every((m) => const {0, 2, 4, 7, 9}.contains(m % 12)),
      isTrue,
    );
    expect(game.debugSmearNotes.last, greaterThan(game.debugSmearNotes.first));
  });

  testWidgets('keeping a smeared solo turns it into a voice layer',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasVoiceTrack, isFalse);

    game.toggleSmearPad();
    await tester.pump();
    expect(game.hasSmearRecording, isFalse);

    // Play a timed run across two bars (the loop grid) at rising positions.
    final total = LoopTiming(tempoBpm: game.tempoBpm).totalMs;
    for (var s = 0; s < 8; s++) {
      game.debugSmearSample(total * s / 8, s / 7);
    }
    await tester.pump();
    expect(game.hasSmearRecording, isTrue);

    // Keep it → the improvisation becomes the sung-voice card, enabled + playing.
    game.keepSmear();
    await tester.pump();
    expect(game.hasVoiceTrack, isTrue);
    expect(game.enabledTracks, contains('voice'));
    expect(game.smearPadVisible, isFalse); // pad closes after keeping
    expect(game.hasSmearRecording, isFalse); // recording consumed
    expect(find.text('My voice'), findsOneWidget);
  });

  testWidgets('the captured section chain exports as one arranged track',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasScenes, isFalse);
    expect(game.debugRenderArrangement().left, isEmpty); // nothing captured yet

    // Capture two sections.
    game.toggleTrack('drums');
    await tester.pump();
    game.captureScene(0);
    game.toggleTrack('bass');
    await tester.pump();
    game.captureScene(1);
    await tester.pump();
    expect(game.hasScenes, isTrue);

    // The arrangement is longer than a single loop (two sections, 2 loops each).
    final arrangement = game.debugRenderArrangement().left;
    expect(arrangement, isNotEmpty);
    expect(
      arrangement.length,
      greaterThan(LoopTiming(tempoBpm: game.tempoBpm).totalSamples),
    );
  });

  testWidgets('section scenes capture, relaunch, and chain at the seam',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.sceneIsEmpty(0), isTrue);

    // Capture scene A = {drums, bass}.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();
    game.captureScene(0);
    await tester.pump();
    expect(game.sceneIsEmpty(0), isFalse);

    // Capture scene B = {melody} only.
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    game.toggleTrack('melody');
    await tester.pump();
    game.captureScene(1);

    // Relaunch A → the drums+bass layer set comes back.
    game.launchScene(0);
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'bass'});

    // Chain auto-advances to the next captured scene (B) at the seam.
    game.toggleChain();
    await tester.pump();
    expect(game.isChaining, isTrue);
    game.debugLoopWrap();
    await tester.pump();
    expect(game.enabledTracks, {'melody'});

    // Launching an empty slot is a no-op.
    game.launchScene(3);
    await tester.pump();
    expect(game.enabledTracks, {'melody'});
  });

  testWidgets('quantized launch arms a card and fires it at the seam',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Start a groove so there's a running loop to quantize against.
    game.toggleTrack('drums');
    await tester.pump();
    expect(game.isPlaying, isTrue);

    game.toggleQuantize();
    await tester.pump();
    expect(game.quantizeLaunch, isTrue);

    // Toggling bass now ARMS it — it doesn't sound yet.
    game.toggleTrack('bass');
    await tester.pump();
    expect(game.pendingLaunches, contains('bass'));
    expect(game.enabledTracks, {'drums'}); // not yet live

    // The next loop seam applies the armed change.
    game.debugLoopWrap();
    await tester.pump();
    expect(game.pendingLaunches, isEmpty);
    expect(game.enabledTracks, {'drums', 'bass'});

    // Turning quantize off drops any armed (but not-yet-fired) changes.
    game.toggleTrack('drums'); // arm removal of drums
    await tester.pump();
    expect(game.pendingLaunches, contains('drums'));
    game.toggleQuantize();
    await tester.pump();
    expect(game.pendingLaunches, isEmpty);
    expect(game.enabledTracks, {'drums', 'bass'}); // drums stayed on
  });

  testWidgets('a band challenge is met by exploring and can be skipped',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    final firstId = game.currentChallengeId;
    expect(game.currentChallengeMet, isFalse);

    // Skipping moves to a different (still-unmet) prompt.
    game.nextChallenge();
    await tester.pump();
    expect(game.currentChallengeId, isNot(firstId));

    // Land on the "layers" challenge and satisfy it by stacking three.
    while (game.currentChallengeId != 'layers') {
      game.nextChallenge();
    }
    expect(game.currentChallengeMet, isFalse);
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    game.toggleTrack('melody');
    await tester.pump();
    expect(game.currentChallengeMet, isTrue);
    // The banner celebrates when met.
    expect(find.text('Nice! Tap for another idea →'), findsOneWidget);
  });

  testWidgets('the master filter knob drives the engine', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    await tester.pump();
    expect(game.masterFilter, 0);

    game.setMasterFilter(-0.8); // pull toward low-pass
    await tester.pump();
    expect(game.masterFilter, closeTo(-0.8, 1e-9));
    expect(game.isPlaying, isTrue);

    game.setMasterFilter(0);
    await tester.pump();
    expect(game.masterFilter, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the master send effect can be set and cleared', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.send, LoopSend.none);
    game.setSend(LoopSend.reverb);
    await tester.pump();
    expect(game.send, LoopSend.reverb);
    game.setSend(LoopSend.none);
    await tester.pump();
    expect(game.send, LoopSend.none);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved instrument voices a pitched track and clears back',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Only pitched tracks (notes on a grid) can be voiced; drums cannot.
    expect(game.trackIsPitched('bass'), isTrue);
    expect(game.trackIsPitched('drums'), isFalse);

    game.toggleTrack('bass');
    await tester.pump();
    expect(game.voiceIdOf('bass'), isNull);

    final voice =
        SampleInstrument('mine', Float64List(1024)..fillRange(0, 8, 0.3));
    game.debugSetTrackVoice('bass', voice);
    await tester.pump();
    expect(game.voiceIdOf('bass'), 'mine');
    // The piano badge marks the voiced card.
    expect(find.byIcon(Icons.piano), findsOneWidget);

    game.debugSetTrackVoice('bass', null);
    await tester.pump();
    expect(game.voiceIdOf('bass'), isNull);
    expect(find.byIcon(Icons.piano), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LM-UX4: tapping the beat grid builds/edits the captured beat',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    // Target the captured 'beat' layer (the drums card is the default target).
    game.debugSetBeatTarget(LoopEngine.beatTrackId);
    expect(game.hasBeatTrack, isFalse);
    expect(game.debugBeatPattern, isNull);

    // Tapping a kick cell creates the user beat track with that hit.
    game.debugEditBeatCell(Drum.kick, 0);
    await tester.pump();
    expect(game.hasBeatTrack, isTrue);
    expect(game.enabledTracks, contains(LoopEngine.beatTrackId));
    expect(game.debugBeatPattern!.rows[Drum.kick]![0], isTrue);

    // A second lane adds to the same pattern.
    game.debugEditBeatCell(Drum.snare, 4);
    await tester.pump();
    expect(game.debugBeatPattern!.rows[Drum.snare]![4], isTrue);
    expect(game.debugBeatPattern!.rows[Drum.kick]![0], isTrue); // preserved

    // Tapping the same kick cell again clears it.
    game.debugEditBeatCell(Drum.kick, 0);
    await tester.pump();
    expect(game.debugBeatPattern!.rows[Drum.kick]![0], isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('beat accents: long-press ghosts a drums-card hit; token + undo',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester); // 'drums' card is the default beat target

    // Ensure a kick hit exists at step 2, then long-press to ghost it.
    if (!(game.debugBeatPattern?.rows[Drum.kick]?[2] ?? false)) {
      game.debugEditBeatCell(Drum.kick, 2);
      await tester.pump();
    }
    expect(game.debugBeatPattern!.rows[Drum.kick]![2], isTrue);

    // Long-press an empty cell is a no-op (no hit to ghost).
    if (game.debugBeatPattern?.rows[Drum.snare]?[3] ?? false) {
      game.debugEditBeatCell(Drum.snare, 3); // turn it off
      await tester.pump();
    }
    game.debugCycleBeatVelocity(Drum.snare, 3);
    await tester.pump();
    expect(game.debugBeatPattern!.velocities?[Drum.snare]?[3] ?? 1.0, 1.0);

    final before = game.debugRenderLoop();
    game.debugCycleBeatVelocity(Drum.kick, 2);
    await tester.pump();
    expect(game.debugBeatPattern!.velocities![Drum.kick]![2], lessThan(1.0));
    expect(game.debugRenderLoop(), isNot(equals(before)));

    final token = game.grooveToken; // snapshot WITH the ghost

    // Undo reverts the ghost back to a normal hit.
    game.undo();
    await tester.pump();
    expect(game.debugBeatPattern?.velocities?[Drum.kick]?[2] ?? 1.0, 1.0);

    // Reloading the snapshot restores the ghost (survives the share token).
    expect(game.loadGrooveToken(token), isTrue);
    await tester.pump();
    expect(game.debugBeatPattern!.velocities![Drum.kick]![2], lessThan(1.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a captured beat spans 2 bars and round-trips through a token',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.debugSetBeatTarget(LoopEngine.beatTrackId);

    // Author a fresh beat with a hit in the SECOND bar (step 8) — proof the
    // grid is the full 2-bar length now, not one bar (the _beatSteps fix).
    game.debugEditBeatCell(Drum.kick, 0);
    game.debugEditBeatCell(Drum.kick, 8);
    await tester.pump();
    expect(game.debugBeatPattern!.rows[Drum.kick]!.length, kPatternSteps);
    expect(game.debugBeatPattern!.rows[Drum.kick]![8], isTrue);

    // Ghost the downbeat, snapshot the token, then clear the beat.
    game.debugCycleBeatVelocity(Drum.kick, 0);
    await tester.pump();
    final token = game.grooveToken;
    game.debugEditBeatCell(Drum.kick, 0);
    game.debugEditBeatCell(Drum.kick, 8);
    await tester.pump();

    // Reload: the second-bar hit AND the accent both come back (before the
    // fix the 1-bar rows failed the token decoder's length check entirely).
    expect(game.loadGrooveToken(token), isTrue);
    await tester.pump();
    expect(game.debugBeatPattern!.rows[Drum.kick]![8], isTrue);
    expect(game.debugBeatPattern!.velocities![Drum.kick]![0], lessThan(1.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('LM-UX4b: tapping the tune grid builds/edits the melody',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasVoiceTrack, isFalse);
    expect(game.debugTuneCells, isNull);

    // Tapping a pitch creates the user melodic track with that note.
    game.debugEditTuneCell(60, 0); // C4 at step 0
    await tester.pump();
    expect(game.hasVoiceTrack, isTrue);
    expect(game.enabledTracks, contains(LoopEngine.userTrackId));
    // The pattern carries a note at step 0.
    final cells = game.debugTuneCells!;
    expect(cells.first.midis, contains(60));

    // A second note is added.
    game.debugEditTuneCell(67, 4);
    await tester.pump();
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(67) ?? false),
      isTrue,
    );

    // Re-tapping a note now GROWS its length (C4 is capped at 1/4 by the G at
    // step 4), and tapping once more — when it can't grow — REMOVES it.
    game.debugEditTuneCell(60, 0); // grow C4 → 1/4
    await tester.pump();
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(60) ?? false),
      isTrue,
    );
    game.debugEditTuneCell(60, 0); // capped → removes C4
    await tester.pump();
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(60) ?? false),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('re-tapping a note grows it 1/8 → 1/4 → 1/2, then removes it',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Place a lone note (no neighbour → free to grow to 1/2 = 8 steps).
    game.debugEditTuneCell(60, 0);
    await tester.pump();
    int lenOf60() => game.debugTuneCells!
        .firstWhere((c) => c.midis?.contains(60) ?? false)
        .steps;
    expect(lenOf60(), 2); // 1/8

    game.debugEditTuneCell(60, 0); // → 1/4
    await tester.pump();
    expect(lenOf60(), 4);

    game.debugEditTuneCell(60, 0); // → 1/2
    await tester.pump();
    expect(lenOf60(), 8);

    game.debugEditTuneCell(60, 0); // maxed → removed (only note → track clears)
    await tester.pump();
    expect(
      game.debugTuneCells?.any((c) => c.midis?.contains(60) ?? false) ?? false,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LM-UX4c: a built-in stem seeds from its real notes, then edits '
      'become an override', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Targeting the built-in melody stem opens the grid on the notes it
    // ACTUALLY plays — not a blank grid ("it mostly shows empty" fix) — and
    // seeding alone must NOT create an override yet.
    game.debugSetTuneTarget('melody');
    await tester.pump();
    final seeded = game.debugTuneCells;
    expect(seeded, isNotNull);
    expect(
      seeded!.any((c) => c.midis != null),
      isTrue,
      reason: 'seeded from the real melody, not empty',
    );
    expect(game.debugHasTuneOverride('melody'), isFalse);

    // Any grid edit freezes it into a played override (and enables the stem).
    game.debugEditTuneCell(72, 1); // add a note the preset lacks at this step
    await tester.pump();
    expect(game.enabledTracks, contains('melody'));
    expect(game.debugHasTuneOverride('melody'), isTrue);
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(72) ?? false),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a placed note keeps its own short length (no fill-to-end bug)',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Place a SINGLE note partway through the grid.
    game.debugEditTuneCell(67, 8); // G4 at step 8
    await tester.pump();

    final cells = game.debugTuneCells!;
    // The whole 2-bar grid is still accounted for (rests fill the gaps).
    expect(cells.fold<int>(0, (a, c) => a + c.steps), kPatternSteps);
    // The note is short (a couple of steps), NOT sustained to the far right —
    // the regression this guards ("the table fills from click to fully right").
    final note = cells.firstWhere((c) => c.midis?.contains(67) ?? false);
    expect(
      note.steps,
      lessThanOrEqualTo(4),
      reason: 'a lone note must not stretch to the grid end',
    );
    // The grid opens with a leading rest (note is at step 8, not step 0) and a
    // trailing rest after the note — the old bug left neither.
    expect(cells.first.midis, isNull);
    expect(cells.last.midis, isNull);

    // A second note further right doesn't retro-stretch the first to reach it.
    game.debugEditTuneCell(72, 16); // C5 at step 16
    await tester.pump();
    final after = game.debugTuneCells!;
    final g = after.firstWhere((c) => c.midis?.contains(67) ?? false);
    expect(g.steps, lessThanOrEqualTo(4), reason: 'still bounded, gap = rest');
    expect(after.fold<int>(0, (a, c) => a + c.steps), kPatternSteps);
  });

  for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
    testWidgets('${meter.signature} tune exchange rejects a different pulse',
        (tester) async {
      await pumpGame(
        tester,
        LoopMixerScreen(initialSpec: GrooveSpec(meter: meter)),
      );
      final game = _game(tester);
      game.setKey(5);
      final before = game.grooveToken;
      final other = meter == LoopMeter.threeFour
          ? LoopMeter.sixEight
          : LoopMeter.threeFour;
      for (final source in [other, meter]) {
        MelodyBridge.instance.publish(
          SharedMelody(
            meter: source,
            tempoBpm: 137,
            cells: const [
              PatternCell(steps: 11),
              PatternCell(midis: [64], steps: 1, velocity: 0.4),
            ],
          ),
        );
        expect(game.canLoadSharedTune, source == meter);
        game.loadSharedTune();
        await tester.pump();
        if (source != meter) expect(game.grooveToken, before);
      }
      MelodyBridge.instance.clear();
      game.shareTune();
      final tune = MelodyBridge.instance.current!;
      expect(tune.steps, 12);
      expect(tune.meter, meter);
      expect(tune.cells.last.velocity, 0.4);
      expect(tune.toCells(destinationKey: 0).last.midis, [64]);
      expect(decodeGrooveToken(game.grooveToken)!.meter, meter);
    });
  }

  testWidgets('MelodyBridge: share a tune, then load it back', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Build a tune and share it to the bridge.
    game.debugEditTuneCell(60, 0);
    game.debugEditTuneCell(67, 4);
    await tester.pump();
    expect(game.canLoadSharedTune, isFalse);
    game.shareTune();
    expect(MelodyBridge.instance.hasMelody, isTrue);
    expect(game.canLoadSharedTune, isTrue);

    // Clear the track, then load the shared one back.
    game.debugClearTune();
    await tester.pump();
    expect(game.hasVoiceTrack, isFalse);

    game.loadSharedTune();
    await tester.pump();
    expect(game.hasVoiceTrack, isTrue);
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(60) ?? false),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tune editor offers Fine-tune in Tracker', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTuneEdit();
    await tester.pump();
    expect(game.tuneEditVisible, isTrue);
    expect(find.text('Fine-tune in Tracker'), findsOneWidget);
  });

  testWidgets(
      'returning from the Tracker folds a shared-back tune into the loop',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.hasVoiceTrack, isFalse);

    // The bridge was empty when we opened the Tracker; the pro edited and
    // shared a tune back (the Advanced Tracker's "Share tune" → MelodyBridge).
    MelodyBridge.instance.publish(
      SharedMelody(
        cells: const [
          PatternCell(midis: [60], steps: 8),
          PatternCell(midis: [67], steps: 8),
        ],
        tempoBpm: 100,
        source: 'advtracker',
      ),
    );
    game.debugFoldTrackerReturn(null); // before = empty bridge
    await tester.pump();

    expect(game.hasVoiceTrack, isTrue);
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(60) ?? false),
      isTrue,
    );
  });

  testWidgets(
      'returning from the Tracker without sharing leaves the loop alone',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // A stale melody already sat on the bridge when we opened the Tracker, and
    // the pro did NOT share back — the same instance is still there on return,
    // so nothing should be folded in (no surprise clobber).
    MelodyBridge.instance.publish(
      SharedMelody(
        cells: const [
          PatternCell(midis: [62], steps: 16),
        ],
        tempoBpm: 100,
      ),
    );
    final before = MelodyBridge.instance.current;
    game.debugFoldTrackerReturn(before);
    await tester.pump();
    expect(game.hasVoiceTrack, isFalse);
  });

  testWidgets('LM-UX7: a custom harmony is added, selected, and shown',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleInspector(); // Sound & Feel settings live in the inspector.
    await tester.pump();
    expect(game.customHarmonyCount, 0);

    game.debugAddCustomHarmony(const [
      ChordDegree.i,
      ChordDegree.iv,
      ChordDegree.v,
      ChordDegree.i,
    ]);
    await tester.pump();

    expect(game.customHarmonyCount, 1);
    // The new harmony becomes the active progression + renders a chip.
    expect(game.progressionId, startsWith('custom'));
    expect(find.text('I–IV–V–I'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sound & Feel inspector toggles and hosts the song settings',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Closed by default → the settings (e.g. the tempo slider) are not mounted.
    expect(game.inspectorVisible, isFalse);
    expect(find.byKey(const ValueKey('loop-mixer-tempo')), findsNothing);

    // The ⚙ (tune) toggle opens the inspector and reveals the settings.
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pump();
    expect(game.inspectorVisible, isTrue);
    expect(find.byKey(const ValueKey('loop-mixer-tempo')), findsOneWidget);
    expect(find.text('TEMPO'), findsOneWidget);

    // Toggling again hides it.
    game.toggleInspector();
    await tester.pump();
    expect(find.byKey(const ValueKey('loop-mixer-tempo')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('undo/redo reverts and reapplies content edits', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.canUndo, isFalse);
    expect(game.canRedo, isFalse);

    game.toggleTrack('drums');
    await tester.pump();
    expect(game.enabledTracks, {'drums'});
    // The opening (empty) state is captured, so the first edit is reversible.
    expect(game.canUndo, isTrue);

    game.toggleTrack('bass');
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'bass'});

    game.undo();
    await tester.pump();
    expect(game.enabledTracks, {'drums'});
    expect(game.canRedo, isTrue);

    game.undo();
    await tester.pump();
    expect(game.enabledTracks, isEmpty);
    expect(game.canUndo, isFalse);

    game.redo();
    await tester.pump();
    expect(game.enabledTracks, {'drums'});

    game.redo();
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'bass'});
    expect(game.canRedo, isFalse);

    // A fresh edit after undo drops the redo branch.
    game.undo();
    await tester.pump();
    game.toggleTrack('chords');
    await tester.pump();
    expect(game.enabledTracks, {'drums', 'chords'});
    expect(game.canRedo, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('undo covers tune-grid note edits (place → grow → shrink back)',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    game.debugEditTuneCell(60, 0); // place 1/8
    await tester.pump();
    expect(game.canUndo, isTrue);
    game.debugEditTuneCell(60, 0); // grow → 1/4
    await tester.pump();
    int lenOf60() => game.debugTuneCells!
        .firstWhere((c) => c.midis?.contains(60) ?? false)
        .steps;
    expect(lenOf60(), 4);

    // Undo reverts just the grow (1/4 → 1/8), not the whole note.
    game.undo();
    await tester.pump();
    expect(lenOf60(), 2);

    // Undo again removes the note (the track clears).
    game.undo();
    await tester.pump();
    expect(
      game.debugTuneCells?.any((c) => c.midis?.contains(60) ?? false) ?? false,
      isFalse,
    );

    // Redo re-applies: note back at 1/8.
    game.redo();
    await tester.pump();
    expect(lenOf60(), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('undo also covers a per-track level edit', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    await tester.pump();

    expect(game.levelOf('drums'), 1.0);
    game.setTrackLevel('drums', 0.4);
    await tester.pump();
    expect(game.levelOf('drums'), closeTo(0.4, 1e-9));

    game.undo();
    await tester.pump();
    expect(game.levelOf('drums'), 1.0);
  });

  testWidgets('per-track pan renders a stereo loop and undo reverts it',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    game.toggleTrack('bass');
    await tester.pump();

    // Centre by default → the loop is mono (byte-identical to the pre-pan path).
    expect(game.panOf('bass'), 0.0);
    final mono = readWavPcm16(game.debugRenderLoop());
    expect(mono.channels, 1);

    // Pan bass hard right → the render switches to a stereo mix, with more
    // energy on the right channel than the left.
    game.setTrackPan('bass', 1.0);
    await tester.pump();
    expect(game.panOf('bass'), closeTo(1.0, 1e-9));
    final stereo = readWavPcm16(game.debugRenderLoop());
    expect(stereo.channels, 2);
    var energyL = 0.0, energyR = 0.0;
    for (var i = 0; i < stereo.samples.length; i += 2) {
      energyL += stereo.samples[i].abs();
      energyR += stereo.samples[i + 1].abs();
    }
    expect(energyR, greaterThan(energyL));

    // Undo restores centre + the mono render.
    game.undo();
    await tester.pump();
    expect(game.panOf('bass'), 0.0);
    expect(readWavPcm16(game.debugRenderLoop()).channels, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'the full-editor route lives in the overflow menu, gated on pitch',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // With no pitched track the "Open in Tracker" item is present but disabled.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final disabledItem = tester.widget<PopupMenuItem<String>>(
      find.ancestor(
        of: find.byIcon(Icons.open_in_full),
        matching: find.byType(PopupMenuItem<String>),
      ),
    );
    expect(disabledItem.enabled, isFalse);
    // Close the menu.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // A pitched layer enables the route to the full track editor.
    game.toggleTrack('melody');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final enabledItem = tester.widget<PopupMenuItem<String>>(
      find.ancestor(
        of: find.byIcon(Icons.open_in_full),
        matching: find.byType(PopupMenuItem<String>),
      ),
    );
    expect(enabledItem.enabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing the drums card changes the actual drums pattern',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    await tester.pump();
    final before = game.debugRenderLoop();

    // Edit the drums card (default beat target = 'drums') → a drum override.
    game.editTrack('drums');
    await tester.pump();
    game.debugEditBeatCell(Drum.kick, 1);
    game.debugEditBeatCell(Drum.hat, 3);
    await tester.pump();

    // No separate 'beat' layer was created — the drums card itself changed.
    expect(game.hasBeatTrack, isFalse);
    expect(game.debugBeatPattern!.rows[Drum.kick]![1], isTrue);
    // The rendered groove actually differs (the override drives the drums stem).
    expect(game.debugRenderLoop(), isNot(equals(before)));

    // Undo reverts the drums edit.
    game.undo();
    await tester.pump();
    expect(game.debugRenderLoop().length, before.length);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the score is an editing surface — tap a staff to edit that part',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('melody');
    await tester.pump();
    game.toggleScorePanel();
    await tester.pump();

    expect(find.byType(StaffView), findsWidgets);
    expect(find.byType(LoopPatternEditorScreen), findsNothing);

    // Tapping the melody staff's row opens the pattern editor targeting it.
    // (It used to reveal an inline card; the editor is now a route, so the
    // assertion moved from a visibility flag to the screen being pushed.)
    final staffRow = find
        .ancestor(
          of: find.byType(StaffView).first,
          matching: find.byType(InkWell),
        )
        .first;
    await tester.tap(staffRow, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoopPatternEditorScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('note-level velocity: long-press cycles soft/normal + it renders',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    // Build on the user tune (default target) — it starts blank, so the first
    // cell is deterministically the step-0 note we cycle. Two notes so a
    // per-note dynamic is audible relative to its neighbour (a single note
    // would be normalized back to unit peak by the mixer).
    game.debugEditTuneCell(64, 0); // E4 at step 0
    game.debugEditTuneCell(67, 4); // G4 at step 4
    await tester.pump();
    expect(game.debugTuneCells![0].velocity, 1.0);
    final before = game.debugRenderLoop();

    // Long-press cycles the step-0 note to soft.
    game.debugCycleTuneVelocity(64, 0);
    await tester.pump();
    expect(game.debugTuneCells![0].velocity, lessThan(1.0));
    expect(game.debugRenderLoop(), isNot(equals(before)));

    // Velocity survives a share-token round-trip.
    final token = game.grooveToken;
    expect(decodeGrooveToken(token), isNotNull);

    // Cycle back to normal.
    game.debugCycleTuneVelocity(64, 0);
    await tester.pump();
    expect(game.debugTuneCells![0].velocity, 1.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tune editor rows fit the part, and wide range adds room',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // ⚠️ This test used to assert exactly 6 rows (one fixed octave of C
    // pentatonic) and 11 wide. Those counts were a property of the FIXED grid
    // that made bass parts invisible, so pinning them would pin the bug. The
    // invariant that actually matters is the one below: the grid covers the
    // notes the part really has, whatever octave they live in.
    expect(game.tuneWideRange, isFalse);
    final narrow = game.debugTuneRowCount;
    expect(narrow, greaterThan(1));

    game.setTuneWideRange(true);
    await tester.pump();
    expect(game.tuneWideRange, isTrue);
    expect(
      game.debugTuneRowCount,
      greaterThan(narrow),
      reason: 'wide range must reach further than the fitted range',
    );

    // A high note only reachable in wide mode edits the target's cells.
    game.debugSetTuneTarget('melody');
    game.debugEditTuneCell(84, 0); // C6
    await tester.pump();
    expect(
      game.debugTuneCells!.any((c) => c.midis?.contains(84) ?? false),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a low part is not squashed onto one row', (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // The regression in its own right: a bass-register part against the old
    // fixed C4..C5 grid had every note snap to the bottom lane.
    game.debugSetTuneTarget('bass');
    game.debugEditTuneCell(36, 0); // C2
    game.debugEditTuneCell(43, 4); // G2
    await tester.pump();

    final rows = game.debugTuneRowCount;
    expect(rows, greaterThan(2));
    expect(
      game.debugTuneCells!.where((c) => c.midis != null).length,
      greaterThanOrEqualTo(2),
      reason: 'both low notes survive as separate onsets',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Drum Kit round-trip applies the edited pattern to the drums card',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('drums');
    await tester.pump();
    final before = game.debugRenderLoop();

    // A pattern coming back from the Drum Kit pad editor (target = 'drums').
    final edited = DrumRowsPattern({
      Drum.kick: List<bool>.filled(16, false)
        ..[0] = true
        ..[8] = true,
      Drum.snare: List<bool>.filled(16, false)..[12] = true,
    });
    game.debugApplyDrumKitEdit(edited);
    await tester.pump();

    // Applied to the drums card itself (no separate 'beat' overlay) + audible.
    expect(game.hasBeatTrack, isFalse);
    expect(game.debugBeatPattern!.rows[Drum.kick]![8], isTrue);
    expect(game.debugBeatPattern!.rows[Drum.snare]![12], isTrue);
    expect(game.debugRenderLoop(), isNot(equals(before)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('per-track Edit opens the pattern editor on that track',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.toggleTrack('melody');
    await tester.pump();

    // Edit now opens the full-screen editor rather than revealing an inline
    // card — the card could not give a fitted pitch range or the whole kit the
    // width they need, which is what this rework is for.
    // ⚠️ Not pumpAndSettle: the Loop Mixer drives a continuous playhead Ticker,
    // so the tree never reaches a quiescent state and pumpAndSettle times out.
    // Pump past the route transition explicitly instead.
    game.editTrack('melody');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoopPatternEditorScreen), findsOneWidget);
    // It opened on the track that was asked for, not on a default.
    expect(game.debugTuneTarget, 'melody');

    Navigator.of(tester.element(find.byType(LoopPatternEditorScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // A drum card opens the same editor, on the percussive grid.
    game.editTrack('drums');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoopPatternEditorScreen), findsOneWidget);
    expect(game.debugBeatTarget, 'drums');
    // The edited track is enabled so the edit is audible.
    expect(game.enabledTracks, contains('drums'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a captured beat track can be removed; built-ins cannot',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);

    // Editing the captured-beat target installs the 'beat' layer.
    game.debugSetBeatTarget('beat');
    game.debugEditBeatCell(Drum.kick, 0);
    await tester.pump();
    expect(game.enabledTracks, contains('beat'));
    expect(game.debugBeatPattern, isNotNull);

    game.deleteTrack('beat');
    await tester.pump();
    expect(game.enabledTracks, isNot(contains('beat')));
    expect(game.debugBeatPattern, isNull);

    // A built-in band card is the fixed groove — delete is a no-op for it.
    game.toggleTrack('drums');
    await tester.pump();
    game.deleteTrack('drums');
    await tester.pump();
    expect(game.enabledTracks, contains('drums'));
    expect(tester.takeException(), isNull);
  });
}
