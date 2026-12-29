import 'dart:async';

import 'package:comet_beat/core/audio/daw_project_codec.dart';
import 'package:comet_beat/core/audio/tts/prebaked_narration.dart';
import 'package:comet_beat/core/audio/tts/tts_asset_cache.dart';
import 'package:comet_beat/core/audio/tts/tts_neural.dart';
import 'package:comet_beat/core/audio/voice_options.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/debug_service.dart';
import 'package:comet_beat/core/services/error_log.dart';
import 'package:comet_beat/core/services/profile_service.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/core/services/sri_service.dart';
import 'package:comet_beat/core/services/transcription_config_service.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/core/services/tray_store.dart';
import 'package:comet_beat/core/services/tts_service.dart';
import 'package:comet_beat/core/services/undo_service.dart';
import 'package:comet_beat/core/storage/database_io.dart'
    if (dart.library.js_interop) 'package:comet_beat/core/storage/database_web.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/core/tray/tray.dart';
import 'package:comet_beat/features/games/composition/tab_document_codec.dart';
import 'package:comet_beat/features/games/game_registry.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/games/tutorial_gate.dart';
import 'package:comet_beat/features/home/screens/home_screen.dart';
import 'package:comet_beat/features/sound_lab/instrument_library_store.dart';
import 'package:comet_beat/features/sound_lab/soundfont_persist.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/theme.dart';
import 'package:crisp_notation/crisp_notation.dart' show Bravura;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // First, before anything can fail: catch what escapes a build or an
  // unawaited future, and keep it (Settings ▸ Debug ▸ Error log).
  installErrorHandlers(ErrorLog.instance);
  unawaited(ErrorLog.instance.load());
  // Per the crisp_notation contract (CONTRACT.md §6): await the SMuFL metadata
  // up front so the first StaffView frame is never empty.
  await Bravura.load();
  // Real app only: auto-pop a game's first-run tutorial (off by default so it
  // never interrupts widget tests, which don't run main()).
  autoShowTutorials = true;
  // WS-W1b — teach `Project` to carry a tab. Its own doc comment says "call
  // once at start-up"; until now nothing did, so a tab track would have been
  // carried as `unreadable` despite a working codec existing. The other three
  // kinds are built in to `project_codec.dart`; tab registers from its own side
  // because `TabDocument` reaches Flutter through `crisp_notation`.
  registerTabProjectCodec();
  // WS-W1c — and audio, for the same reason: `projectToJson` needs a PCM
  // render callback that the pure container must not hold, so it registers
  // from this side.
  registerAudioProjectCodec();
  // Learner profiles decide WHICH keys the per-learner stores read, so the
  // active one has to be known before any of them loads.
  await _openLearners();
}

Future<void> _openLearners() async {
  try {
    LearnerData.database ??= await openLearnerDatabase();
    final profiles = ProfileService();
    await profiles.load();
    runApp(CometBeatApp(profiles: profiles));
  } catch (error, stack) {
    // Don't create an empty preferences store if the migrated database is
    // temporarily unavailable. Allow retry without restarting the app.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    var retrying = false;
    runApp(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            final strings = AppLocalizations.of(context)!;
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(strings.learnerStorageFailed),
                      FilledButton(
                        onPressed: () async {
                          if (retrying) return;
                          retrying = true;
                          await _openLearners();
                        },
                        child: Text(strings.libraryRetry),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class CometBeatApp extends StatelessWidget {
  const CometBeatApp({super.key, this.profiles});

  /// The already-loaded profiles from [main]. Null (a test pumping the app
  /// bare) gets a fresh service holding just the default learner.
  final ProfileService? profiles;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (profiles case final loaded?)
          ChangeNotifierProvider<ProfileService>.value(value: loaded)
        else
          ChangeNotifierProvider(create: (_) => ProfileService()),
        ChangeNotifierProvider(
          create: (context) {
            final sri = SriService()..loadSriData();
            context.read<ProfileService>().addReloader(sri.loadSriData);
            return sri;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsService()..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => TranscriptionConfigService()..load(),
        ),
        Provider<AudioService>(
          // Route playback to the speaker up front (see configurePlaybackRoute:
          // guards against the mic leaving the session on the quiet earpiece).
          create: (_) => AudioService()..configurePlaybackRoute(),
          dispose: (_, service) => service.dispose(),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final progress = ProgressService()..load();
            context.read<ProfileService>().addReloader(progress.load);
            return progress;
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final songs = UserSongsService()..load();
            context.read<ProfileService>().addReloader(songs.load);
            return songs;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => DebugService()..load(),
        ),
        // WS-W2/W4 — ONE transport and ONE undo history for the whole app, so
        // surfaces can follow each other instead of each running a private
        // clock and a private stack. App-wide on purpose: two instances would
        // be the very problem these replace.
        // WS-W1b — the app's ONE Project. Nothing constructed a Project before
        // this, so WS-W1's container was inert and WS-X1/W5/W6 could not start.
        ChangeNotifierProvider(
          create: (_) => ProjectService(),
        ),
        ChangeNotifierProvider(
          create: (_) => TransportService(),
        ),
        ChangeNotifierProvider(
          create: (_) => UndoService(),
        ),
        ChangeNotifierProvider(
          create: (context) => DawService(history: context.read<UndoService>()),
        ),
        // WS-X6 — the clipboard, and it has to live HERE. Every surface falls
        // back to a private one when none is in scope, which is right for a
        // screen mounted bare by the games registry and wrong for the app: with
        // no shared instance above the navigator, "one shelf across every
        // editor" is false and closing a screen loses what you put on it.
        // Plain `Provider`, not `ChangeNotifierProvider`: `TrayService` is
        // deliberately Flutter-free so the model tests need no binding, and the
        // panel subscribes to it directly.
        Provider(
          create: (_) {
            final tray = TrayService();
            // WS-X6 slice 3b — restore what was on it, then keep it saved. Fire
            // and forget: the clipboard filling in a frame later is fine, and
            // blocking start-up on a preferences read would not be.
            unawaited(
              SharedPreferences.getInstance()
                  .then((prefs) => TrayStore(prefs).attach(tray)),
            );
            return tray;
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            // Neural narration voices (CrispASR: small Piper voices + Kokoro)
            // where libcrispasr runs; the platform voice (flutter_tts) covers
            // everywhere else and is the fallback. Playback goes through
            // AudioService so the master sound switch still governs it.
            final audio = context.read<AudioService>();
            final neural = createNeuralTts(
              play: audio.playWavBytes,
              stopPlayback: audio.stop,
            );
            // Pre-baked neural narration. Default (BUNDLED MODE): WAVs read from
            // the app assets — the practical neural voice on web, inert until
            // strings are baked in. If built with
            // `--dart-define=NARRATION_PACK_BASE=<https url>` (PACK MODE): clips
            // are fetched from that host + cached (IndexedDB on web) instead of
            // bundled, so the web build ships without the ~40 MB of audio (#7).
            const packBase = String.fromEnvironment('NARRATION_PACK_BASE');
            final prebaked = PrebakedNarrationBackend(
              play: audio.playWavBytes,
              stopPlayback: audio.stop,
              cache: packBase.isEmpty ? null : createTtsAssetCache(),
              remoteBase: packBase.isEmpty ? null : packBase,
            );
            return TtsService(neural: neural, prebaked: prebaked)
              ..loadNarrationPrefs();
          },
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) {
          // Keep the audio voice + master sound switch in sync with settings.
          context.read<AudioService>()
            ..instrument = settings.instrument
            ..voice = settings.voice;
          context.read<AudioService>().soundOn = settings.soundOn;
          context.read<TtsService>().soundOn = settings.soundOn;
          context.read<TtsService>().narrationOn = settings.narrationOn;
          _ensureLibraryVoiceResolved(settings);
          return MaterialApp(
            onGenerateTitle: (context) =>
                AppLocalizations.of(context)?.appTitle ?? 'CometBeat',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            locale: settings.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('de')],
            home: const _StartupRouter(),
          );
        },
      ),
    );
  }
}

/// Library voices persist as a `lib:<name>` id that [resolveVoiceSync] can't
/// build (it needs the InstrumentLibraryStore). On startup, resolve it ONCE per
/// id: load the store, find the saved instrument, and hand its built voice back
/// to settings (which pushes it to AudioService on the next rebuild).
final Set<String> _attemptedLibraryVoices = <String>{};

void _ensureLibraryVoiceResolved(SettingsService settings) {
  final name = libraryVoiceName(settings.voiceId);
  if (name == null ||
      settings.voice != null ||
      !_attemptedLibraryVoices.add(settings.voiceId)) {
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final items = await InstrumentLibraryStore().load();
    final matches = items.where((s) => s.name == name);
    if (matches.isEmpty) return;
    final inst =
        await resolveSavedVoice(matches.first); // handles soundfont_ref
    if (inst != null) {
      await settings.setVoiceId(settings.voiceId, resolvedVoice: inst);
    }
  });
}

/// Shows the home screen; on web, a `?game=<gameId>` query parameter opens
/// that game directly — deep links for testing and sharing.
class _StartupRouter extends StatefulWidget {
  const _StartupRouter();

  @override
  State<_StartupRouter> createState() => _StartupRouterState();
}

class _StartupRouterState extends State<_StartupRouter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final gameId = Uri.base.queryParameters['game'];
      if (gameId == null || !mounted) return;
      for (final games in kGamesByModule.values) {
        for (final game in games) {
          if (game.id == gameId) {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: game.builder));
            return;
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => const HomeScreen();
}
