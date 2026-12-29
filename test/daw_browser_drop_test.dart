import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

void main() {
  final warm = parseFxChain('lowpass freq=800 | gain gainDb=-3').chain;
  final preset = find.byKey(const Key('fx-preset-Warm'));
  final toggle = find.byKey(const Key('daw-browser-toggle'));

  Future<DawService> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await FxPresetStore(prefs).save('Warm', warm);
    final daw = DawService();
    await pumpGame(
      tester,
      const DawScreen(),
      extraProviders: [ChangeNotifierProvider<DawService>.value(value: daw)],
    );
    await tester.pumpAndSettle();
    return daw;
  }

  testWidgets('a docked preset replaces just the dropped lane in one undo',
      (tester) async {
    final daw = await open(tester);
    final previous = parseFxChain('reverb mix=20%').chain;
    daw.setTrackEffects(1, previous);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(preset, findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(1099, 900));
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    expect(preset, findsNothing);
    await tester.binding.setSurfaceSize(const Size(1100, 900));
    await tester.pumpAndSettle();
    expect(toggle, findsOneWidget);
    expect(preset, findsOneWidget);

    final lane = find.byKey(const Key('daw-browser-lane-1'));
    final drag = await tester.startGesture(tester.getCenter(preset));
    await drag.moveBy(const Offset(30, 0));
    await tester.pump();
    await drag.moveTo(tester.getCenter(lane));
    await tester.pump();
    expect(formatFxChain(daw.trackEffects(1)), formatFxChain(previous));
    await drag.up();
    await tester.pumpAndSettle();

    expect(daw.trackEffects(0), isEmpty);
    expect(formatFxChain(daw.trackEffects(1)), formatFxChain(warm));
    expect(daw.clipCount, 0);
    daw.undo();
    await tester.pumpAndSettle();
    expect(formatFxChain(daw.trackEffects(1)), formatFxChain(previous));
    daw.redo();
    await tester.pumpAndSettle();
    expect(formatFxChain(daw.trackEffects(1)), formatFxChain(warm));
  });

  testWidgets('on a phone the track rack still offers the saved chain',
      (tester) async {
    final daw = await open(tester);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    await tester.tap(find.text('A').first);
    await tester.pumpAndSettle();
    final picker = find.byKey(const Key('daw-fx-presets'));
    await tester.ensureVisible(picker);
    await tester.pumpAndSettle();
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(preset);
    await tester.pumpAndSettle();
    expect(formatFxChain(daw.trackEffects(0)), formatFxChain(warm));
    expect(daw.trackEffects(1), isEmpty);
  });
}
