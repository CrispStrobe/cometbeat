import 'package:comet_beat/core/harmony/chart.dart';
import 'package:comet_beat/core/harmony/chart_share.dart';
import 'package:comet_beat/core/harmony/chart_text.dart';
import 'package:comet_beat/core/harmony/chord_spec.dart';
import 'package:comet_beat/core/harmony/style_library.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/chart_store.dart';
import 'package:comet_beat/features/harmony/chart_grid_view.dart';
import 'package:comet_beat/features/harmony/chart_library_sheet.dart';
import 'package:comet_beat/features/harmony/chart_screen.dart';
import 'package:comet_beat/features/harmony/chord_keypad.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/mixer_strip.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart' show Pitch, Step;
import 'package:flutter/material.dart' hide Step;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chart surface.
///
/// These drive the widgets directly rather than the whole screen, because the
/// screen needs an `AudioService` from a provider and the parts worth asserting
/// — what is drawn, what a tap reports, what the keypad returns — do not.
Widget host(Widget child) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

/// Opens the chart screen's overflow menu and taps [key].
///
/// The bar holds only the band controls — everything else moved into a
/// PopupMenuButton when five icons overflowed a 375px phone.
Future<void> tapMenu(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(const Key('chartMoreMenu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  group('grid', () {
    testWidgets('every bar of the chart is drawn', (tester) async {
      final chart = parseChartText('| C | Am | F | G7 |').chart;
      await tester.pumpWidget(host(ChartGridView(chart: chart)));

      for (final symbol in ['C', 'Am', 'F', 'G7']) {
        expect(find.text(symbol), findsOneWidget, reason: 'missing $symbol');
      }
    });

    testWidgets('a held bar shows the repeat sign, not an empty box',
        (tester) async {
      final chart = parseChartText('| C | % |').chart;
      await tester.pumpWidget(host(ChartGridView(chart: chart)));
      expect(find.text('%'), findsOneWidget);
    });

    testWidgets('a split bar shows both chords', (tester) async {
      final chart = parseChartText('| Dm7 G7 |').chart;
      await tester.pumpWidget(host(ChartGridView(chart: chart)));
      expect(find.text('Dm7'), findsOneWidget);
      expect(find.text('G7'), findsOneWidget);
    });

    testWidgets('section labels and repeat counts are shown', (tester) async {
      final chart = parseChartText('[A] x2\n| C |\n[B]\n| G |').chart;
      await tester.pumpWidget(host(ChartGridView(chart: chart)));
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
    });

    testWidgets('a tap reports the DOCUMENT bar, not a play-order index',
        (tester) async {
      // With a repeat, play order and document order diverge; an edit must
      // land on the bar the user actually pointed at.
      final chart = parseChartText('[A] x2\n| C | G |').chart;
      ChartBarRef? tapped;
      await tester.pumpWidget(
        host(ChartGridView(chart: chart, onTapBar: (ref) => tapped = ref)),
      );

      await tester.tap(find.text('G'));
      await tester.pump();
      expect(tapped, const ChartBarRef(0, 1));
    });

    testWidgets('an empty chart draws nothing rather than throwing',
        (tester) async {
      await tester.pumpWidget(host(const ChartGridView(chart: Chart())));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'a narrow viewport keeps chord type readable by using fewer '
        'bars per row', (tester) async {
      final chart = parseChartText('| C | Am | F | G |').chart;

      // Phone portrait. With a 132px floor, 360px admits two bars, not four.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(host(ChartGridView(chart: chart)));
      await tester.pumpAndSettle();

      // All four still drawn — the row count changed, nothing was dropped.
      for (final symbol in ['C', 'Am', 'F', 'G']) {
        expect(find.text(symbol), findsOneWidget);
      }
      // Two bars share a row, so C and Am sit at the same height while F is
      // below them.
      final c = tester.getTopLeft(find.text('C'));
      final am = tester.getTopLeft(find.text('Am'));
      final f = tester.getTopLeft(find.text('F'));
      expect(am.dy, c.dy);
      expect(f.dy, greaterThan(c.dy));
    });

    testWidgets('no horizontal overflow at phone, landscape or tablet',
        (tester) async {
      final chart = parseChartText(
        '[A]\n| Cmaj9#11 | F#m7b5 | Bb13sus4 | Ebmaj7/G |',
      ).chart;

      for (final size in const [
        Size(360, 800), // phone portrait
        Size(800, 360), // phone landscape
        Size(1024, 768), // tablet
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(host(ChartGridView(chart: chart)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'overflow at $size');
      }
      addTearDown(tester.view.reset);
    });
  });

  group('keypad', () {
    testWidgets('opens on the chord it was given', (tester) async {
      await tester.pumpWidget(
        host(
          const ChordKeypad(
            initial: ChordSpec(
              root: Pitch(Step.d),
              triad: ChordTriad.minor,
              seventh: ChordSeventh.minor,
            ),
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'Dm7',
      );
    });

    testWidgets('root then quality is two taps', (tester) async {
      await tester.pumpWidget(host(const ChordKeypad()));

      await tester.tap(find.widgetWithText(InkWell, 'G'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '7'));
      await tester.pump();

      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'G7',
      );
    });

    testWidgets('a root alone is a major chord — the one-tap common case',
        (tester) async {
      await tester.pumpWidget(host(const ChordKeypad()));
      await tester.tap(find.widgetWithText(InkWell, 'F'));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'F',
      );
    });

    testWidgets('an accidental sticks to the root', (tester) async {
      await tester.pumpWidget(host(const ChordKeypad()));
      await tester.tap(find.widgetWithText(InkWell, 'B'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '♭'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '7'));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'Bb7',
      );
    });

    testWidgets('changing to a quality with no seventh drops the extension',
        (tester) async {
      // Otherwise a 9 quietly survives onto a plain triad and prints a chord
      // the user did not build.
      await tester.pumpWidget(
        host(
          const ChordKeypad(
            initial: ChordSpec(
              root: Pitch(Step.c),
              seventh: ChordSeventh.minor,
              extension: 9,
            ),
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'C9',
      );

      await tester.tap(find.widgetWithText(InkWell, 'm'));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('chordKeypadPreview'))).data,
        'Cm',
      );
    });
  });

  group('library', _libraryTests);

  group('screen', _screenTests);

  group('autoscroll', _autoScrollTests);

  group('band', _bandTests);

  group('transpose', _transposeTests);

  group('explain', _explainTests);

  group('share', _shareTests);

  group('bar editing', () {
    test('replacing a chord keeps the rest of the bar', () {
      // A bar is more than its chords; rebuilding it on every edit would drop
      // the barline and the ending number.
      const bar = ChartBar(
        barline: ChartBarline.repeatEnd,
        endingNumber: 2,
      );
      final edited = barWithChord(
        bar,
        const ChordSpec(root: Pitch(Step.a), triad: ChordTriad.minor),
      );
      expect(edited.chordsInOrder.single.chord.text, 'Am');
      expect(edited.barline, ChartBarline.repeatEnd);
      expect(edited.endingNumber, 2);
    });

    test('clearing a bar empties it, which means HOLD not silence', () {
      const bar = ChartBar();
      expect(barWithChord(bar, null).chords, isEmpty);
    });
  });
}

/// The library sheet, driven through its real entry point.
///
/// `showChartLibrary` resolves SharedPreferences itself, so the only honest way
/// to exercise it is to open it from a real widget the way the screen does.
void _libraryTests() {
  testWidgets('saving puts the chart in the list, and opening returns it',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final chart = parseChartText('| Dm7 | G7 | Cmaj7 |').chart;
    ChartLibraryResult? result;

    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showChartLibrary(context, current: chart);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Nothing saved yet.
    expect(find.byKey(const Key('chartRow_Tune')), findsNothing);

    await tester.enterText(find.byKey(const Key('chartSaveName')), 'Tune');
    await tester.tap(find.byKey(const Key('chartSaveButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chartRow_Tune')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chartRow_Tune')));
    await tester.pumpAndSettle();

    expect(result, isA<ChartOpened>());
    final opened = result! as ChartOpened;
    expect(opened.name, 'Tune');
    expect(opened.chart.totalBars, 3);
  });

  testWidgets('an empty chart cannot be saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showChartLibrary(context, current: const Chart()),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('chartSaveButton')),
    );
    expect(button.onPressed, isNull, reason: 'saving a blank grid is refused');
  });
}

/// The screen itself, which needs an AudioService from a provider.
void _screenTests() {
  Widget screen() => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: const ChartScreen(),
        ),
      );

  testWidgets('opens on the starter chart', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('C7'), findsWidgets);
    expect(find.byKey(const Key('chartPlayButton')), findsOneWidget);
  });

  testWidgets('the band mix shows one shared strip per role', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chartBandMixButton')));
    await tester.pumpAndSettle();
    expect(find.byType(MixerStripView), findsNWidgets(3));
    expect(find.byKey(const Key('bandIntensity')), findsOneWidget);
    expect(find.byKey(const Key('bandSwing')), findsOneWidget);
    expect(find.byKey(const ValueKey('band-voice-comp')), findsOneWidget);
    expect(find.byKey(const ValueKey('band-voice-bass')), findsOneWidget);
    for (final label in ['Chords', 'Bass', 'Drums']) {
      expect(find.text(label), findsOneWidget);
    }
    // Mute is a toggle the strip reflects at once.
    final mute = find.byKey(const ValueKey('mixer-mute-band-drums'));
    expect(
      find.descendant(of: mute, matching: find.byIcon(Icons.volume_up)),
      findsOneWidget,
    );
    await tester.ensureVisible(mute);
    await tester.pumpAndSettle();
    await tester.tap(mute);
    await tester.pump();
    expect(
      find.descendant(of: mute, matching: find.byIcon(Icons.volume_off)),
      findsOneWidget,
    );
  });

  testWidgets(
      'band roles choose independent voices and cancel keeps the selection',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chartBandMixButton')));
    await tester.pumpAndSettle();
    Finder button(String role) => find.byKey(ValueKey('band-voice-$role'));
    Future<void> open(String role) async {
      await tester.ensureVisible(button(role));
      await tester.pumpAndSettle();
      await tester.tap(button(role));
      await tester.pumpAndSettle();
    }

    await open('bass');
    await tester.enterText(find.byType(TextField), 'pluck');
    await tester.pumpAndSettle();
    final pick = find.byKey(const ValueKey('voice-choose-pluckBass'));
    expect(tester.widget<IconButton>(pick).tooltip, 'Choose Plucked bass');
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: button('comp'), matching: find.text('Piano')),
      findsOneWidget,
    );
    final selected = find.descendant(
      of: button('bass'),
      matching: find.text('Plucked bass'),
    );
    expect(selected, findsOneWidget);
    await open('bass');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(selected, findsOneWidget);
  });

  testWidgets('practice settings are set from their own sheet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('chartPracticeButton'));
    expect(tester.widget<IconButton>(button).isSelected, isFalse);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practiceOn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practiceKeys')), findsOneWidget);
    expect(find.byKey(const Key('practiceDropOut')), findsOneWidget);
    // Close the sheet; the toolbar shows practice is on.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(button).isSelected, isTrue);
  });

  testWidgets('restores the working chart from a previous visit',
      (tester) async {
    // What makes leaving the screen non-destructive.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await ChartStore(prefs).saveWorking(parseChartText('| Ebmaj7 |').chart);

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Ebmaj7'), findsOneWidget);
  });

  testWidgets('an explicit initialChart wins over the working slot',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await ChartStore(prefs).saveWorking(parseChartText('| Ebmaj7 |').chart);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: ChartScreen(initialChart: parseChartText('| Abm7 |').chart),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Abm7'), findsOneWidget);
    expect(find.text('Ebmaj7'), findsNothing);
  });
}

/// Autoscroll: the playing bar stays on screen.
void _autoScrollTests() {
  /// A chart long enough that later bars start off screen.
  Chart longChart() => parseChartText(
        '[A]\n${List.filled(8, '| C | Am | F | G |').join('\n')}',
      ).chart;

  Widget scrollHost(Chart chart, ChartBarRef? playing) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChartGridView(chart: chart, playingBar: playing),
          ),
        ),
      );

  testWidgets('a bar below the fold is scrolled into view', (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final chart = longChart();
    await tester.pumpWidget(scrollHost(chart, null));
    await tester.pumpAndSettle();

    final scroll = tester.widget<Scrollable>(find.byType(Scrollable).first);
    expect(scroll.controller?.offset ?? 0, 0, reason: 'starts at the top');

    // Jump the playhead to a late bar.
    await tester.pumpWidget(scrollHost(chart, const ChartBarRef(0, 30)));
    await tester.pumpAndSettle();

    final after = tester
        .widget<Scrollable>(find.byType(Scrollable).first)
        .controller
        ?.offset;
    expect(after, isNotNull);
    expect(after, greaterThan(0), reason: 'the view followed the playhead');
  });

  testWidgets('autoScroll:false leaves the view alone', (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final chart = longChart();
    Widget host(ChartBarRef? playing) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChartGridView(
                chart: chart,
                playingBar: playing,
                autoScroll: false,
              ),
            ),
          ),
        );

    await tester.pumpWidget(host(null));
    await tester.pumpAndSettle();
    await tester.pumpWidget(host(const ChartBarRef(0, 30)));
    await tester.pumpAndSettle();

    final offset = tester
        .widget<Scrollable>(find.byType(Scrollable).first)
        .controller
        ?.offset;
    expect(offset ?? 0, 0);
  });

  testWidgets('no enclosing scrollable is not a crash', (tester) async {
    // The grid is also used inside fixed-height hosts and in tests.
    await tester.pumpWidget(
      host(
        ChartGridView(
          chart: parseChartText('| C | G |').chart,
          playingBar: const ChartBarRef(0, 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

/// The band on the screen.
void _bandTests() {
  Widget screen() => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: const ChartScreen(),
        ),
      );

  testWidgets('the style picker offers every built-in style', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chartStyleMenu')));
    await tester.pumpAndSettle();
    for (final style in kStyles) {
      expect(find.text(style.name), findsWidgets, reason: style.id);
    }
  });

  testWidgets('choosing a style stores it ON the chart', (tester) async {
    // The style is part of the tune, so it must survive a save.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chartStyleMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bossa').last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(ChartStore(prefs).readWorking()?.styleId, 'bossa');
  });

  testWidgets('the chorus count is NOT stored on the chart', (tester) async {
    // How you want to practise today is not what the tune is.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chartChorusMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('×3').last);
    await tester.pumpAndSettle();

    expect(find.text('×3'), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    final saved = ChartStore(prefs).readWorking();
    // Nothing about choruses reached the document.
    expect(saved?.extra?.containsKey('choruses') ?? false, isFalse);
  });
}

/// Transposition on the screen.
void _transposeTests() {
  Widget screen() => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: ChartScreen(
            initialChart: parseChartText('key: Bb\n| Bb | Eb | F7 |').chart,
          ),
        ),
      );

  Future<void> openSheet(WidgetTester tester) =>
      tapMenu(tester, const Key('chartTransposeButton'));

  testWidgets('a reading transposition changes the GRID', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Bb'), findsOneWidget);

    await openSheet(tester);
    await tester.tap(find.byKey(const Key('transposeInstrument_bFlat')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('transposeApply')));
    await tester.pumpAndSettle();

    // A B♭ player reading a B♭ tune sees C.
    expect(find.text('C'), findsOneWidget);
    expect(find.text('Bb'), findsNothing);
  });

  testWidgets('a reading transposition does NOT change the DOCUMENT',
      (tester) async {
    // The bug the whole two-axis design exists to prevent: a capo must not
    // rewrite the tune that gets saved or shared.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await openSheet(tester);
    await tester.tap(find.byKey(const Key('transposeCapo_3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('transposeApply')));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final saved = ChartStore(prefs).readWorking();
    // Nothing was persisted by a display change, and if anything was, it is
    // still the original key.
    if (saved != null) {
      expect(saved.keyFifths, -2, reason: 'still B♭');
    }
  });

  testWidgets('reset returns the grid to concert pitch', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await openSheet(tester);
    await tester.tap(find.byKey(const Key('transposeInstrument_eFlat')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('transposeApply')));
    await tester.pumpAndSettle();
    expect(find.text('Bb'), findsNothing);

    await openSheet(tester);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Bb'), findsOneWidget);
  });

  testWidgets('a sounding transposition moves the grid too', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await openSheet(tester);
    await tester.tap(find.byKey(const Key('transposeSounding_2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('transposeApply')));
    await tester.pumpAndSettle();

    expect(find.text('C'), findsOneWidget, reason: 'B♭ up a tone');
  });
}

/// The explain sheet.
void _explainTests() {
  Widget screen({String? chart}) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: ChartScreen(
            initialChart:
                parseChartText(chart ?? 'key: C\n| Dm7 | G7 | Cmaj7 |').chart,
          ),
        ),
      );

  testWidgets('it explains the chart in roman numerals', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tapMenu(tester, const Key('chartExplainButton'));

    expect(find.text('ii7'), findsOneWidget);
    expect(find.text('V7'), findsOneWidget);
    // The row reads 'Bars 1–3 — ii–V–I in C', so match the phrase within it.
    expect(find.textContaining('ii–V–I in C'), findsOneWidget);
  });

  testWidgets('the depth dial hides the numerals at colours', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tapMenu(tester, const Key('chartExplainButton'));
    expect(find.text('ii7'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    // Colours only: the chord names stay, the analysis goes.
    expect(find.text('ii7'), findsNothing);
    expect(find.text('Dm7'), findsWidgets);
  });

  testWidgets('expert adds the soloing advice', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tapMenu(tester, const Key('chartExplainButton'));
    expect(find.text('D dorian'), findsNothing);

    await tester.tap(find.byIcon(Icons.psychology_outlined));
    await tester.pumpAndSettle();
    expect(find.text('D dorian'), findsOneWidget);
  });

  testWidgets('substitutions appear only at expert depth', (tester) async {
    // They are options a player weighs, not something a learner should read as
    // instruction — so they must not show at the learner setting.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen(chart: 'key: C\n| Dm7 | G7 | Cmaj7 |'));
    await tester.pumpAndSettle();
    await tapMenu(tester, const Key('chartExplainButton'));

    expect(find.textContaining('tritone sub'), findsNothing);

    await tester.tap(find.byIcon(Icons.psychology_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('tritone sub'), findsOneWidget);
    expect(find.textContaining('G7 → Db7'), findsOneWidget);
  });

  testWidgets('a chart with nothing to substitute shows no section',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen(chart: 'key: C\n| C | F | C |'));
    await tester.pumpAndSettle();
    await tapMenu(tester, const Key('chartExplainButton'));
    await tester.tap(find.byIcon(Icons.psychology_outlined));
    await tester.pumpAndSettle();
    expect(find.text('You could also play'), findsNothing);
  });

  testWidgets('it explains what the grid SHOWS, not the stored key',
      (tester) async {
    // A transposed reading must be explained in the key the player is reading,
    // or the numerals contradict the chords in front of them.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(screen(chart: 'key: C\n| C | G7 |'));
    await tester.pumpAndSettle();

    await tapMenu(tester, const Key('chartTransposeButton'));
    await tester.tap(find.byKey(const Key('transposeSounding_2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('transposeApply')));
    await tester.pumpAndSettle();

    await tapMenu(tester, const Key('chartExplainButton'));

    // The chart now reads in D, so the tonic is D — and I is still I.
    expect(find.text('Key of D'), findsOneWidget);
    expect(find.text('I'), findsOneWidget);
  });
}

/// Sharing a chart, both directions.
void _shareTests() {
  Widget screen({String chart = 'key: F\n| F | Bb | C7 |'}) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Provider<AudioService>(
          create: (_) => AudioService(),
          child: ChartScreen(initialChart: parseChartText(chart).chart),
        ),
      );

  /// A fake clipboard, since the real one is a platform channel.
  ({List<String> written, void Function(String) put}) fakeClipboard(
    WidgetTester tester,
  ) {
    final written = <String>[];
    var contents = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          contents = (call.arguments as Map)['text'] as String;
          written.add(contents);
        }
        if (call.method == 'Clipboard.getData') return {'text': contents};
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return (written: written, put: (t) => contents = t);
  }

  testWidgets('copying writes a CB1. token that decodes back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final clipboard = fakeClipboard(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tapMenu(tester, const Key('chartShareButton'));
    await tester.tap(find.byKey(const Key('chartCopyToken')));
    await tester.pumpAndSettle();

    expect(clipboard.written, hasLength(1));
    final decoded = decodeChartToken(clipboard.written.single)!;
    expect(
      decoded.barsInPlayOrder
          .map((b) => b.chordsInOrder.single.chord.text)
          .toList(),
      ['F', 'Bb', 'C7'],
    );
  });

  testWidgets('pasting a token replaces the chart on screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final clipboard = fakeClipboard(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('F'), findsOneWidget);

    clipboard.put(
      encodeChartToken(parseChartText('key: C\n| Dm7 | G7 |').chart),
    );
    await tapMenu(tester, const Key('chartShareButton'));
    await tester.tap(find.byKey(const Key('chartPasteToken')));
    await tester.pumpAndSettle();

    expect(find.text('Dm7'), findsOneWidget);
    expect(find.text('F'), findsNothing);
  });

  testWidgets('a clipboard with no chart says so rather than doing nothing',
      (tester) async {
    // A paste that silently fails reads as a broken button.
    SharedPreferences.setMockInitialValues({});
    final clipboard = fakeClipboard(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    clipboard.put('just some text I copied earlier');
    await tapMenu(tester, const Key('chartShareButton'));
    await tester.tap(find.byKey(const Key('chartPasteToken')));
    await tester.pumpAndSettle();

    expect(find.textContaining('looked like a chart'), findsOneWidget);
    // …and the chart on screen is untouched.
    expect(find.text('F'), findsOneWidget);
  });

  testWidgets('pasting works for a format that is not our own', (tester) async {
    // The button reads whatever the text turns out to be; the user does not
    // have to say which of five formats they copied.
    SharedPreferences.setMockInitialValues({});
    final clipboard = fakeClipboard(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    clipboard.put('{title: Borrowed}\n[Dm7]one [G7]two [Cmaj7]three');
    await tapMenu(tester, const Key('chartShareButton'));
    await tester.tap(find.byKey(const Key('chartPasteToken')));
    await tester.pumpAndSettle();

    expect(find.text('Dm7'), findsOneWidget);
    expect(find.text('Cmaj7'), findsOneWidget);
    // It NAMES what it read, and warns that the bars are its own reading —
    // ChordPro carries no barlines.
    expect(find.textContaining('ChordPro'), findsOneWidget);
    expect(find.textContaining('guessed'), findsOneWidget);
  });

  testWidgets('pasting Nashville numbers realises them in the key',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final clipboard = fakeClipboard(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    clipboard.put('key: C\n| 1 | 6 | 2m7 | 57 |');
    await tapMenu(tester, const Key('chartShareButton'));
    await tester.tap(find.byKey(const Key('chartPasteToken')));
    await tester.pumpAndSettle();

    expect(find.text('C'), findsOneWidget);
    expect(find.text('Am'), findsOneWidget);
    expect(find.text('G7'), findsOneWidget);
  });

  group('the chart library: search and favourites (BB-U4b)', () {
    /// Saves [n] charts so the filter bar appears — it is hidden below four
    /// rows, where a filter is clutter rather than a feature.
    Future<void> seed(WidgetTester tester) async {
      final prefs = await SharedPreferences.getInstance();
      final store = ChartStore(prefs);
      await store.save(
        'Slow Blues',
        parseChartText('key: F\ntempo: 90\n| F7 |').chart,
      );
      await store.save(
        'Fast Blues',
        parseChartText('key: F\ntempo: 180\n| F7 |').chart,
      );
      await store.save(
        'The Waltz',
        parseChartText('meter: 3/4\nkey: C\n| C |').chart,
      );
      await store.save(
        'Bossa',
        parseChartText('key: C\ntempo: 140\n| C |').chart,
      );
    }

    Future<void> openLibrary(WidgetTester tester) async {
      await tapMenu(tester, const Key('chartLibraryButton'));
      await tester.pumpAndSettle();
    }

    testWidgets('a query narrows the list, and says when nothing matches',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed(tester);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await openLibrary(tester);

      expect(find.byKey(const Key('chartRow_Bossa')), findsOneWidget);

      // Two words NARROW: "f 180" is the fast one only.
      await tester.enterText(
        find.byKey(const Key('chartSearchField')),
        'f 180',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartRow_Fast Blues')), findsOneWidget);
      expect(find.byKey(const Key('chartRow_Slow Blues')), findsNothing);
      expect(find.byKey(const Key('chartRow_Bossa')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('chartSearchField')),
        'zebra',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartSearchNone')), findsOneWidget);
    });

    testWidgets('a tag set on a row shows on it and is searchable',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed(tester);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('chartTags_Bossa')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('chartTagsField')),
        'latin, gig',
      );
      await tester.tap(find.byKey(const Key('chartTagsSave')));
      await tester.pumpAndSettle();
      expect(find.textContaining('#gig #latin'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('chartSearchField')),
        'latin',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartRow_Bossa')), findsOneWidget);
      expect(find.byKey(const Key('chartRow_Fast Blues')), findsNothing);
    });

    testWidgets('recently played lists only played charts, newest first',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed(tester);
      final store = ChartStore(await SharedPreferences.getInstance());
      await store.markPlayed('The Waltz', nowMs: 1);
      await store.markPlayed('Bossa', nowMs: 2);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('chartRecentOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartRow_Slow Blues')), findsNothing);
      final bossa = tester.getTopLeft(find.byKey(const Key('chartRow_Bossa')));
      final waltz =
          tester.getTopLeft(find.byKey(const Key('chartRow_The Waltz')));
      expect(bossa.dy, lessThan(waltz.dy), reason: 'last played first');
    });

    testWidgets('starring survives reopening the sheet', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed(tester);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('chartStar_Bossa')));
      await tester.pumpAndSettle();

      // Starred-only shows just that one.
      await tester.tap(find.byKey(const Key('chartFavouritesOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartRow_Bossa')), findsOneWidget);
      expect(find.byKey(const Key('chartRow_The Waltz')), findsNothing);

      // Close and reopen: the star is a persisted fact, not sheet state.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await openLibrary(tester);
      await tester.tap(find.byKey(const Key('chartFavouritesOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chartRow_Bossa')), findsOneWidget);
    });

    testWidgets('deleting a starred chart does not leave the star behind',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed(tester);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('chartStar_Bossa')));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(ChartStore(prefs).favourites(), contains('Bossa'));

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('chartRow_Bossa')),
          matching: find.byIcon(Icons.delete_outline),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        ChartStore(prefs).favourites(),
        isNot(contains('Bossa')),
        reason: 'a deleted chart must not come back starred',
      );
    });
  });
}
