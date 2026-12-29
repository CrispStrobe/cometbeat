import 'package:comet_beat/core/harmony/band_playback.dart';
import 'package:comet_beat/core/harmony/chart_text.dart';
import 'package:comet_beat/core/harmony/form_realizer.dart';
import 'package:comet_beat/core/harmony/style_library.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/features/harmony/chart_loop_button.dart';
import 'package:comet_beat/features/harmony/chart_transport.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final german in [false, true]) {
    testWidgets('choose and cancel section repeats (German: $german)',
        (tester) async {
      final bars = planBand(
        parseChartText('tempo: 120\n[A]\n| C | F |\n[B]\n| G | C |').chart,
        style: styleFor('straight'),
        form: const FormOptions(countIn: false, ending: false),
      )!
          .bars;
      final t = ChartTransport(TransportService())..start(bars);
      t.enqueueNext();
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(german ? 'de' : 'en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, update) => ChartLoopButton(
                transport: t,
                onChanged: () => update(() {}),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.byIcon(Icons.repeat));
      expect(
        find.text(german ? 'Noch 1 Mal wiederholen' : 'Repeat 1 more time'),
        findsOneWidget,
      );
      await tap(
        find.text(german ? 'Endlos wiederholen' : 'Repeat until stopped'),
      );
      expect(t.loop, (first: 0, last: 1));
      await tap(find.byIcon(Icons.repeat_on));
      expect(t.loop, isNull);
      await tap(find.byIcon(Icons.repeat));
      // Playback crosses into B while the player is choosing a repeat count.
      t.enqueueNext();
      t.enqueueNext();
      t.transport.advance(4000);
      await tap(
        find.text(german ? 'Noch 2 Mal wiederholen' : 'Repeat 2 more times'),
      );
      expect(t.loop, (first: 0, last: 1));
      expect(
        [for (var i = 0; i < 6; i++) t.enqueueNext()!.bar],
        [0, 1, 0, 1, 2, 3],
      );
      expect(t.loop, isNull);
    });
  }
}
