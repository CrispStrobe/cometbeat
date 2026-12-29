// Tuner upgrades — the mic can't run headless, but the A4 reference selector,
// the instrument selector and the guided per-string chips are pure UI state, so
// we can drive them and assert the screen reshapes without throwing.

import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/cello/tuner_screen.dart';
import 'package:comet_beat/features/games/cello/tuner_session.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app({TunerSession? session, Locale? locale}) => ChangeNotifierProvider(
      create: (_) => SettingsService(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('de')],
        home:
            TunerScreen(createSession: session == null ? null : () => session),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('reference pitch and tolerance persist after confirmation',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(find.text('415 Hz'), findsOneWidget);
    expect(find.text('440 Hz'), findsOneWidget);
    expect(find.text('442 Hz'), findsOneWidget);
    final selector = tester.widget<Slider>(find.byType(Slider));
    expect(selector.min, 415);
    expect(selector.max, 465);
    expect(selector.divisions, 50);
    await tester.tap(find.text('442 Hz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('±2 cents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('442 Hz  ·  ±2 cents'), findsOneWidget);
    final restored = SettingsService();
    await restored.load();
    expect(restored.tunerA4, 442);
    expect(restored.tunerTolerance, 2);
    restored.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('picking an instrument reveals its open-string chips',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    // Chromatic (default) shows no string chips.
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Play tone · A4'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.music_note));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guitar'));
    await tester.pumpAndSettle();

    // Guitar has six strings → six selectable chips, and a "pick a string" hint.
    expect(find.byType(ChoiceChip), findsNWidgets(6));
    expect(find.text('Tap a string to tune it'), findsOneWidget);

    // Selecting a string is a guided target: the hint goes away, no throw.
    await tester.tap(find.byType(ChoiceChip).first);
    await tester.pumpAndSettle();
    expect(find.text('Tap a string to tune it'), findsNothing);
    expect(find.text('Play tone · E2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a German tuner with large text shows voiced coverage',
      (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final session = TunerSession();
    session.history
      ..add((nearest: 69, cents: -8.0))
      ..add(null)
      ..add((nearest: 69, cents: 1.0));
    await tester.pumpWidget(_app(session: session, locale: const Locale('de')));
    await tester.pumpAndSettle();
    expect(find.text('Ton spielen · A4'), findsOneWidget);
    // On a narrow display the history may not have been built yet.
    await tester.scrollUntilVisible(
      find.text('Sauber 50%'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tonhöhenverlauf · 5 s'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
