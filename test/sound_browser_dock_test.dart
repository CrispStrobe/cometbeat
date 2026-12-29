import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/fx_preset_sheet.dart';
import 'package:comet_beat/shared/widgets/project_browser_sheet.dart';
import 'package:comet_beat/shared/widgets/sound_browser_dock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host(Widget child, {String language = 'en'}) => MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Home copies the full saved chain without opening a project',
      (tester) async {
    final store = FxPresetStore(await SharedPreferences.getInstance());
    await store.save(
      'Warm',
      parseFxChain('gain gainDb=-6 | !reverb mix=20%').chain,
    );
    final project = ProjectService();
    final before = project.project;
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showProjectBrowserSheet(context, service: project),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final tab = find.widgetWithText(Tab, 'Saved chains');
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy chain'));
    await tester.pumpAndSettle();
    expect(copied, store.find('Warm')!.chain);
    expect(project.project, same(before));
    expect(find.byType(FxPresetList), findsOneWidget);
  });

  testWidgets(
      'the open dock follows rack saves and does not apply canceled drags',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final prefs = await SharedPreferences.getInstance();
    final store = FxPresetStore(prefs);
    var edits = 0;
    await tester.pumpWidget(
      _host(
        SoundBrowserDock(
          open: true,
          onClose: () {},
          showVoices: false,
          child: SoundDropTarget(
            onPreset: (_) => edits++,
            child: const SizedBox.expand(),
          ),
        ),
        language: 'de',
      ),
    );
    await tester.pumpAndSettle();
    final preset = find.byKey(const Key('fx-preset-Warm'));
    expect(preset, findsNothing);
    await store.save('Warm', parseFxChain('lowpass freq=800').chain);
    await tester.pumpAndSettle();
    final start = tester.getCenter(preset);
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(32, 0));
    await tester.pump();
    await drag.moveTo(tester.getCenter(find.byType(SoundDropTarget)));
    await tester.pump();
    expect(edits, 0);
    await drag.moveTo(start);
    await drag.up();
    await tester.pumpAndSettle();
    expect(edits, 0);
    await store.remove('Warm');
    await tester.pumpAndSettle();
    expect(preset, findsNothing);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byType(FxPresetList), findsNothing);
    expect(find.byType(SoundDropTarget), findsOneWidget);
  });

  testWidgets('a partially readable chain cannot replace a rack',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'fx_presets_v1': '[{"name":"Old","chain":"gain gainDb=-3 | missingFx"}]',
    });
    var picked = false;
    await tester.pumpWidget(_host(FxPresetList(onPick: (_) => picked = true)));
    await tester.pumpAndSettle();
    expect(find.text('This chain could not be read.'), findsOneWidget);
    await tester.tap(find.text('Old'));
    await tester.pumpAndSettle();
    expect(picked, isFalse);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Old'), findsNothing);
  });
}
