// lib/features/games/composition/daw_screen.dart
//
// The Multitrack — the DAW Workshop tool (docs/DAW_SCOPING.md). Clips from any
// module sit on tracks in time; Play BAKES the whole arrangement offline
// (renderTimeline, per-source cache) and plays it. A "vector, not bitmap"
// arranger: each clip references its source MODEL and renders on demand.
//
// It seeds demo clips (a beat + a tune) and receives real clips from every
// module's "Send to DAW". A to-scale timeline under a second-by-second ruler:
// clips are drawn at their render duration and dragged along the lane to
// reposition in time (with optional grid-snapping); per-track mute; tap a clip
// for its inspector (volume + fades, freeze, remove), ✕ to remove; Merge-all,
// undo/redo, project save/load, direct audio import, and WAV/MP3 export.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/beat_to_tracker.dart'
    show drumSongFromClip;
import 'package:comet_beat/core/audio/crisp_dsp/loudness.dart';
import 'package:comet_beat/core/audio/crisp_dsp/resample.dart';
import 'package:comet_beat/core/audio/crisp_dsp/time_stretch.dart'
    show StretchQuality;
import 'package:comet_beat/core/audio/daw_edits.dart'
    show ClipStats, GeneratorShape, clipStatsOf;
import 'package:comet_beat/core/audio/daw_project.dart' show projectToJson;
import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_tempo_map.dart'
    show TempoMap, kMaxBpm, kMinBpm;
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart'
    show formatFxChain, fxChainStringIsLossless, parseFxChain;
import 'package:comet_beat/core/audio/fx/fx_params.dart'
    show fxParamCaption, fxParamSpecs, fxSliderStep, fxTypeLabel;
import 'package:comet_beat/core/audio/loop_engine.dart'
    show
        DrumRowsPattern,
        GrooveSpec,
        LoopEngine,
        LoopMeter,
        LoopTiming,
        PatternCell,
        kPatternSteps;
import 'package:comet_beat/core/audio/loop_track_length.dart' show takeSteps;
import 'package:comet_beat/core/audio/loudness_advice.dart';
import 'package:comet_beat/core/audio/synth.dart'
    show Drum, kSampleRate, wavBytes;
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show SampleInstrument, TrackerInstrument;
import 'package:comet_beat/core/audio/tracker_song.dart' show TrackerSong;
import 'package:comet_beat/core/audio/transcription/transcription_service.dart'
    show transcribePcmToScore;
import 'package:comet_beat/core/audio/voice_clip_recorder.dart';
import 'package:comet_beat/core/interop/daw_lane.dart';
import 'package:comet_beat/core/interop/drag_payload.dart';
import 'package:comet_beat/core/interop/project_bridge.dart'
    show AppMode, ProjectBridge;
import 'package:comet_beat/core/project/project_link.dart';
import 'package:comet_beat/core/project/project_monitor.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/core/tray/tray.dart';
import 'package:comet_beat/features/games/composition/automation_curve_editor.dart';
import 'package:comet_beat/features/games/composition/daw_help_sheet.dart';
import 'package:comet_beat/features/games/composition/daw_marked_range.dart';
import 'package:comet_beat/features/games/composition/daw_selection.dart';
import 'package:comet_beat/features/games/composition/editor_transport.dart';
import 'package:comet_beat/features/games/composition/groove_notation.dart'
    show grooveParts;
import 'package:comet_beat/features/games/composition/mixer_console_screen.dart'
    show showMixerConsoleSheet;
import 'package:comet_beat/features/games/composition/spectrogram_view.dart'
    show showSpectrogramDialog;
import 'package:comet_beat/features/games/widgets/game_app_bar.dart';
import 'package:comet_beat/features/sound_lab/my_instruments_sheet.dart'
    show showMyInstrumentsSheet;
import 'package:comet_beat/features/sound_lab/my_samples_sheet.dart';
import 'package:comet_beat/features/sound_lab/sample_clip_store.dart';
import 'package:comet_beat/features/sound_lab/sample_extractor_screen.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart'
    show CompositionWorkshopScreen;
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/keymap/intents.dart';
import 'package:comet_beat/shared/keymap/keymap.dart';
import 'package:comet_beat/shared/keymap/keymap_service.dart';
import 'package:comet_beat/shared/keymap/keymap_sheet.dart';
import 'package:comet_beat/shared/music/music_picker.dart'
    show showMusicPickerWithLicense;
import 'package:comet_beat/shared/music/score_router.dart'
    show
        openDrumPattern,
        openGroove,
        openScoreInTab,
        openScoreInWorkshop,
        openTrackerSong,
        showScoreDestinations;
import 'package:comet_beat/shared/music_io/audio_export.dart'
    show AudioStem, showAudioExportSheet, showAudioStemsExportSheet;
import 'package:comet_beat/shared/music_io/audio_import.dart'
    show importAudioAsync, kAudioImportExtensions;
import 'package:comet_beat/shared/music_io/deliver_export.dart';
import 'package:comet_beat/shared/music_io/export_sheet.dart';
import 'package:comet_beat/shared/music_io/music_export.dart'
    show showMusicExportSheet;
import 'package:comet_beat/shared/undo/undo_history_sheet.dart';
import 'package:comet_beat/shared/widgets/fx_preset_sheet.dart';
import 'package:comet_beat/shared/widgets/open_in_menu.dart' show OpenInMenu;
import 'package:comet_beat/shared/widgets/sound_browser_dock.dart';
import 'package:comet_beat/shared/widgets/transport_bar.dart';
import 'package:comet_beat/shared/widgets/tray_panel.dart';
import 'package:crisp_notation/crisp_notation.dart'
    show
        Clef,
        DurationBase,
        Measure,
        MultiPartScore,
        NoteDuration,
        NoteElement,
        Pitch,
        Score,
        Step;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, HardwareKeyboard, KeyDownEvent;
import 'package:provider/provider.dart';

part 'daw_screen_mixing.dart';

/// Test handle onto the running arranger.
@visibleForTesting
abstract interface class DawTester {
  int get trackCount;
  int get clipCount;
  bool get isPlaying;

  /// The playhead position (ms); rests at the seek marker when stopped.
  double get playheadMs;

  /// Move the play-start / resting playhead (as clicking the ruler does).
  void seekTo(double ms);

  /// WS-A3 — select a clip, as tapping its checkbox does. Every keyboard verb
  /// on this surface acts on the selection, so a test cannot drive one without
  /// making a selection first.
  void selectClip(int track, int index);

  /// Whether playback loops back to the start at the end of the arrangement.
  bool get loopOn;
  void toggleLoop();
  bool isTrackMuted(int track);
  void toggleTrackMute(int track);

  /// Per-track volume fader (linear gain).
  void setTrackGain(int track, double gain);
  double trackGain(int track);

  /// Solo a track (while any track is soloed, only soloed tracks are heard).
  void toggleTrackSolo(int track);
  bool isTrackSoloed(int track);

  /// Track management: add an empty lane, remove one (min one kept), rename.
  void addTrack();
  void removeTrack(int track);
  void renameTrack(int track, String name);
  String trackName(int track);
  void addDemoBeat();
  void addDemoTune();
  void addSampleClip(SampleClip clip);
  void clear();
  void play();
  void stop();

  /// WS-W1c — put this timeline in the project as an audio track, so it can be
  /// mixed alongside the other kinds. Returns the new track's id, or null when
  /// no project is provided.
  String? addToProject({String? name});

  /// WS-X2 test seam: drop [payload] on lane [track], skipping the confirmation
  /// (the dialog is the shape all four targets share). Returns whether a clip
  /// landed.
  Future<bool> debugDropOnLane(MusicDragPayload payload, int track);

  /// WS-X1 — open a project track LIVE, so edits go back to it rather than to a
  /// copy. False when there is no project, the track is not audio, or it cannot
  /// be read.
  bool openProjectTrack(String trackId);
  bool get hasLiveProjectLink;
  bool writeBackToProject();

  /// Merge/convert: flatten every clip into one baked audio take; freeze a
  /// single live clip to audio; whether a clip is already baked; remove a clip.
  void mergeAll();
  void freezeClip(int track, int index);
  bool isClipFrozen(int track, int index);
  void removeClip(int track, int index);
  void duplicateClip(int track, int index);

  /// Split the clip at [atMs] (timeline ms) into two; [canSplitClip] is true
  /// only when the cut falls strictly inside the clip.
  void splitClip(int track, int index, double atMs);
  bool canSplitClip(int track, int index, double atMs);
  void crossfadeWithNext(int track, int index);
  bool canCrossfadeWithNext(int track, int index);

  /// Reverse the clip's audio (bakes it to a backwards take).
  void reverseClip(int track, int index);

  /// Normalize the clip to a peak target (bakes it).
  void normalizeClip(int track, int index);

  /// Invert the clip's phase (bakes it).
  void invertClip(int track, int index);

  /// Remove the clip's DC offset (bakes it).
  void removeClipDcOffset(int track, int index);

  /// Strip silence from the clip's edges (bakes it; the clip slides later by
  /// the leading silence so the audio keeps its place).
  void trimSilenceFromClip(int track, int index);

  /// Amplify the clip by [db] (bakes it).
  void amplifyClip(int track, int index, double db);

  /// Cut the marked range out of the given tracks / keep only what's inside it.
  int silenceRange(Iterable<int> tracks, double startMs, double endMs);
  int cropToRange(Iterable<int> tracks, double startMs, double endMs);

  /// Measured peak/RMS/duration/clipping for a clip's played window.
  ClipStats clipStats(int track, int index);

  /// Move a clip to another lane (drag-and-drop, or the inspector's picker).
  /// Returns its index in the new lane, or -1 if the move wasn't possible.
  int moveClipToTrack(int fromTrack, int index, int toTrack, {double? startMs});

  /// Render ONE lane on its own, for a stem export.
  Float64List bakeTrack(int track);

  /// Generate a steady tone / noise / silence onto its own new lane.
  void generateClip({
    required GeneratorShape shape,
    double freq,
    double seconds,
    double amp,
  });

  /// Timeline zoom: pixels per second, and the in/out/fit controls.
  double get pxPerSecond;
  void zoomIn();
  void zoomOut();
  void zoomToFit();

  /// Whether playback loops the marked range rather than the whole
  /// arrangement — true when looping is on AND a range is marked.
  bool get loopsMarkedRange;

  /// Peak and RMS (linear, 0..1) of what is sounding right now — 0 when
  /// stopped. Reads the baked buffer at the playhead, so it measures the mix
  /// actually being played, post-FX.
  ({double peak, double rms}) get playbackLevel;

  /// Record from the mic onto a new lane (O14). No-op without a microphone.
  Future<void> recordClip();
  bool get isRecording;

  /// Test seam: the mic can't run under the headless binding, so tests inject
  /// the captured audio instead of capturing it.
  void debugAddRecordedClip(Float64List pcm);

  /// Whether a clip is engraved music that can be voiced with an instrument, and
  /// the per-clip / per-track instrument assignment (null = default synth). The
  /// instrument comes from the assets Instruments/Samples library.
  bool isScoreClip(int track, int index);
  TrackerInstrument? clipInstrument(int track, int index);
  void setClipInstrument(int track, int index, TrackerInstrument? inst);
  void setTrackInstrument(int track, TrackerInstrument? inst);

  /// Resample the clip by [factor] — tape-style speed/pitch (2× faster, 0.5×
  /// slower). Bakes to a fixed take.
  void resampleClip(int track, int index, double factor);

  /// Timeline: move a clip in time, and read a clip's start + to-scale duration.
  void moveClip(int track, int index, double startMs);
  double clipStartMs(int track, int index);
  double clipDurationMs(int track, int index);

  /// Whether the arrangement can be exported (has audible content).
  bool get canExport;

  /// Undo / redo the last edits.
  void undo();
  void redo();
  bool get canUndo;
  bool get canRedo;

  /// Per-clip gain + fade lengths.
  void setClipGain(int track, int index, double gain);
  double clipGain(int track, int index);
  void setClipPan(int track, int index, double pan);
  double clipPan(int track, int index);
  void setClipWidth(int track, int index, double width);
  double clipWidth(int track, int index);
  void setClipFades(
    int track,
    int index, {
    double? fadeInMs,
    double? fadeOutMs,
    DawFadeCurve? fadeInCurve,
    DawFadeCurve? fadeOutCurve,
  });
  double clipFadeInMs(int track, int index);
  double clipFadeOutMs(int track, int index);
  DawFadeCurve clipFadeInCurve(int track, int index);
  DawFadeCurve clipFadeOutCurve(int track, int index);

  /// Non-destructive per-clip trim (ms into the source render).
  void setClipTrim(
    int track,
    int index, {
    double? trimStartMs,
    double? trimEndMs,
  });
  double clipTrimStartMs(int track, int index);
  double clipTrimEndMs(int track, int index);
  double clipSourceMs(int track, int index);

  /// Drag-snapping to the beat grid, and the project tempo that defines it.
  void toggleSnap();
  bool get snapOn;
  double get bpm;
  void setBpm(double value);

  /// Test seam: the length (samples) the arrangement bakes to.
  int debugBakeLength();
}

/// Every effect the Audio Editor offers, in MENU order — grouped basics,
/// modulation, filters, dynamics, pitch/time, then the voice shapers. One list
/// feeds all four scopes (clip, track, bus, master) and the marked-range action.
///
/// Deliberately hand-ordered rather than `DawClipEffectType.values`, because the
/// grouping is what makes a 29-item menu usable. The cost of that is drift: an
/// effect appended to the enum and forgotten here still exists, still renders,
/// and is simply unreachable in the app — nothing fails. `daw_screen_test.dart`
/// asserts this list covers the enum, so the omission surfaces as a test
/// failure naming the missing effect.
const kDawClipEffectTypes = <DawClipEffectType>[
  DawClipEffectType.gain,
  DawClipEffectType.pan,
  // A4 — the stereo field, next to the other level controls.
  DawClipEffectType.stereoWidth,
  DawClipEffectType.autoPan,
  DawClipEffectType.swapChannels,
  DawClipEffectType.centreCancel,
  DawClipEffectType.crossfeed,
  DawClipEffectType.remix,
  DawClipEffectType.reverb,
  DawClipEffectType.delay,
  DawClipEffectType.chorus,
  DawClipEffectType.flanger,
  DawClipEffectType.ringMod,
  DawClipEffectType.distortion,
  DawClipEffectType.bitCrush,
  DawClipEffectType.lowpass,
  DawClipEffectType.highpass,
  DawClipEffectType.bandpass,
  DawClipEffectType.notch,
  DawClipEffectType.peakingEq,
  DawClipEffectType.lowShelf,
  DawClipEffectType.highShelf,
  // A2 — the broad curves, with the other tone shaping.
  DawClipEffectType.tilt,
  DawClipEffectType.loudness,
  DawClipEffectType.deEmphasis,
  DawClipEffectType.contrast,
  DawClipEffectType.phaser,
  DawClipEffectType.autoWah,
  // A1 — the rest of the filter set, kept with the other filters. The gentle
  // one-poles sit next to their resonant two-pole namesakes, and the two
  // specialists (a filter typed as coefficients, a 90° phase rotator) come last
  // in the group because they are tools rather than colours.
  DawClipEffectType.allpass,
  DawClipEffectType.onePoleLowpass,
  DawClipEffectType.onePoleHighpass,
  DawClipEffectType.sincFilter,
  DawClipEffectType.biquadRaw,
  DawClipEffectType.hilbert,
  DawClipEffectType.convolutionReverb,
  // A5 — the repair tools, before the creative ones: a recording gets fixed
  // first and shaped second.
  DawClipEffectType.noiseReduce,
  DawClipEffectType.humRemove,
  DawClipEffectType.declick,
  DawClipEffectType.declip,
  DawClipEffectType.dcShift,
  DawClipEffectType.compressor,
  DawClipEffectType.gate,
  // A3 — with the other dynamics.
  DawClipEffectType.limiter,
  DawClipEffectType.deEsser,
  DawClipEffectType.multibandCompressor,
  DawClipEffectType.pitchShift,
  DawClipEffectType.pitchBend,
  DawClipEffectType.timeStretch,
  DawClipEffectType.tremolo,
  DawClipEffectType.vocoder,
  DawClipEffectType.voiceShape,
  DawClipEffectType.voiceChipmunk,
  DawClipEffectType.voiceDeep,
  DawClipEffectType.voiceRobot,
  DawClipEffectType.voiceRadio,
];

/// WS-T3 — what the Audio Editor actually does, so its keymap sheet lists only
/// shortcuts that work HERE. Listing ones that do nothing on this screen would
/// be worse than listing none.
const Set<AppIntent> kDawIntents = {
  AppIntent.transportToggle,
  AppIntent.editDelete,
  AppIntent.editUndo,
  AppIntent.editRedo,
  // WS-A3 — "four shortcuts today, on a surface that lives on shortcuts".
  AppIntent.clipSplit,
  AppIntent.trimToSelection,
  AppIntent.nudgeLeft,
  AppIntent.nudgeRight,
  AppIntent.markerPrevious,
  AppIntent.markerNext,
  AppIntent.toggleMute,
  AppIntent.toggleSolo,
};

class DawScreen extends StatefulWidget {
  const DawScreen({super.key, this.initialRange});

  /// Reveal a section once. Subsequent seeks, marks and zooms belong to the user.
  final DawSectionRange? initialRange;

  @override
  State<DawScreen> createState() => _DawScreenState();
}

class _DawScreenState extends State<DawScreen>
    with SingleTickerProviderStateMixin
    implements DawTester {
  bool _playing = false;
  final _selection = DawSelection();
  Set<int> get _selectedTracks => _selection.tracks;
  Set<DawClipTarget> get _selectedClips => _selection.clips;
  final List<DawClipCopy> _clipClipboard = <DawClipCopy>[];

  /// Mark In / Mark Out (daw_marked_range.dart).
  final _range = DawMarkedRange();
  final _timeScroll = ScrollController(keepScrollOffset: false);
  final _laneScroll = ScrollController(keepScrollOffset: false);

  // Playhead: driven by the Ticker's own elapsed (NOT wall-clock), so it stays
  // in step with the baked audio AND is deterministic under `tester.pump`.
  //
  // WS-W2: the tick computes `_seekMs + elapsed`, i.e. an ABSOLUTE position
  // read from an authority — not an accumulated delta. That is why the shared
  // transport is fed with `syncTo` rather than `advance`; accumulating would
  // drift away from the baked audio one dropped frame at a time.
  late final Ticker _ticker;
  final ValueNotifier<double> _positionMs = ValueNotifier<double>(0);
  double _totalMs = 0;
  bool _loop = false;

  /// Timeline zoom multiplier over [_basePxPerSecond] (O8).
  double _zoom = 1;

  /// The last baked mix, kept so the meters (O12) can measure what's playing.
  Float64List? _bakedPcm;

  /// The app-wide transport, when one is provided. Null when the screen is
  /// mounted without a provider tree, so every use is null-safe rather than
  /// forcing existing tests to grow one.
  /// The transport this screen plays against.
  ///
  /// ⚠️ Shared when one is provided, PRIVATE otherwise — the same rule the undo
  /// fold-in follows, and for the same reason: the games registry and most of
  /// this screen's own tests mount it bare, and a surface whose transport bar
  /// disappears depending on how it was reached is worse than one that never
  /// had it. One code path either way.
  TransportService get _transport => _sharedTransport ?? _ownTransport;
  final _ownTransport = TransportService();
  TransportService? _sharedTransport;

  /// O14 — the app's one mic-facing capture path, shared with the Tracker.
  final VoiceClipRecorder _recorder = VoiceClipRecorder();
  bool _recording = false;

  /// WS-X6 — whether the clipboard band is showing.
  bool _trayOpen = false;
  bool _browserOpen = false;

  /// The shared clipboard, or a private one when this screen is mounted bare.
  final TrayService _ownTray = TrayService();
  TrayService? _sharedTray;
  TrayService get _tray => _sharedTray ?? _ownTray;

  /// Copy the underlying music, independent of lane effects and clip trims.
  /// A whole groove stays editable in Loop Studio. Rendering or engraving it
  /// here would discard tracks before the destination is even known.
  void _copyClipMusic(int track, int index) {
    final clip = _daw.timeline.tracks[track].clips[index];
    final source = clip.source;
    final music = source is GrooveSource
        ? (AppMode.loop, source.spec)
        : _clipSymbolicDoc(source);
    if (music == null) return;
    final (kind, document) = music;
    _tray.add(
      kind: kind,
      label: '${_daw.trackName(track)} · ${index + 1}',
      document: document is TrackerSong ? document.snapshot() : document,
      credits: clip.credits.isEmpty ? null : clip.scoreCredits,
    );
    setState(() => _trayOpen = true);
  }

  /// This clip's audio as a playable voice, or null when it has none.
  ///
  /// Only a real audio source qualifies. A groove or score clip is a DOCUMENT
  /// that happens to live on a lane; rendering it to a sample here would put a
  /// frozen bounce on the clipboard under a name that suggests otherwise.
  SampleInstrument? _sampleInstrumentFor(int track, int index) {
    if (index >= _daw.timeline.tracks[track].clips.length) return null;
    final source = _daw.timeline.tracks[track].clips[index].source;
    if (source is! SampleSource) return null;
    if (source.pcm.isEmpty) return null;
    final name = _daw.trackName(track);
    return SampleInstrument(name.isEmpty ? 'Sample' : name, source.pcm);
  }

  void _placeFromTray(TrayItem item) {
    // An INSTRUMENT is a voice, and a lane holds clips: there is nothing here
    // for it to become. Ignored rather than turned into an empty clip, which
    // would look like it worked.
    final payload = item.payload;
    if (payload == null) return;
    _dropOnLane(
      payload,
      _selectedTracks.isEmpty ? 0 : _selectedTracks.reduce(math.min),
    );
  }

  @override
  void initState() {
    super.initState();
    // So a shared-history row reads "Audio Editor" rather than "audio".
    // Registered from the surface that owns the scope, so the shared sheet does
    // not have to import every feature to learn their names.
    registerUndoScopeName(DawService.kUndoScope, 'Audio Editor');
    _ticker = createTicker(_onTick);
    final focus = widget.initialRange;
    if (focus != null) {
      _range
        ..markIn(focus.startMs)
        ..markOut(focus.endMs);
      _selectedTracks.add(focus.track);
      _seekMs = _positionMs.value = focus.startMs;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _revealSection(focus));
    }
  }

  void _revealSection(DawSectionRange focus) {
    if (!mounted || !_timeScroll.hasClients || !_laneScroll.hasClients) return;
    _binding.publish(ms: focus.startMs);
    final lane = _laneScroll.position;
    final bottom = _rulerHeight + (focus.track + 1) * _laneHeight;
    _laneScroll.jumpTo(
      (bottom - lane.viewportDimension).clamp(0.0, lane.maxScrollExtent),
    );
    final width = _timeScroll.position.viewportDimension;
    final seconds = (focus.endMs - focus.startMs) / 1000;
    if (seconds <= 0) return;
    // Keep normal scale for short sections. Fit long ones before calculating
    // the horizontal offset, which depends on the new scroll extent.
    final fit =
        ((width - 32) / seconds / _basePxPerSecond).clamp(_minZoom, 1.0);
    if (fit < _zoom) {
      setState(() => _zoom = fit);
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _scrollToSection(focus));
    } else {
      _scrollToSection(focus);
    }
  }

  void _scrollToSection(DawSectionRange focus) {
    if (!mounted || !_timeScroll.hasClients) return;
    final left = focus.startMs / 1000 * _pxPerSecond - 16;
    _timeScroll.jumpTo(left.clamp(0.0, _timeScroll.position.maxScrollExtent));
  }

  @override
  void dispose() {
    if (_playing) _audio.stop();
    _binding.dispose();
    _ownTransport.dispose();
    _keyFocus.dispose();
    _ticker.dispose();
    _positionMs.dispose();
    _monitor.stop();
    _timeScroll.dispose();
    _laneScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final shared = Provider.of<TransportService>(context, listen: false);
      _sharedTransport = shared;
    } on ProviderNotFoundException {
      _sharedTransport = null; // keeps the private one — see [_transport]
    }
    _binding.bind(_transport);
    try {
      _sharedTray = Provider.of<TrayService>(context, listen: false);
    } on ProviderNotFoundException {
      _sharedTray = null;
    }
  }

  /// WS-W1c — the Audio Editor's timeline joins the project as an `audio`
  /// track.
  ///
  /// ⚠️ This used to say there could be no LIVE link here, because the screen
  /// "holds a timeline of clips rather than one document". That was true when it
  /// was written and stopped being true with `WS-W1c` itself: the codec it
  /// registered makes **the timeline the document** — a `.cbdaw` is exactly one
  /// — so a link has something to point at and a write-back has something to
  /// write. See [openProjectTrack].
  @override
  String? addToProject({String? name}) {
    final projects = _projects;
    if (projects == null) return null;
    return projects.addTrack(
      kind: AppMode.audio,
      document: _daw.timeline,
      name: name ?? 'Audio',
    );
  }

  /// The project track this screen is editing live, if any.
  ProjectLink? _projectLink;
  final _monitor = ProjectMonitor();

  ProjectService? get _projects {
    try {
      return Provider.of<ProjectService>(context, listen: false);
    } on ProviderNotFoundException {
      // Every existing test mounts this screen without a project tree.
      return null;
    }
  }

  ProjectLinker? get _linker {
    final projects = _projects;
    return projects == null ? null : ProjectLinker(projects);
  }

  /// WS-X1 — the FIFTH and last surface to hold a live link.
  ///
  /// Same shape as Tab and Score: a same-kind open needs no conversion, so the
  /// track's own document comes back and edits go home to it. A track of another
  /// kind is refused rather than converted — a conversion belongs behind the
  /// "Open in…" menu, where its cost is shown before the user commits.
  @override
  bool openProjectTrack(String trackId) {
    final linker = _linker;
    if (linker == null) return false;
    final link = linker.open(trackId, AppMode.audio);
    final document = link.document;
    if (document is! DawTimeline) return false;
    // Through the service's own loader rather than assigning the timeline: it
    // also resets the render cache and the undo history, which is what opening
    // a different arrangement has to mean. The round trip through json is the
    // same one `.cbdaw` takes — the timeline carries no baked PCM of its own, so
    // this is where the clips get their audio back.
    if (_playing) stop();
    _daw.loadProject(projectToJson(document));
    setState(() => _projectLink = link);
    return true;
  }

  @override
  bool get hasLiveProjectLink => _projectLink?.live ?? false;

  @override
  bool writeBackToProject() {
    final linker = _linker;
    final link = _projectLink;
    if (linker == null || link == null) return false;
    return linker.writeBack(link, _daw.timeline);
  }

  void _onTick(Duration elapsed) {
    final ms = _seekMs + elapsed.inMilliseconds.toDouble();
    if (_binding.wrap(ms)) return;
    // O9 — with a range marked, looping cycles THAT selection rather than the
    // whole arrangement, so you can work on one bar over and over.
    if (!_transport.hasUsableLoop && loopsMarkedRange && ms >= _rangeEndMs) {
      seekTo(
        _rangeStartMs + (ms - _rangeStartMs) % (_rangeEndMs - _rangeStartMs),
      );
      return;
    }
    if (_totalMs > 0 && ms >= _totalMs) {
      // Reached the end: loop restarts (from the seek point), else stop. The
      // re-bake in play() is cheap (every clip is served from the cache).
      if (_loop) {
        play();
      } else {
        stop();
      }
      return;
    }
    _positionMs.value = ms;
    // WS-W2 — publish into the SHARED transport so another surface can follow
    // this playhead. `syncTo`, because `ms` is an absolute read of the Ticker.
    _binding.publish(ms: ms);
  }

  late final _audio = context.read<AudioService>();
  DawService get _daw => context.read<DawService>();

  // --- DawTester -------------------------------------------------------------

  @override
  int get trackCount => _daw.timeline.tracks.length;

  @override
  int get clipCount => _daw.clipCount;

  @override
  bool get isPlaying => _playing;

  @override
  bool isTrackMuted(int track) => _daw.timeline.tracks[track].muted;

  @override
  void toggleTrackMute(int track) {
    _daw.toggleTrackMute(track);
    if (_playing) play(); // re-bake with the change
  }

  @override
  void setTrackGain(int track, double gain) {
    _daw.setTrackGain(track, gain);
    if (_playing) play(); // re-bake with the level change
  }

  @override
  double trackGain(int track) => _daw.trackGain(track);

  @override
  void toggleTrackSolo(int track) {
    _daw.toggleTrackSolo(track);
    if (_playing) play(); // re-bake — solo changes what's audible
  }

  @override
  bool isTrackSoloed(int track) => _daw.isTrackSoloed(track);

  @override
  void addTrack() => _daw.addTrack();

  @override
  void removeTrack(int track) {
    final shiftedSelection = <int>{
      for (final i in _selectedTracks)
        if (i < track) i else if (i > track) i - 1,
    };
    _daw.removeTrack(track);
    _selectedTracks
      ..clear()
      ..addAll(shiftedSelection)
      ..removeWhere((i) => i >= _daw.timeline.tracks.length);
    if (_playing) play();
  }

  @override
  void renameTrack(int track, String name) => _daw.renameTrack(track, name);

  @override
  String trackName(int track) => _daw.trackName(track);

  // The mixing surface — track/clip/master FX, buses, automation, takes, the
  // generator dialog — lives in daw_screen_mixing.dart, as an extension on
  // this class. Extensions cannot call the protected `setState`; they go
  // through this.
  void _rebuild(VoidCallback fn) => setState(fn);

  static bool _shapeIsPitched(GeneratorShape shape) => const {
        GeneratorShape.sine,
        GeneratorShape.square,
        GeneratorShape.saw,
        GeneratorShape.triangle,
        GeneratorShape.sweep,
        GeneratorShape.logSweep,
        GeneratorShape.pluck,
      }.contains(shape);

  @override
  void addDemoBeat() => _daw.addClip(
        DrumSource(_demoBeat(), const LoopTiming(tempoBpm: 100)),
      );

  @override
  void addDemoTune() => _daw.addClip(ScoreSource.single(_demoTune()), track: 1);

  @override
  void addSampleClip(SampleClip clip) {
    // Clips carry their own rate; the timeline renders at kDawSampleRate, so
    // resample first (SampleSource assumes it's already at the timeline rate).
    final pcm = clip.sampleRate == kDawSampleRate
        ? clip.pcm
        : resampleCubic(clip.pcm, clip.sampleRate / kDawSampleRate);
    final right = clip.right == null
        ? null
        : clip.sampleRate == kDawSampleRate
            ? clip.right
            : resampleCubic(clip.right!, clip.sampleRate / kDawSampleRate);
    // A fresh lane so a dropped-in sample never lands on top of another clip.
    _daw.addClip(
      right == null
          ? SampleSource(pcm, key: 'sample:${clip.name}')
          : StereoSampleSource(pcm, right, key: 'sample:${clip.name}'),
      track: _daw.timeline.tracks.length,
      // Carry the licence in with the audio. This is the point where an
      // imported work's obligation either attaches or is lost forever — the
      // export gate can only enforce what arrived here. A clip with no declared
      // licence (the user's own recording, or a file off their disk) carries
      // nothing, which is correct: it owes nothing.
      provenance: _provenanceOf(clip),
    );
  }

  /// A [SampleClip]'s licence, as a [LicensedWork] — or null when it doesn't
  /// declare one.
  LicensedWork? _provenanceOf(SampleClip clip) {
    final license = clip.license?.trim() ?? '';
    if (license.isEmpty) return null;
    return LicensedWork(
      title: clip.name,
      license: license,
      source: clip.source,
      url: clip.sourceUrl,
    );
  }

  /// Picks a sample from the shared "My Samples" library and arranges it.
  Future<void> addSample() async {
    final clip = await showMySamplesSheet(
      context,
      onCatalogSampleInsert: (clip) async => addSampleClip(clip),
      preferCatalogSampleInsert: true,
      onSampleInsert: (clip) async => addSampleClip(clip),
    );
    if (clip == null || clip.pcm.isEmpty || !mounted) return;
    addSampleClip(clip);
  }

  Future<void> _importAudioFile() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: l10n.dawImportAudioFile,
            extensions: kAudioImportExtensions,
          ),
        ],
      );
      if (file == null || !mounted) return;
      final imported = await importAudioAsync(await file.readAsBytes());
      if (imported == null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.mySamplesImportFailed)),
        );
        return;
      }
      addSampleClip(
        SampleClip(
          name: _clipNameFromFile(file),
          sampleRate: imported.sampleRate,
          pcm: imported.pcm,
          right: imported.right,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.mySamplesImportFailed)),
      );
    }
  }

  String _clipNameFromFile(XFile file) {
    final raw = file.name.isNotEmpty
        ? file.name
        : file.path.split(RegExp(r'[/\\]')).last;
    final dot = raw.lastIndexOf('.');
    return dot > 0 ? raw.substring(0, dot) : raw;
  }

  /// The Sample Extractor lifts many samples into the shared library at once, so
  /// it stays a library flow: extract, then pick which one to arrange.
  Future<void> _addFromExtractor() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SampleExtractorScreen()),
    );
    if (!mounted) return;
    await addSample();
  }

  /// Pick actual MUSIC from the library (Song Book or a file import) and drop it
  /// onto a fresh lane as a re-voiceable ScoreSource clip.
  ///
  /// The insert is not unconditional any more: bringing a score in raises a
  /// real question — do you want the NOTES (editable, re-voiceable, engraved)
  /// or a fixed RENDER of them? Both were reachable before, but only by
  /// inserting first and then hunting through the clip menu for "Instrument"
  /// and "Freeze". Asking once, at the moment the music arrives, is where the
  /// question actually belongs.
  Future<void> _addMusic() async {
    final picked = await showMusicPickerWithLicense(context);
    if (picked == null || !mounted) return;
    final options = await _askMusicInsertOptions();
    if (options == null || !mounted) return;

    final track = _daw.timeline.tracks.length;
    _daw.addClip(
      ScoreSource(
        picked.score,
        quarterMs: options.quarterMs,
        instrument: options.instrument,
      ),
      track: track,
      // Music from the library carries its licence in with the notes, the same
      // way an imported sample does.
      credits: picked.scoreCredits,
    );
    // "Rendered" is a FROZEN score clip rather than a different source type:
    // the render already goes through the same voice, and freezing is what
    // makes it fixed audio. That keeps one code path and lets the user thaw it.
    if (options.freeze && track < _daw.timeline.tracks.length) {
      final index = _daw.timeline.tracks[track].clips.length - 1;
      if (index >= 0) _daw.freezeClip(track, index);
    }
  }

  /// Asks how the picked music should arrive. Null = cancelled.
  Future<_MusicInsertOptions?> _askMusicInsertOptions() {
    return showModalBottomSheet<_MusicInsertOptions>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _MusicInsertSheet(pickInstrument: _pickInstrument),
    );
  }

  @override
  void clear() {
    _selectedTracks.clear();
    _selectedClips.clear();
    _clipClipboard.clear();
    _daw.clear();
  }

  @override
  void mergeAll() {
    _daw.mergeAll();
    if (_playing) play(); // the merged take is bit-identical, but re-sync state
  }

  @override
  void freezeClip(int track, int index) => _daw.freezeClip(track, index);

  @override
  bool isClipFrozen(int track, int index) => _daw.isClipFrozen(track, index);

  @override
  void removeClip(int track, int index) {
    final shiftedSelection = <DawClipTarget>{
      for (final target in _selectedClips)
        if (target.track != track)
          target
        else if (target.index < index)
          target
        else if (target.index > index)
          (track: target.track, index: target.index - 1),
    };
    _daw.removeClip(track, index);
    _selectedClips
      ..clear()
      ..addAll(shiftedSelection)
      ..removeWhere((target) => !_validClipSelection(target));
  }

  @override
  void duplicateClip(int track, int index) => _daw.duplicateClip(track, index);

  @override
  void splitClip(int track, int index, double atMs) =>
      _daw.splitClip(track, index, atMs);

  @override
  bool canSplitClip(int track, int index, double atMs) =>
      _daw.canSplitClip(track, index, atMs);

  @override
  void crossfadeWithNext(int track, int index) =>
      _daw.crossfadeWithNext(track, index);

  @override
  bool canCrossfadeWithNext(int track, int index) =>
      _daw.canCrossfadeWithNext(track, index);

  @override
  void reverseClip(int track, int index) => _daw.reverseClip(track, index);

  @override
  void normalizeClip(int track, int index) => _daw.normalizeClip(track, index);

  @override
  void invertClip(int track, int index) => _daw.invertClip(track, index);

  @override
  void removeClipDcOffset(int track, int index) =>
      _daw.removeClipDcOffset(track, index);

  @override
  void trimSilenceFromClip(int track, int index) =>
      _daw.trimSilenceFromClip(track, index);

  @override
  void amplifyClip(int track, int index, double db) =>
      _daw.amplifyClip(track, index, db);

  @override
  int silenceRange(Iterable<int> tracks, double startMs, double endMs) =>
      _daw.silenceRange(tracks, startMs, endMs);

  @override
  int cropToRange(Iterable<int> tracks, double startMs, double endMs) =>
      _daw.cropToRange(tracks, startMs, endMs);

  @override
  ClipStats clipStats(int track, int index) => _daw.clipStats(track, index);

  @override
  int moveClipToTrack(
    int fromTrack,
    int index,
    int toTrack, {
    double? startMs,
  }) {
    final at = _daw.moveClipToTrack(
      fromTrack,
      index,
      toTrack,
      startMs: startMs,
    );
    if (at >= 0) {
      // The selection points at (track, index) pairs that just moved.
      setState(_selectedClips.clear);
      if (_playing) play();
    }
    return at;
  }

  @override
  Float64List bakeTrack(int track) => _daw.bakeTrack(track);

  @override
  void generateClip({
    required GeneratorShape shape,
    double freq = 440,
    double endFreq = 20000,
    double seconds = 2,
    double amp = 0.5,
  }) {
    _daw.addGeneratedClip(
      shape: shape,
      freq: freq,
      endFreq: endFreq,
      seconds: seconds,
      amp: amp,
    );
    if (_playing) play();
  }

  @override
  double get pxPerSecond => _pxPerSecond;

  @override
  void zoomIn() => setState(
        () => _zoom = math.min(_maxZoom, _zoom * _zoomStep),
      );

  @override
  void zoomOut() => setState(
        () => _zoom = math.max(_minZoom, _zoom / _zoomStep),
      );

  @override
  void zoomToFit() {
    final seconds = _arrangementMs / 1000;
    if (seconds <= 0) {
      setState(() => _zoom = 1);
      return;
    }
    // Fit the arrangement into the lane viewport: the screen minus the track
    // gutter and the timeline's own padding.
    final available = MediaQuery.of(context).size.width - _gutterWidth - 48;
    if (available <= 0) return;
    setState(
      () => _zoom = (available / seconds / _basePxPerSecond)
          .clamp(_minZoom, _maxZoom)
          .toDouble(),
    );
  }

  @override
  bool get loopsMarkedRange => _loop && _hasFxRange;

  @override
  bool get isRecording => _recording;

  /// O14 — capture a mic take straight onto its own lane. The recorder is the
  /// Tracker's `VoiceClipRecorder` (the app's single mic-facing capture path);
  /// it can't run under the headless test binding, so this is guarded and
  /// tests go through [debugAddRecordedClip] instead.
  @override
  Future<void> recordClip() async {
    if (_recording) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _recording = true);
    try {
      final pcm = await _recorder.record(
        maxDuration: const Duration(seconds: 10),
      );
      if (!mounted) return;
      if (pcm.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.dawRecordFailed)),
        );
        return;
      }
      debugAddRecordedClip(pcm);
    } catch (_) {
      // No mic, denied permission, unsupported encoder — all one message.
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.dawRecordFailed)));
    } finally {
      if (mounted) setState(() => _recording = false);
    }
  }

  @override
  void debugAddRecordedClip(Float64List pcm) {
    if (pcm.isEmpty) return;
    // The recorder captures at the synth rate and the timeline runs at its own.
    // They're the same today, but converting explicitly means a future change
    // to either constant can't silently detune every recorded take.
    // (resampleLinear's ratio is a playback-SPEED multiplier: capture/playback.)
    const ratio = kSampleRate / kDawSampleRate;
    _daw.addRecordedClip(ratio == 1.0 ? pcm : resampleLinear(pcm, ratio));
    if (_playing) play();
  }

  @override
  ({double peak, double rms}) get playbackLevel {
    final pcm = _bakedPcm;
    if (!_playing || pcm == null || pcm.isEmpty) return (peak: 0, rms: 0);
    // Measure the ~23 ms just played: short enough to track a transient, long
    // enough that the RMS number doesn't flicker.
    const window = 1024;
    final at = (_positionMs.value * kDawSampleRate / 1000).round();
    final to = at.clamp(1, pcm.length);
    final from = math.max(0, to - window);
    if (to <= from) return (peak: 0, rms: 0);
    final s = clipStatsOf(
      Float64List.sublistView(pcm, from, to),
      null,
      sampleRate: kDawSampleRate,
    );
    return (peak: s.peak, rms: s.rms);
  }

  @override
  bool isScoreClip(int track, int index) => _daw.isScoreClip(track, index);

  @override
  TrackerInstrument? clipInstrument(int track, int index) =>
      _daw.clipInstrument(track, index);

  @override
  void setClipInstrument(int track, int index, TrackerInstrument? inst) {
    _daw.setClipInstrument(track, index, inst);
    if (_playing) play(); // re-bake — the voice changed
  }

  @override
  void setTrackInstrument(int track, TrackerInstrument? inst) {
    _daw.setTrackInstrument(track, inst);
    if (_playing) play();
  }

  static const _clipEffectTypes = kDawClipEffectTypes;

  /// The effect's name, from the shared FX registry.
  ///
  /// This used to be a hand-written switch over every [FxType], duplicating
  /// `fxTypeLabel`. Two tables of the same facts means a new effect compiles
  /// everywhere except here — which is exactly how it went: each effect added to
  /// the rack turned CI red on this file until someone remembered. The registry
  /// is the single source, so a new effect now appears in the panel by itself.
  String _clipEffectLabel(DawClipEffectType type) => fxTypeLabel(type);

  String _clipEffectPresetLabel(DawClipEffectPreset preset) => switch (preset) {
        DawClipEffectPreset.vocalPolish => 'Vocal Polish',
        DawClipEffectPreset.lofiCrunch => 'Lo-fi Crunch',
        DawClipEffectPreset.wideSpace => 'Wide Space',
        DawClipEffectPreset.robotVoice => 'Robot Voice',
      };

  /// The editable params of [type], as the panel's sliders want them — derived
  /// from the shared registry (range, unit, integer-ness) rather than tabulated
  /// here, for the same reason as [_clipEffectLabel].
  ///
  /// Where the two tables disagreed, the wider range won and was merged BACK
  /// into the registry (a level fader reaching -60 dB, a notch's Q reaching 20),
  /// so this is not a narrowing — and the CLI now offers exactly what the
  /// sliders do.
  List<({String key, String label, double min, double max, double step})>
      _clipEffectParams(DawClipEffectType type) => [
            for (final spec in fxParamSpecs(type))
              (
                key: spec.key,
                label: fxParamCaption(spec),
                min: spec.min,
                max: spec.max,
                step: fxSliderStep(spec),
              ),
          ];

  /// Opens the assets Instruments/Samples library and returns the picked
  /// instrument SOUND (a `TrackerInstrument`), or null if cancelled / the pick
  /// still needs its SoundFont resolved (a bare reference has no playable voice).
  Future<TrackerInstrument?> _pickInstrument() async {
    final picked = await showMyInstrumentsSheet(context, includeBuiltIns: true);
    if (picked == null || !mounted) return null;
    final inst = picked.instrument;
    if (inst == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.drumkitSoundUnavailable),
        ),
      );
    }
    return inst;
  }

  Future<void> _assignClipInstrument(int track, int index) async {
    final inst = await _pickInstrument();
    if (inst == null || !mounted) return;
    setClipInstrument(track, index, inst);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.dawInstrumentSet(inst.id)),
      ),
    );
  }

  Future<void> _assignTrackInstrument(int track) async {
    final inst = await _pickInstrument();
    if (inst == null || !mounted) return;
    setTrackInstrument(track, inst);
  }

  @override
  void resampleClip(int track, int index, double factor) =>
      _daw.resampleClip(track, index, factor);

  @override
  void moveClip(int track, int index, double startMs) =>
      _daw.moveClip(track, index, startMs);

  @override
  double clipStartMs(int track, int index) => _daw.clipStartMs(track, index);

  @override
  double clipDurationMs(int track, int index) =>
      _daw.clipDurationMs(track, index);

  @override
  bool get canExport => _daw.clipCount > 0;

  @override
  void undo() => _daw.undo();

  @override
  void redo() => _daw.redo();

  @override
  bool get canUndo => _daw.canUndo;

  @override
  bool get canRedo => _daw.canRedo;

  @override
  void setClipGain(int track, int index, double gain) =>
      _daw.setClipGain(track, index, gain);

  @override
  double clipGain(int track, int index) => _daw.clipGain(track, index);

  @override
  void setClipPan(int track, int index, double pan) =>
      _daw.setClipPan(track, index, pan);

  @override
  double clipPan(int track, int index) => _daw.clipPan(track, index);

  @override
  void setClipWidth(int track, int index, double width) =>
      _daw.setClipWidth(track, index, width);

  @override
  double clipWidth(int track, int index) => _daw.clipWidth(track, index);

  @override
  void setClipFades(
    int track,
    int index, {
    double? fadeInMs,
    double? fadeOutMs,
    DawFadeCurve? fadeInCurve,
    DawFadeCurve? fadeOutCurve,
  }) =>
      _daw.setClipFades(
        track,
        index,
        fadeInMs: fadeInMs,
        fadeOutMs: fadeOutMs,
        fadeInCurve: fadeInCurve,
        fadeOutCurve: fadeOutCurve,
      );

  @override
  double clipFadeInMs(int track, int index) => _daw.clipFadeInMs(track, index);

  @override
  double clipFadeOutMs(int track, int index) =>
      _daw.clipFadeOutMs(track, index);

  @override
  DawFadeCurve clipFadeInCurve(int track, int index) =>
      _daw.clipFadeInCurve(track, index);

  @override
  DawFadeCurve clipFadeOutCurve(int track, int index) =>
      _daw.clipFadeOutCurve(track, index);

  @override
  void setClipTrim(
    int track,
    int index, {
    double? trimStartMs,
    double? trimEndMs,
  }) =>
      _daw.setClipTrim(
        track,
        index,
        trimStartMs: trimStartMs,
        trimEndMs: trimEndMs,
      );

  @override
  double clipTrimStartMs(int track, int index) =>
      _daw.clipTrimStartMs(track, index);

  @override
  double clipTrimEndMs(int track, int index) =>
      _daw.clipTrimEndMs(track, index);

  @override
  double clipSourceMs(int track, int index) => _daw.clipSourceMs(track, index);

  @override
  void toggleSnap() => _daw.toggleSnap();

  @override
  bool get snapOn => _daw.snapOn;

  @override
  double get bpm => _daw.bpm;

  @override
  void setBpm(double value) {
    _daw.setBpm(value);
    _binding.grid(_daw.tempoMap);
    if (_playing) seekTo(playheadMs);
  }

  Float64List _bake() => _daw.bake();

  Int16List _toPcm16(Float64List pcm) {
    final out = Int16List(pcm.length);
    for (var i = 0; i < pcm.length; i++) {
      out[i] = (pcm[i].clamp(-1.0, 1.0) * 32767).round();
    }
    return out;
  }

  @override
  int debugBakeLength() => _bake().length;

  // Where playback starts (set by clicking the ruler); the playhead rests here
  // when stopped and playback resumes from it.
  double _seekMs = 0;

  @override
  void play() {
    final pcm = _bake();
    if (pcm.isEmpty) {
      if (_playing) stop();
      return;
    }
    _bakedPcm = pcm; // Local meters show the timeline before the project strip.
    _totalMs = pcm.length / kDawSampleRate * 1000;
    final from = (_seekMs.clamp(0, _totalMs) * kDawSampleRate / 1000).round();
    // Play from the seek point onward. The transport (playhead) runs whenever
    // Play is engaged; only the audible output is gated on the sound toggle.
    _monitor.stop();
    if (_audio.soundOn && from < pcm.length) {
      final id = _projectLink?.trackId;
      final projects = _projects;
      if (hasLiveProjectLink && id != null && projects != null) {
        _monitor.playPcm(
          pcm,
          projects: projects,
          trackId: id,
          emit: _audio.playWavBytes,
          startMs: _seekMs,
          positionMs: () => playheadMs,
        );
      } else {
        _audio.playWavBytes(
          wavBytes(_toPcm16(Float64List.sublistView(pcm, from))),
        );
      }
    }
    _positionMs.value = _seekMs;
    _ticker
      ..stop()
      ..start(); // elapsed restarts at 0; _onTick adds _seekMs
    setState(() => _playing = true);
    _binding.publish(playing: true, ms: _seekMs);
  }

  late final EditorTransport _binding = EditorTransport(
    running: () => _playing,
    position: () => playheadMs,
    setRunning: (value) {
      if (value) {
        play();
      } else {
        _seekMs = playheadMs;
        stop();
      }
    },
    seek: seekTo,
    setTempo: (map) {
      _daw.setTempoMap(map);
      if (_playing) seekTo(playheadMs);
    },
    publishGrid: () => _binding.grid(_daw.tempoMap),
    click: (accent) => _audio.playTick(accent: accent),
  );

  @override
  void stop() {
    _monitor.stop();
    _ticker.stop();
    _positionMs.value = _seekMs; // rest at the seek marker
    _audio.stop();
    // pause, not stop: the shared transport's stop() would rewind to 0 or the
    // loop start, and this transport rests at the seek marker by design.
    setState(() => _playing = false);
    _binding.publish(playing: false, ms: _seekMs);
  }

  /// Move the play start (and the resting playhead) to [ms] on the timeline.
  @override
  void seekTo(double ms) {
    _seekMs = ms < 0 ? 0 : ms;
    _positionMs.value = _seekMs;
    _binding.publish(ms: _seekMs);
    if (_playing) play(); // restart from the new point
  }

  @override
  double get playheadMs => _positionMs.value;

  @override
  void selectClip(int track, int index) =>
      setState(() => _selectedClips.add((track: track, index: index)));

  @override
  bool get loopOn => _loop;

  @override
  void toggleLoop() => setState(() => _loop = !_loop);

  // --- UI --------------------------------------------------------------------

  // Bake the arrangement, choose the export window, then hand off to the shared
  // WAV/MP3 sheet.
  /// Batch stems: one file per lane, into a folder. Which lanes depends on
  /// [onlySelected] — the gutter selection, or everything with audio on it.
  /// WS-X6 — the one export door.
  ///
  /// The Audio Editor could already produce four different things and offered
  /// exactly one of them from this button. Notation in particular was reachable
  /// only by converting a clip and leaving for another editor, which is not
  /// something anyone would guess.
  Future<void> _exportDoor() async {
    final score = _timelineAsScore();
    await showExportSheet(
      context,
      options: [
        ExportOption(
          kind: ExportKind.audio,
          label: AppLocalizations.of(context)!.dawExportMix,
          detail: AppLocalizations.of(context)!.dawExportMixDetail,
          run: _export,
        ),
        ExportOption(
          kind: ExportKind.audio,
          label: AppLocalizations.of(context)!.dawExportStems,
          detail: AppLocalizations.of(context)!.dawExportStemsDetail,
          run: () => _exportStems(onlySelected: false),
          enabled: _daw.timeline.tracks.any((t) => t.clips.isNotEmpty),
          disabledReason: 'No lanes with anything on them',
        ),
        ExportOption(
          kind: ExportKind.symbolic,
          label: AppLocalizations.of(context)!.dawExportNotes,
          detail: score == null
              ? null
              : 'From the clips that carry notes, not the audio',
          run: () async {
            if (score == null) return;
            await showMusicExportSheet(
              context,
              multiPart: score,
              partNames: [
                for (var i = 0; i < score.parts.length; i++)
                  AppLocalizations.of(context)!.dawPartN(i + 1),
              ],
              baseName: _exportBaseName(),
            );
          },
          enabled: score != null,
          // ⚠️ Worded carefully, because the first cut said "these clips are
          // audio" and that is NOT always why: a DRUM clip is symbolic and
          // still yields nothing, since the tracker→score bridge returns null
          // for a percussion-only song. Asserting the clips are recordings
          // would be a plain falsehood in that case. So the reason states the
          // outcome, which is true either way.
          disabledReason: 'Nothing here can be written as notes yet',
        ),
        ExportOption(
          kind: ExportKind.project,
          label: AppLocalizations.of(context)!.dawExportProjectFile,
          detail: AppLocalizations.of(context)!.dawExportProjectDetail,
          run: _saveProject,
          enabled: _daw.clipCount > 0,
          disabledReason: 'Nothing to save yet',
        ),
      ],
    );
  }

  /// Every clip that carries notes, as one score — null when the project is
  /// all recordings, which is the honest answer rather than an empty file.
  MultiPartScore? _timelineAsScore() {
    final parts = <Score>[];
    for (final track in _daw.timeline.tracks) {
      for (final clip in track.clips) {
        // Reuse the interop path the "Open a copy in…" door already uses:
        // a clip's symbolic document, converted to notation. A recording has
        // none, and is skipped rather than transcribed — transcription is a
        // separate, explicit door.
        if (_clipSymbolicDoc(clip.source) case (final mode, final document)) {
          if (_clipAsScore(mode, document) case final score?) {
            parts.addAll(score.parts);
          }
        }
      }
    }
    return parts.isEmpty ? null : MultiPartScore(parts);
  }

  Future<void> _exportStems({required bool onlySelected}) async {
    final lanes = [
      for (var t = 0; t < _daw.timeline.tracks.length; t++)
        if (!onlySelected || _selectedTracks.contains(t)) t,
    ];
    final stems = <AudioStem>[];
    for (final t in lanes) {
      final stereo = _daw.bakeTrackStereo(t);
      if (stereo.left.isEmpty) continue; // silent/empty lane — nothing to write
      stems.add(
        AudioStem(
          name: _daw.timeline.tracks[t].name.isEmpty
              ? '${t + 1}'
              : _daw.timeline.tracks[t].name,
          pcm: stereo.left,
          right: stereo.right,
        ),
      );
    }
    await showAudioStemsExportSheet(
      context,
      stems: stems,
      baseName: _exportBaseName(),
    );
  }

  Future<void> _export() async {
    final fullMix = _daw.bakeStereo();
    if (fullMix.left.isEmpty) {
      await showAudioExportSheet(
        context,
        pcm: fullMix.left,
        baseName: _exportBaseName(),
      );
      return;
    }
    var useRange = false;
    var normalize = false;
    // null = the full mix; otherwise the lane to export on its own (a stem).
    int? stemTrack;
    final rangeAvailable = _hasFxRange;

    // A stem skips the master limiter, so stems sum back to the mix instead of
    // each arriving separately mastered.
    DawStereoMix source() =>
        stemTrack == null ? fullMix : _daw.bakeTrackStereo(stemTrack!);

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final pcm = source().left;
          final selected = useRange ? _exportRangePcm(pcm) : pcm;
          final exportPcm =
              normalize ? _normalizeExportPcm(selected) : selected;
          return AlertDialog(
            title: Text(AppLocalizations.of(context)!.dawExportMixTitle),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // What to export: everything, or one lane on its own.
                  DropdownButton<int?>(
                    value: stemTrack,
                    isExpanded: true,
                    onChanged: (v) => setDialog(() => stemTrack = v),
                    items: [
                      DropdownMenuItem(
                        child: Text(AppLocalizations.of(ctx)!.dawExportFullMix),
                      ),
                      for (var t = 0; t < _daw.timeline.tracks.length; t++)
                        DropdownMenuItem(
                          value: t,
                          child: Text(
                            AppLocalizations.of(ctx)!.dawExportTrackOnly(
                              _daw.timeline.tracks[t].name.isEmpty
                                  ? '${t + 1}'
                                  : _daw.timeline.tracks[t].name,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: [
                      // This picks the time WINDOW; the dropdown above picks
                      // the SOURCE. Calling both "Full mix" was ambiguous.
                      ButtonSegment(
                        value: false,
                        label:
                            Text(AppLocalizations.of(context)!.dawWholeLength),
                        icon: const Icon(Icons.multitrack_audio),
                      ),
                      ButtonSegment(
                        value: true,
                        enabled: rangeAvailable,
                        label:
                            Text(AppLocalizations.of(context)!.dawMarkedRange),
                        icon: const Icon(Icons.segment),
                      ),
                    ],
                    selected: {useRange},
                    onSelectionChanged: (values) =>
                        setDialog(() => useRange = values.single),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    stemTrack == null
                        ? AppLocalizations.of(context)!
                            .dawSummaryWhole(_exportSummary(pcm))
                        : AppLocalizations.of(context)!
                            .dawSummaryTrack(_exportSummary(pcm)),
                  ),
                  Text(
                    rangeAvailable
                        ? AppLocalizations.of(context)!.dawSummaryRange(
                            _exportSummary(_exportRangePcm(pcm)),
                          )
                        : 'Marked range: Set Mark In and Mark Out first',
                  ),
                  const SizedBox(height: 8),
                  // Licence obligations from the clips actually in the mix.
                  // Shown BEFORE the format chooser: a share-alike notice that
                  // only appears after the file is written is too late.
                  Builder(
                    builder: (licCtx) {
                      final ob = _daw.licenseObligations();
                      if (ob.isClear) return const SizedBox.shrink();
                      final scheme = Theme.of(licCtx).colorScheme;
                      final small = Theme.of(licCtx).textTheme.bodySmall;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ob.hasProblem
                                ? scheme.errorContainer
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final c in ob.conflicts)
                                Text(
                                  c,
                                  style: small?.copyWith(
                                    color: scheme.onErrorContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              for (final b in ob.blocking)
                                Text(
                                  '${AppLocalizations.of(licCtx)!.dawExportBlocked}'
                                  ': ${b.creditLine}',
                                  style: small?.copyWith(
                                    color: scheme.onErrorContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              if (ob.noticeText().isNotEmpty)
                                Text(ob.noticeText(), style: small),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Text(
                    AppLocalizations.of(context)!.dawDurationValue(
                      _secondsLabel(selected.length / kDawSampleRate),
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context)!
                        .dawPeakValue(_peakLabel(selected)),
                  ),
                  CheckboxListTile(
                    value: normalize,
                    onChanged: (value) =>
                        setDialog(() => normalize = value ?? false),
                    title: Text(AppLocalizations.of(context)!.dawNormalizePeak),
                    subtitle: Text(
                      AppLocalizations.of(context)!
                          .dawExportPeakValue(_peakLabel(exportPcm)),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(AppLocalizations.of(ctx)!.dawCancel),
              ),
              // Batch stems: one file per lane, in one go.
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(
                  _selectedTracks.isEmpty ? 'stemsAll' : 'stemsSelected',
                ),
                child: Text(
                  _selectedTracks.isEmpty
                      ? AppLocalizations.of(ctx)!.dawExportStemsAll
                      : AppLocalizations.of(ctx)!.dawExportStemsSelected,
                ),
              ),
              FilledButton(
                // Refuse when the mix can't lawfully be exported (incompatible
                // copyleft, or NC/unstated material in it) — the point of
                // computing obligations is that they can say no.
                onPressed:
                    selected.isEmpty || _daw.licenseObligations().hasProblem
                        ? null
                        : () => Navigator.of(ctx).pop('export'),
                child: Text(AppLocalizations.of(context)!.dawChooseFormat),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'stemsAll' || action == 'stemsSelected') {
      await _exportStems(onlySelected: action == 'stemsSelected');
      return;
    }
    if (action != 'export') return;
    final chosen = source();
    final selected = useRange ? _exportRangePcm(chosen.left) : chosen.left;
    final selectedRight =
        useRange ? _exportRangePcm(chosen.right) : chosen.right;
    final exportPcm = normalize ? _normalizeExportPcm(selected) : selected;
    final exportRight =
        normalize ? _normalizeExportPcm(selectedRight) : selectedRight;
    await showAudioExportSheet(
      context,
      pcm: exportPcm,
      rightPcm: exportRight,
      baseName: _exportBaseName(
        range: useRange,
        stem: stemTrack == null ? null : _daw.timeline.tracks[stemTrack!].name,
      ),
      // Bounded-memory save for the plain full mix (no stem/range/normalize):
      // the sheet streams the WAV straight to disk for the native-rate/16-bit
      // case instead of holding the whole file in RAM. Falls back to the baked
      // [exportPcm] above for every other choice (and on web).
      wavStreamProducer: (stemTrack == null && !useRange && !normalize)
          ? (sink) => streamTimelineWav(_daw.timeline, onBytes: sink)
          : null,
    );
  }

  Float64List _exportRangePcm(Float64List pcm) {
    if (!_hasFxRange) return pcm;
    final start =
        (_rangeStartMs * kDawSampleRate / 1000).round().clamp(0, pcm.length);
    final end =
        (_rangeEndMs * kDawSampleRate / 1000).round().clamp(start, pcm.length);
    return Float64List.sublistView(pcm, start, end);
  }

  String _exportSummary(Float64List pcm) =>
      '${_secondsLabel(pcm.length / kDawSampleRate)} · peak ${_peakLabel(pcm)}';

  String _secondsLabel(double seconds) => '${seconds.toStringAsFixed(2)} s';

  Float64List _normalizeExportPcm(Float64List pcm, {double target = 0.98}) {
    final peak = _peak(pcm);
    if (peak <= 0 || peak >= target) return pcm;
    final out = Float64List(pcm.length);
    final gain = target / peak;
    for (var i = 0; i < pcm.length; i++) {
      out[i] = (pcm[i] * gain).clamp(-1.0, 1.0);
    }
    return out;
  }

  double _peak(Float64List pcm) {
    var peak = 0.0;
    for (final sample in pcm) {
      final abs = sample.abs();
      if (abs > peak) peak = abs;
    }
    return peak;
  }

  String _peakLabel(Float64List pcm) {
    return _peak(pcm).toStringAsFixed(2);
  }

  String _exportBaseName({bool range = false, String? stem}) {
    final active = [
      for (final track in _daw.timeline.tracks)
        if (track.clips.isNotEmpty) track.name,
    ];
    final title = active.isEmpty ? 'audio-editor' : active.take(3).join('-');
    String slugify(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final slug = slugify(title);
    final stemSlug = stem == null ? '' : slugify(stem);
    return [
      if (slug.isEmpty) 'audio-editor' else slug,
      // A stem's filename has to say which lane it is, or four exports land in
      // the folder as indistinguishable siblings.
      if (stem != null) 'stem',
      if (stem != null) (stemSlug.isEmpty ? 'track' : stemSlug),
      if (range) 'range',
    ].join('-');
  }

  static const _kProjectGroup = XTypeGroup(
    label: 'Multitrack project',
    extensions: ['cbdaw', 'json'],
  );

  Future<void> _saveProject() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final String json;
    try {
      json = _daw.saveProject();
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.dawProjectSaveFailed)),
      );
      return;
    }
    // A Save dialog on desktop, the share sheet on mobile, a download on the
    // web — getSaveLocation alone exists only on desktop.
    await deliverExport(
      messenger,
      bytes: Uint8List.fromList(utf8.encode(json)),
      suggestedName: 'project.cbdaw',
      label: _kProjectGroup.label!,
      extension: 'cbdaw',
      savedMessage: (_) => l10n.dawProjectSaved,
      sharedMessage: l10n.dawProjectSaved,
      failedMessage: l10n.dawProjectSaveFailed,
    );
  }

  Future<void> _openProject() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await openFile(acceptedTypeGroups: const [_kProjectGroup]);
      if (file == null) return;
      _daw.loadProject(utf8.decode(await file.readAsBytes()));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.dawProjectOpenFailed)),
      );
    }
  }

  void _mergeAllWithToast() {
    final l10n = AppLocalizations.of(context)!;
    mergeAll();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.dawMerged)),
    );
  }

  void _freezeWithToast(int track, int index) {
    if (isClipFrozen(track, index)) return;
    final l10n = AppLocalizations.of(context)!;
    freezeClip(track, index);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.dawFrozen)),
    );
  }

  // Tap a clip → gain + fade sliders, freeze, remove.
  void _openClipInspector(int track, int index) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          // The clip may have been removed while the sheet is open.
          if (index >= _daw.timeline.tracks[track].clips.length) {
            return const SizedBox.shrink();
          }
          final frozen = _daw.isClipFrozen(track, index);
          final selectedTargets = _selectedClipTargets(track, index);
          final hasSelectedTargets = _selectedClips.any(_validClipSelection);
          final effects = _daw.clipEffects(track, index);
          Widget slider(
            String label,
            double value,
            double max,
            String Function(double) fmt,
            void Function(double) onChanged,
          ) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$label — ${fmt(value)}'),
                  Slider(
                    value: value.clamp(0, max),
                    max: max,
                    onChanged: (v) => setSheet(() => onChanged(v)),
                  ),
                ],
              );
          Widget fadeCurvePicker(
            String label,
            DawFadeCurve value,
            void Function(DawFadeCurve) onChanged,
          ) =>
              Row(
                children: [
                  Text(label),
                  const Spacer(),
                  DropdownButton<DawFadeCurve>(
                    value: value,
                    onChanged: (curve) {
                      if (curve == null) return;
                      setSheet(() => onChanged(curve));
                    },
                    items: [
                      for (final curve in DawFadeCurve.values)
                        DropdownMenuItem(
                          value: curve,
                          child: Text(_fadeCurveLabel(curve)),
                        ),
                    ],
                  ),
                ],
              );

          return SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The clip's current voice, for engraved clips.
                    if (_daw.isScoreClip(track, index))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.music_note, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              _daw.clipInstrument(track, index)?.id ??
                                  l10n.dawInstrumentDefault,
                              style: Theme.of(sheetCtx).textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                    // Make the editor round-trip explicit: this clip is linked to
                    // the notation editors, so edits sent back update it in place.
                    if (_daw.isScoreClip(track, index))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.link,
                              size: 15,
                              color: Theme.of(sheetCtx).colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.dawClipLinked,
                                    style: Theme.of(sheetCtx)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: Theme.of(sheetCtx)
                                              .colorScheme
                                              .primary,
                                        ),
                                  ),
                                  Text(
                                    l10n.dawClipLinkedHint,
                                    style: Theme.of(sheetCtx)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(sheetCtx)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    slider(
                      l10n.dawGain,
                      _daw.clipGain(track, index),
                      1.5,
                      (v) => '${(v * 100).round()}%',
                      (v) => setClipGain(track, index, v),
                    ),
                    slider(
                      'Clip Pan',
                      (_daw.clipPan(track, index) + 1) / 2,
                      1,
                      (v) => (v * 2 - 1).abs() < 0.01
                          ? 'Centre'
                          : v < 0.5
                              ? 'L ${((0.5 - v) * 200).round()}%'
                              : 'R ${((v - 0.5) * 200).round()}%',
                      (v) => _daw.setClipPan(track, index, v * 2 - 1),
                    ),
                    slider(
                      'Stereo Width',
                      _daw.clipWidth(track, index),
                      2,
                      (v) => v < 0.01
                          ? 'Mono'
                          : v < 0.01 + 0.99
                              ? '${(v * 100).round()}%'
                              : AppLocalizations.of(context)!
                                  .dawWidthPercent((v * 100).round()),
                      (v) => _daw.setClipWidth(track, index, v),
                    ),
                    slider(
                      l10n.dawFadeIn,
                      _daw.clipFadeInMs(track, index),
                      2000,
                      (v) => '${v.round()} ms',
                      (v) => setClipFades(track, index, fadeInMs: v),
                    ),
                    fadeCurvePicker(
                      'Fade In Curve',
                      _daw.clipFadeInCurve(track, index),
                      (curve) => setClipFades(track, index, fadeInCurve: curve),
                    ),
                    slider(
                      l10n.dawFadeOut,
                      _daw.clipFadeOutMs(track, index),
                      2000,
                      (v) => '${v.round()} ms',
                      (v) => setClipFades(track, index, fadeOutMs: v),
                    ),
                    fadeCurvePicker(
                      'Fade Out Curve',
                      _daw.clipFadeOutCurve(track, index),
                      (curve) =>
                          setClipFades(track, index, fadeOutCurve: curve),
                    ),
                    // Trim: bound both edges to the untrimmed source length. The
                    // end slider shows the full length when unset (0 = to end).
                    ...() {
                      final srcMs = _daw.clipSourceMs(track, index);
                      final endMs = _daw.clipTrimEndMs(track, index);
                      return [
                        slider(
                          l10n.dawTrimStart,
                          _daw.clipTrimStartMs(track, index),
                          srcMs,
                          (v) => '${v.round()} ms',
                          (v) => setClipTrim(track, index, trimStartMs: v),
                        ),
                        slider(
                          l10n.dawTrimEnd,
                          endMs <= 0 ? srcMs : endMs,
                          srcMs,
                          (v) => '${v.round()} ms',
                          // At or past the full length ⇒ clear the trim (0 = to end).
                          (v) => setClipTrim(
                            track,
                            index,
                            trimEndMs: v >= srcMs ? 0 : v,
                          ),
                        ),
                      ];
                    }(),
                    // O10 — what the audio actually measures. Peak/RMS are
                    // technical units (like dBFS/Hz), so they aren't translated.
                    const SizedBox(height: 12),
                    Builder(
                      builder: (statsCtx) {
                        final s = clipStats(track, index);
                        final small = Theme.of(statsCtx).textTheme.bodySmall;
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${(s.durationMs / 1000).toStringAsFixed(2)} s'
                                ' · ${s.channels == 2 ? 'stereo' : 'mono'}'
                                ' · peak ${s.peakDb.toStringAsFixed(1)} dBFS'
                                ' · RMS ${s.rmsDb.toStringAsFixed(1)} dBFS',
                                style: small,
                              ),
                            ),
                            if (s.clippedSamples > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  l10n.dawStatsClipping,
                                  style: small?.copyWith(
                                    color: Theme.of(statsCtx).colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          AppLocalizations.of(context)!.dawClipFx,
                          style: Theme.of(sheetCtx).textTheme.labelLarge,
                        ),
                        const Spacer(),
                        Text(
                          hasSelectedTargets
                              ? AppLocalizations.of(context)!
                                  .dawNSelected(selectedTargets.length)
                              : 'This clip',
                          style: Theme.of(sheetCtx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 2,
                      children: [
                        IconButton(
                          tooltip: AppLocalizations.of(context)!
                              .dawCopyFxToSelectedClips,
                          icon: const Icon(Icons.checklist),
                          onPressed: effects.isEmpty || !hasSelectedTargets
                              ? null
                              : () {
                                  _daw.copyClipEffectsToClips(
                                    track,
                                    index,
                                    selectedTargets,
                                  );
                                  setSheet(() {});
                                  if (_playing) play();
                                },
                        ),
                        PopupMenuButton<DawClipEffectPreset>(
                          tooltip: AppLocalizations.of(context)!
                              .dawApplyPresetToSelectedClips,
                          icon: const Icon(Icons.playlist_add_check),
                          enabled: hasSelectedTargets,
                          onSelected: (preset) {
                            _daw.applyClipEffectPresetToClips(
                              selectedTargets,
                              preset,
                            );
                            setSheet(() {});
                            if (_playing) play();
                          },
                          itemBuilder: (_) => [
                            for (final preset in DawClipEffectPreset.values)
                              PopupMenuItem(
                                value: preset,
                                child: Text(_clipEffectPresetLabel(preset)),
                              ),
                          ],
                        ),
                        PopupMenuButton<DawClipEffectType>(
                          tooltip: AppLocalizations.of(context)!
                              .dawAddEffectToSelectedClips,
                          icon: const Icon(Icons.add_task),
                          enabled: hasSelectedTargets,
                          onSelected: (type) {
                            _daw.addClipEffectToClips(selectedTargets, type);
                            setSheet(() {});
                            if (_playing) play();
                          },
                          itemBuilder: (_) => [
                            for (final type in _clipEffectTypes)
                              PopupMenuItem(
                                value: type,
                                child: Text(_clipEffectLabel(type)),
                              ),
                          ],
                        ),
                        PopupMenuButton<DawClipEffectPreset>(
                          tooltip: AppLocalizations.of(context)!.dawApplyPreset,
                          icon: const Icon(Icons.auto_fix_high),
                          onSelected: (preset) {
                            _daw.applyClipEffectPreset(track, index, preset);
                            setSheet(() {});
                            if (_playing) play();
                          },
                          itemBuilder: (_) => [
                            for (final preset in DawClipEffectPreset.values)
                              PopupMenuItem(
                                value: preset,
                                child: Text(_clipEffectPresetLabel(preset)),
                              ),
                          ],
                        ),
                        PopupMenuButton<DawClipEffectType>(
                          tooltip: AppLocalizations.of(context)!.dawAddEffect,
                          icon: const Icon(Icons.add_circle_outline),
                          onSelected: (type) {
                            _daw.addClipEffect(track, index, type);
                            setSheet(() {});
                            if (_playing) play();
                          },
                          itemBuilder: (_) => [
                            for (final type in _clipEffectTypes)
                              PopupMenuItem(
                                value: type,
                                child: Text(_clipEffectLabel(type)),
                              ),
                          ],
                        ),
                      ],
                    ),
                    for (var fxIndex = 0; fxIndex < effects.length; fxIndex++)
                      _fxTile(
                        sheetCtx,
                        effects: effects,
                        fxIndex: fxIndex,
                        onToggle: () {
                          _daw.toggleClipEffect(track, index, fxIndex);
                          setSheet(() {});
                          if (_playing) play();
                        },
                        onMove: (delta) {
                          _daw.moveClipEffect(track, index, fxIndex, delta);
                          setSheet(() {});
                          if (_playing) play();
                        },
                        onRemove: () {
                          _daw.removeClipEffect(track, index, fxIndex);
                          setSheet(() {});
                          if (_playing) play();
                        },
                        onParam: (key, value) {
                          setSheet(() {
                            _daw.setClipEffectParam(
                              track,
                              index,
                              fxIndex,
                              key,
                              value,
                            );
                          });
                          if (_playing) play();
                        },
                        onAutomate: (key, startValue, endValue) async {
                          final points = _clipRangeAutomationPoints(
                            track,
                            index,
                            startValue,
                            endValue,
                          );
                          if (points.isEmpty) return;
                          setSheet(() {
                            _daw.setClipEffectAutomation(
                              track,
                              index,
                              fxIndex,
                              key,
                              points,
                            );
                          });
                          if (_playing) play();
                        },
                        onSetAutomation: (key, points) async {
                          setSheet(() {
                            _daw.setClipEffectAutomation(
                              track,
                              index,
                              fxIndex,
                              key,
                              points,
                            );
                          });
                          if (_playing) play();
                        },
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: frozen
                              ? null
                              : () {
                                  Navigator.of(sheetCtx).pop();
                                  _freezeWithToast(track, index);
                                },
                          icon: Icon(frozen ? Icons.lock : Icons.ac_unit),
                          label: Text(l10n.dawFreeze),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            duplicateClip(track, index);
                          },
                          icon: const Icon(Icons.control_point_duplicate),
                          label: Text(l10n.dawDuplicate),
                        ),
                        // Voice an engraved clip through an instrument from the
                        // assets library (W7). A default reset appears once voiced.
                        if (_daw.isScoreClip(track, index)) ...[
                          TextButton.icon(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _assignClipInstrument(track, index);
                            },
                            icon: const Icon(Icons.music_note),
                            label: Text(l10n.dawInstrument),
                          ),
                          if (_daw.clipInstrument(track, index) != null)
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                setClipInstrument(track, index, null);
                              },
                              icon: const Icon(Icons.music_off),
                              label: Text(l10n.dawInstrumentDefault),
                            ),
                          // Take this music to a symbolic editor; "Send to Audio
                          // Editor" there updates THIS clip in place (round-trip).
                          TextButton.icon(
                            onPressed: () {
                              final score = _daw.clipScore(track, index);
                              final source = _daw.clipSourceAt(track, index);
                              Navigator.of(sheetCtx).pop();
                              if (score != null) {
                                showScoreDestinations(
                                  context,
                                  score,
                                  credits: _daw.timeline.tracks[track]
                                      .clips[index].scoreCredits,
                                  onReturn: (edited, credits) =>
                                      _daw.replaceScoreClipSource(
                                    source,
                                    edited,
                                    credits: credits,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: Text(l10n.dawOpenInEditor),
                          ),
                        ],
                        // The same door for a clip that came from the Tracker.
                        // It still holds the song, so this hands back the very
                        // document — no conversion, nothing approximated.
                        if (_daw.isTrackerClip(track, index))
                          TextButton.icon(
                            onPressed: () {
                              final song = _daw.clipTrackerSong(track, index);
                              final source = _daw.clipSourceAt(track, index);
                              Navigator.of(sheetCtx).pop();
                              if (song != null) {
                                openTrackerSong(
                                  context,
                                  song.snapshot(),
                                  onReturn: (edited) => _daw
                                      .replaceTrackerClipSource(source, edited),
                                );
                              }
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: Text(l10n.dawOpenInEditor),
                          ),
                        // C2 — the same door for the two kinds that never had
                        // one. A beat sent from the Drum Kit and a groove sent
                        // from the Loop Mixer still hold their grid and their
                        // spec, so this is exact retrieval like the tracker
                        // case: nothing is transcribed, nothing approximated.
                        if (_daw.isDrumClip(track, index))
                          TextButton.icon(
                            onPressed: () {
                              final pattern =
                                  _daw.clipDrumPattern(track, index);
                              final timing = _daw.clipDrumTiming(track, index);
                              final source = _daw.clipSourceAt(track, index);
                              Navigator.of(sheetCtx).pop();
                              if (pattern != null) {
                                openDrumPattern(
                                  context,
                                  pattern,
                                  timing: timing,
                                  onReturn: (edited, editedTiming) =>
                                      _daw.replaceDrumClipSource(
                                    source,
                                    edited,
                                    editedTiming,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: Text(l10n.dawOpenInEditor),
                          ),
                        if (_daw.isGrooveClip(track, index))
                          TextButton.icon(
                            onPressed: () {
                              final source = _daw.clipSourceAt(track, index);
                              Navigator.of(sheetCtx).pop();
                              if (source is GrooveSource) {
                                openGroove(
                                  context,
                                  source.spec,
                                  masterFxChain: source.masterFxChain,
                                  onReturn: (edited, chain) =>
                                      _daw.replaceGrooveClipSource(
                                    source,
                                    edited,
                                    masterFxChain: chain,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: Text(l10n.dawOpenInEditor),
                          ),
                        if (_daw.clipSourceAt(track, index)
                            case ScoreSource() ||
                                TrackerSource() ||
                                DrumSource() ||
                                GrooveSource())
                          TextButton.icon(
                            key: const Key('daw-clip-music-to-tray'),
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _copyClipMusic(track, index);
                            },
                            icon: const Icon(Icons.content_paste_go),
                            label: Text(l10n.trayPutClip),
                          ),
                        // WS-X6 — put this clip's audio on the clipboard AS AN
                        // INSTRUMENT, which is the maintainer's own first
                        // example: a few samples taken here, played as voices in
                        // Loop Studio. Not as a document — a document would only
                        // ever land back on a lane, which is where it already is.
                        if (_sampleInstrumentFor(track, index) case final inst?)
                          TextButton.icon(
                            key: const Key('daw-clip-to-tray'),
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _tray.addInstrument(
                                label: _daw.trackName(track).isEmpty
                                    ? 'Sample'
                                    : _daw.trackName(track),
                                instrument: inst,
                                kind: AppMode.audio,
                              );
                              setState(() => _trayOpen = true);
                            },
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: Text(l10n.trayPutSample),
                          ),
                        // The cross-mode door: a COPY, converted, with its
                        // cost named before it runs. Null for a clip whose
                        // model no other editor can hold (a recording).
                        if (_openACopyIn(sheetCtx, track, index)
                            case final openIn?)
                          openIn,
                        // The in-place twin: convert, edit in the other editor,
                        // and the edit REPLACES this clip (it becomes the edited
                        // mode) so mixing continues on it. Same loss warning; the
                        // replacement is undoable.
                        if (_openAndReplaceIn(sheetCtx, track, index)
                            case final replaceIn?)
                          replaceIn,
                        // C5 — the way back for a raw recording: no symbolic
                        // model to convert, so transcribe its audio onto a new
                        // notation clip (the audio stays).
                        if (_transcribeAction(sheetCtx, track, index)
                            case final transcribe?)
                          transcribe,
                        // D3 — ride the level across THIS take without
                        // splitting it. Distinct from the lane automation in
                        // the track menu: that one is anchored to the timeline,
                        // this shape moves with the clip.
                        TextButton.icon(
                          onPressed: () async {
                            Navigator.of(sheetCtx).pop();
                            await _editClipEnvelope(track, index);
                          },
                          icon: const Icon(Icons.show_chart),
                          label: Text(
                            AppLocalizations.of(context)!.dawClipEnvelope,
                          ),
                        ),
                        // WS-A7 — follow the project tempo. Offered only when
                        // the clip can actually say what tempo it is IN:
                        // without that there is nothing to warp FROM, and a
                        // switch that silently does nothing is worse than an
                        // absent one.
                        TextButton.icon(
                          onPressed: () async {
                            Navigator.of(sheetCtx).pop();
                            await _toggleClipWarp(track, index);
                          },
                          icon: Icon(
                            _daw.clipWarps(track, index)
                                ? Icons.link
                                : Icons.link_off,
                          ),
                          label: Text(
                            _daw.clipWarps(track, index)
                                ? 'Following tempo '
                                    '(${_daw.clipNativeBpm(track, index)?.round()} BPM)'
                                : 'Follow project tempo',
                          ),
                        ),
                        // WS-A9 — which stretch a warp uses. Only shown when
                        // the clip actually warps: it is meaningless otherwise,
                        // and an inert control teaches people to ignore the
                        // panel.
                        if (_daw.clipWarps(track, index))
                          TextButton.icon(
                            onPressed: () async {
                              Navigator.of(sheetCtx).pop();
                              await _pickWarpQuality(track, index);
                            },
                            icon: const Icon(Icons.graphic_eq),
                            label: Text(
                              'Stretch: '
                              '${_daw.clipWarpQuality(track, index).name}',
                            ),
                          ),
                        // D5 — the alternative takes. The count is on the
                        // label because which take is playing is otherwise
                        // invisible on the timeline.
                        TextButton.icon(
                          onPressed: () async {
                            Navigator.of(sheetCtx).pop();
                            await _pickTake(track, index);
                          },
                          icon: const Icon(Icons.layers),
                          label: Text(
                            _daw.takeCount(track, index) > 1
                                ? 'Takes '
                                    '(${_daw.activeTake(track, index) + 1}'
                                    '/${_daw.takeCount(track, index)})'
                                : 'Takes',
                          ),
                        ),
                        // Split at the playhead — only when it falls inside the clip.
                        TextButton.icon(
                          onPressed: canSplitClip(track, index, playheadMs)
                              ? () {
                                  Navigator.of(sheetCtx).pop();
                                  splitClip(track, index, playheadMs);
                                }
                              : null,
                          icon: const Icon(Icons.content_cut),
                          label: Text(l10n.dawSplit),
                        ),
                        TextButton.icon(
                          onPressed: canCrossfadeWithNext(track, index)
                              ? () {
                                  Navigator.of(sheetCtx).pop();
                                  crossfadeWithNext(track, index);
                                }
                              : null,
                          icon: const Icon(Icons.compare_arrows),
                          label: Text(
                            AppLocalizations.of(context)!.dawCrossfadeNext,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            reverseClip(track, index);
                          },
                          icon: const Icon(Icons.fast_rewind),
                          label: Text(l10n.dawReverse),
                        ),
                        // Destructive amplitude tools (bake the clip): normalize
                        // to a peak target, flip phase, strip a DC offset.
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            normalizeClip(track, index);
                          },
                          icon: const Icon(Icons.vertical_align_center),
                          label: Text(l10n.dawNormalize),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            invertClip(track, index);
                          },
                          icon: const Icon(Icons.swap_vert),
                          label: Text(l10n.dawInvertPhase),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            removeClipDcOffset(track, index);
                          },
                          icon: const Icon(Icons.horizontal_rule),
                          label: Text(l10n.dawRemoveDc),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            trimSilenceFromClip(track, index);
                          },
                          icon: const Icon(Icons.content_cut),
                          label: Text(l10n.dawTrimSilence),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _amplifyClipDialog(track, index);
                          },
                          icon: const Icon(Icons.graphic_eq),
                          label: Text(l10n.dawAmplify),
                        ),
                        // Move to another lane — the reliable path when a
                        // long-press drag is fiddly (phones, precise moves).
                        if (_daw.timeline.tracks.length > 1)
                          MenuAnchor(
                            menuChildren: [
                              for (var t = 0;
                                  t < _daw.timeline.tracks.length;
                                  t++)
                                if (t != track)
                                  MenuItemButton(
                                    onPressed: () {
                                      Navigator.of(sheetCtx).pop();
                                      moveClipToTrack(track, index, t);
                                    },
                                    leadingIcon: const Icon(Icons.swap_horiz),
                                    child: Text(
                                      _daw.timeline.tracks[t].name.isEmpty
                                          ? '${t + 1}'
                                          : _daw.timeline.tracks[t].name,
                                    ),
                                  ),
                            ],
                            builder: (context, controller, _) =>
                                TextButton.icon(
                              onPressed: () => controller.isOpen
                                  ? controller.close()
                                  : controller.open(),
                              icon: const Icon(Icons.swap_horiz),
                              label: Text(l10n.dawMoveToLane),
                            ),
                          ),
                        // O15 — see what's IN the clip, not just how loud.
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _showClipSpectrogram(track, index);
                          },
                          icon: const Icon(Icons.gradient),
                          label: Text(l10n.dawSpectrogram),
                        ),
                        // Tape-style speed: slower (½×) / faster (2×).
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            resampleClip(track, index, 0.5);
                          },
                          icon: const Icon(Icons.slow_motion_video),
                          label: Text(l10n.dawSlower),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            resampleClip(track, index, 2.0);
                          },
                          icon: const Icon(Icons.speed),
                          label: Text(l10n.dawFaster),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            removeClip(track, index);
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l10n.dawRemoveClip),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// The `(from-mode, document)` a clip exposes to the cross-mode doors, or null
  /// when it has none. Score and Tracker clips hand their model directly; a DRUM
  /// beat is read as a percussion tracker song (beat→tracker, lossless) and a
  /// GROOVE as its engraved score (`grooveParts`) — so both get a cross-mode door
  /// too. Null for a raw recording (no symbolic model — Transcribe is the only
  /// route) or a purely-percussive groove (nothing to engrave).
  /// C5 — the one-way door back. A raw-audio clip (a recording, an import, a
  /// bounce) has no symbolic model to convert, so the only way to get notes out
  /// of it is to *listen*: run the pure-Dart monophonic transcriber over its PCM
  /// and drop the detected melody onto a NEW notation clip. Non-destructive —
  /// the audio clip stays put; the score is a sibling you can then re-voice,
  /// open in any editor, or bounce back. Null for any clip that already has a
  /// symbolic model ([_clipSymbolicDoc] handles those; you'd never transcribe a
  /// score back from its own audio).
  Widget? _transcribeAction(BuildContext sheetCtx, int track, int index) {
    final source = _daw.clipSourceAt(track, index);
    if (source is! SampleSource && source is! StereoSampleSource) return null;
    return TextButton.icon(
      key: const ValueKey('transcribe-clip'),
      onPressed: () => _transcribeClipToScore(sheetCtx, track, index),
      icon: const Icon(Icons.lyrics_outlined),
      label: Text(AppLocalizations.of(context)!.dawTranscribeToNotation),
    );
  }

  /// Renders the clip's PCM (whatever the source is) and transcribes it to a
  /// score with the always-available monophonic engine (no model download), then
  /// adds the result as a fresh, independently editable [ScoreSource] clip.
  Future<void> _transcribeClipToScore(
    BuildContext sheetCtx,
    int track,
    int index,
  ) async {
    final source = _daw.clipSourceAt(track, index);
    Navigator.of(sheetCtx).pop();
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.dawTranscribing)),
      );
    try {
      final pcm = source.render(kDawSampleRate);
      // kDawSampleRate is the transcriber's default rate; passing it would trip
      // avoid_redundant_argument_values.
      final score = await transcribePcmToScore(pcm);
      if (!mounted) return;
      _daw.addClip(ScoreSource.single(score));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context)!.dawTranscribedClipAdded),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context)!.dawTranscribeFailed('$e')),
          ),
        );
    }
  }

  (AppMode, Object)? _clipSymbolicDoc(ClipSource source) {
    if (source is ScoreSource) return (AppMode.score, source.score);
    if (source is TrackerSource) return (AppMode.tracker, source.song);
    if (source is DrumSource) {
      return (AppMode.tracker, drumSongFromClip(source.pattern, source.timing));
    }
    if (source is GrooveSource) {
      final parts = grooveParts(
        LoopEngine()..applySpec(source.spec),
        nameOf: (id) => id,
      );
      return parts == null ? null : (AppMode.score, parts.score);
    }
    return null;
  }

  /// Wraps a converted loop document (a cells list) as a [GrooveSpec] whose
  /// USER ('voice') track holds those cells, so the Loop Mixer can be seeded from
  /// it — the bridge produces cells, the Loop Mixer speaks grooves.
  GrooveSpec _loopSpecFromCells(
    List<PatternCell> cells,
    ScoreCredits credits,
    LoopMeter meter,
  ) =>
      GrooveSpec(
        meter: meter,
        trackCredits: {
          if (credits.all.isNotEmpty)
            LoopEngine.userTrackId: ScoreCredits.shared(credits.all),
        },
        userCells: takeSteps(cells, meter.patternSteps),
        enabled: {LoopEngine.userTrackId},
      );

  /// C3 — "Open a copy in…" for a clip whose model is a document the
  /// [ProjectBridge] can convert (now including drum + groove via
  /// [_clipSymbolicDoc]).
  ///
  /// Distinct from the exact "Open in editor" door above it, and deliberately
  /// so. That one hands the clip's OWN model to its OWN editor and takes the
  /// edit back into the same clip: nothing is converted, so nothing can be
  /// lost. This one crosses modes — a tracker pattern read as notation, a score
  /// fretted for tab — which always costs something, so it goes through
  /// [OpenInMenu]: the menu names the cost of each edge up front and makes a
  /// lossy conversion confirm before it runs.
  ///
  /// A converted document opens as a COPY with no send-back callback. Routing a
  /// lossy conversion back into the source clip would quietly overwrite the
  /// user's original with a degraded version of itself; "Send to Audio Editor"
  /// from the target editor adds it as a new clip instead, which keeps both.
  ///
  /// All four other modes are offered now: score / tab / tracker directly, and
  /// LOOP by seeding the Loop Mixer's user track from the converted cells (see
  /// [_loopSpecFromCells]) — the restriction that once dropped Loop is gone.
  Widget? _openACopyIn(BuildContext sheetCtx, int track, int index) {
    final source = _daw.clipSourceAt(track, index);
    final sym = _clipSymbolicDoc(source);
    if (sym == null) return null;
    final l10n = AppLocalizations.of(context)!;
    final from = sym.$1;
    final document = sym.$2;
    final credits = _daw.timeline.tracks[track].clips[index].scoreCredits;
    return OpenInMenu(
      from: from,
      documentBuilder: () => document,
      targets: const [
        AppMode.score,
        AppMode.tab,
        AppMode.tracker,
        AppMode.loop,
      ],
      tooltip: l10n.openInCopyTooltip,
      icon: const Icon(Icons.call_split),
      onConverted: (target, result) {
        final converted = result.document;
        if (converted == null) return;
        Navigator.of(sheetCtx).pop();
        switch (target) {
          case AppMode.score:
            if (converted is MultiPartScore) {
              openScoreInWorkshop(
                context,
                converted,
                credits: credits,
              );
            }
          case AppMode.tab:
            // The bridge's tab document is a `TabDocument`, but the Tab
            // Workshop is seeded from a SCORE and does its own fretting — that
            // fretting IS the score→tab conversion, so handing it the notes is
            // both simpler and exactly what the menu promised ("picks a
            // playable fingering for you"). What it needs is therefore the
            // music as a score, which for a score clip it already is and for a
            // tracker clip is one more bridge hop.
            final asScore = _clipAsScore(from, document);
            if (asScore != null) {
              openScoreInTab(context, asScore, credits: credits);
            }
          case AppMode.tracker:
            if (converted is TrackerSong) {
              openTrackerSong(
                context,
                converted..scoreCredits = ScoreCredits.shared(credits.all),
              );
            }
          case AppMode.loop:
            // The loop document is a cells list; seed the Loop Mixer's user
            // ('voice') track from it. "Send to Audio Editor" there adds a new
            // groove clip (copy), leaving this one untouched.
            if (converted is List<PatternCell>) {
              openGroove(
                context,
                _loopSpecFromCells(
                  converted,
                  ProjectBridge.melodyCredits(document, credits),
                  result.loopMeter ?? LoopMeter.fourFour,
                ),
              );
            }
          case AppMode.audio:
            break; // a bounce, not a conversion — see the doc comment.
        }
      },
    );
  }

  /// The IN-PLACE twin of [_openACopyIn]: convert to the chosen mode, edit
  /// there, and the returned document REPLACES this clip's source (the clip
  /// becomes the edited mode) so mixing continues on the very same clip. Same
  /// lossy-conversion warning as the copy door; the source-replace is undoable.
  /// Offered for the same clip kinds the copy door supports (score/tracker).
  Widget? _openAndReplaceIn(BuildContext sheetCtx, int track, int index) {
    final source = _daw.clipSourceAt(track, index);
    final sym = _clipSymbolicDoc(source);
    if (sym == null) return null;
    final l10n = AppLocalizations.of(context)!;
    final from = sym.$1;
    final document = sym.$2;
    final credits = _daw.timeline.tracks[track].clips[index].scoreCredits;
    return OpenInMenu(
      from: from,
      documentBuilder: () => document,
      targets: const [
        AppMode.score,
        AppMode.tab,
        AppMode.tracker,
        AppMode.loop,
      ],
      tooltip: l10n.openInReplaceTooltip,
      keyPrefix: 'replace-',
      icon: const Icon(Icons.sync_alt),
      onConverted: (target, result) {
        final converted = result.document;
        if (converted == null) return;
        Navigator.of(sheetCtx).pop();
        switch (target) {
          case AppMode.score:
            if (converted is MultiPartScore) {
              openScoreInWorkshop(
                context,
                converted,
                credits: credits,
                onReturn: (edited, credits) => _daw.replaceScoreClipSource(
                  source,
                  edited,
                  credits: credits,
                ),
              );
            }
          case AppMode.tab:
            final asScore = _clipAsScore(from, document);
            if (asScore != null) {
              openScoreInTab(
                context,
                asScore,
                credits: credits,
                // Tab sends a SCORE back, so the clip returns as a score clip.
                onReturn: (edited, resultCredits) =>
                    _daw.replaceScoreClipSource(
                  source,
                  edited,
                  credits: resultCredits,
                ),
              );
            }
          case AppMode.tracker:
            if (converted is TrackerSong) {
              openTrackerSong(
                context,
                converted..scoreCredits = ScoreCredits.shared(credits.all),
                onReturn: (edited) =>
                    _daw.replaceTrackerClipSource(source, edited),
              );
            }
          case AppMode.loop:
            // Seed the Loop Mixer's user track from the loop cells; its edited
            // groove replaces this clip (it becomes a groove clip).
            if (converted is List<PatternCell>) {
              openGroove(
                context,
                _loopSpecFromCells(
                  converted,
                  ProjectBridge.melodyCredits(document, credits),
                  result.loopMeter ?? LoopMeter.fourFour,
                ),
                onReturn: (edited, chain) => _daw.replaceGrooveClipSource(
                  source,
                  edited,
                  masterFxChain: chain,
                ),
              );
            }
          case AppMode.audio:
            break;
        }
      },
    );
  }

  /// [document] as engraved music: itself when it already is, else via the
  /// bridge. Null when that conversion cannot be made — the caller then opens
  /// nothing rather than opening something empty.
  MultiPartScore? _clipAsScore(AppMode from, Object document) {
    if (document is MultiPartScore) return document;
    final result = ProjectBridge.convert(
      from: from,
      to: AppMode.score,
      document: document,
    );
    final converted = result.document;
    return converted is MultiPartScore ? converted : null;
  }

  String _clipKind(Clip clip) {
    final s = clip.source;
    return s is DrumSource
        ? '🥁'
        : s is ScoreSource
            ? '🎼'
            : s is GrooveSource
                ? '🎛️'
                : s is TrackerSource
                    ? '🎹'
                    : '🎵';
  }

  /// WS-T3 — the shared bindings, loaded once so a rebinding persists.
  final KeymapService _keymap = KeymapService()..load();
  final FocusNode _keyFocus = FocusNode(debugLabel: 'dawKeys');

  /// Desktop/web keyboard shortcuts for the transport: Space toggles play/stop,
  /// Delete/Backspace removes the selected clips. The DAW has no persistent text
  /// field on this surface, so intercepting these globally is safe.
  KeyEventResult _handleDawKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // WS-T3 — the same shared table the Tracker resolves through, so a
    // rebinding made once applies on both surfaces. This screen handles the
    // subset in `kDawIntents`; everything else falls through untouched, which
    // is what lets one table serve three unlike surfaces.
    final intent = _keymap.keymap.intentFor(
      chordOf(event.logicalKey, HardwareKeyboard.instance),
    );
    switch (intent) {
      case AppIntent.transportToggle:
        _playing ? stop() : play();
        return KeyEventResult.handled;
      case AppIntent.editDelete:
        // Unlike the Tracker's, this one is conditional: with nothing
        // selected the key should stay available to whatever else wants it.
        if (_hasSelectedClips) {
          _deleteSelectedClips();
          return KeyEventResult.handled;
        }
      case AppIntent.editUndo:
        if (_daw.canUndo) {
          undo();
          return KeyEventResult.handled;
        }
      case AppIntent.editRedo:
        if (_daw.canRedo) {
          redo();
          return KeyEventResult.handled;
        }
      // WS-A3 — the verbs a timeline lives on. Each acts on the SELECTION and
      // does nothing without one, rather than guessing which clip was meant.
      case AppIntent.clipSplit:
        if (_splitSelectedAtPlayhead()) return KeyEventResult.handled;
      case AppIntent.trimToSelection:
        if (_hasFxRange) {
          _cropToMarkedRange();
          return KeyEventResult.handled;
        }
      case AppIntent.nudgeLeft:
        if (_nudgeSelected(-kNudgeMs)) return KeyEventResult.handled;
      case AppIntent.nudgeRight:
        if (_nudgeSelected(kNudgeMs)) return KeyEventResult.handled;
      case AppIntent.markerPrevious:
        if (_daw.markerBefore(playheadMs) case final marker?) {
          seekTo(marker.ms);
          return KeyEventResult.handled;
        }
      case AppIntent.markerNext:
        if (_daw.markerAfter(playheadMs) case final marker?) {
          seekTo(marker.ms);
          return KeyEventResult.handled;
        }
      case AppIntent.toggleMute:
        if (_selectedTrack case final track?) {
          toggleTrackMute(track);
          return KeyEventResult.handled;
        }
      case AppIntent.toggleSolo:
        if (_selectedTrack case final track?) {
          toggleTrackSolo(track);
          return KeyEventResult.handled;
        }
      default:
        break;
    }
    return KeyEventResult.ignored;
  }

  /// How far a keyboard nudge moves a clip. Small enough to be a correction,
  /// large enough to be worth pressing — and deliberately NOT grid-snapped, for
  /// the same reason `nudgeClips` is not: nudging is what you reach for when
  /// the grid is not where you want to be.
  static const double kNudgeMs = 10;

  int? get _selectedTrack => _selection.singleLane(_daw.timeline);

  bool _splitSelectedAtPlayhead() {
    final position = playheadMs;
    return _selection.split(
      _daw.timeline,
      (target) => canSplitClip(target.track, target.index, position),
      (target) => splitClip(target.track, target.index, position),
    );
  }

  bool _nudgeSelected(double ms) => _selection.nudge(_daw, ms);

  /// The app-bar transport/edit actions, made width-aware so the row never
  /// overflows on a narrow (phone/web) window. Essential actions (help,
  /// undo/redo, play/stop) stay as icons; the rest collapse into a single
  /// "more" menu below a threshold width.
  List<Widget> _toolbarActions(
    BuildContext context,
    DawService daw,
    ColorScheme scheme,
    AppLocalizations l10n,
    double width,
  ) {
    final narrow = width < 640;

    final primary = <Widget>[
      if (SoundBrowserDock.fits(width))
        IconButton(
          key: const Key('daw-browser-toggle'),
          icon: const Icon(Icons.bookmarks_outlined),
          tooltip: l10n.dawSavedChains,
          isSelected: _browserOpen,
          onPressed: () => setState(() => _browserOpen = !_browserOpen),
        ),
      IconButton(
        icon: const Icon(Icons.help_outline),
        tooltip: l10n.dawHelpTooltip,
        onPressed: () => showDawHelpSheet(context),
      ),
      // ⚠️ Undo, redo and play USED to be here. They are the shared
      // `TransportBar`'s now (WS-W3) — the card's point is killing divergent
      // transports, not adding a fourth row, so this is a REPLACEMENT. Two play
      // buttons would also be the honest signal that I had done it wrong.
    ];

    // Secondary actions: shown as icons when wide, folded into a menu when
    // narrow. `active` marks a lit toggle (loop / snap).
    final secondary =
        <({IconData icon, String label, VoidCallback? onPressed, bool active})>[
      (
        icon: Icons.content_copy,
        label: l10n.dawCopyClips,
        onPressed: _hasSelectedClips ? _copySelectedClips : null,
        active: false,
      ),
      (
        icon: Icons.content_cut,
        label: l10n.dawCutClips,
        onPressed: _hasSelectedClips
            ? () => _deleteSelectedClips(copyFirst: true)
            : null,
        active: false,
      ),
      (
        icon: Icons.content_paste,
        label: l10n.dawPasteClips,
        onPressed: _clipClipboard.isEmpty ? null : _pasteClipClipboard,
        active: false,
      ),
      (
        icon: Icons.delete_sweep_outlined,
        label: l10n.dawDeleteClips,
        onPressed: _hasSelectedClips ? _deleteSelectedClips : null,
        active: false,
      ),
      (
        icon: Icons.repeat,
        label: l10n.dawLoop,
        onPressed: toggleLoop,
        active: _loop,
      ),
      // The project mixer as an overlay. It used to be a sixth top-level
      // module, which meant leaving the arrangement to move a fader; here the
      // timeline stays visible behind the sheet.
      (
        icon: Icons.tune,
        label: l10n.mixerConsoleTitle,
        onPressed: () => showMixerConsoleSheet(context),
        active: false,
      ),
      (
        icon: daw.snapOn ? Icons.grid_on : Icons.grid_off,
        label: l10n.dawSnap,
        onPressed: toggleSnap,
        active: daw.snapOn,
      ),
      (
        icon: Icons.download,
        label: l10n.audioExportTitle,
        onPressed: daw.clipCount == 0 ? null : _exportDoor,
        active: false,
      ),
      (
        icon: Icons.delete_outline,
        label: l10n.trackerClear,
        onPressed: daw.clipCount == 0 ? null : clear,
        active: false,
      ),
      // WS-W4's last clause. In `secondary` rather than `primary` because this
      // list is already width-aware — it collapses into the "more" menu on a
      // narrow window — so adding here cannot overflow the app bar by
      // construction.
      (
        // NOT `content_paste` — this screen already uses that icon for
        // "paste clips", and two identical icons in one toolbar is a
        // coin toss for the person pressing one.
        icon: Icons.inventory_2_outlined,
        label: l10n.trayTitle,
        onPressed: () => setState(() => _trayOpen = !_trayOpen),
        active: _trayOpen,
      ),
      (
        icon: Icons.history,
        label: l10n.dawEditHistory,
        onPressed: () => showUndoHistorySheet(context, history: daw.history),
        active: false,
      ),
    ];

    if (!narrow) {
      return [
        ...primary,
        for (final s in secondary)
          IconButton(
            icon: Icon(s.icon, color: s.active ? scheme.primary : null),
            tooltip: s.label,
            onPressed: s.onPressed,
          ),
      ];
    }

    return [
      ...primary,
      PopupMenuButton<VoidCallback?>(
        icon: const Icon(Icons.more_vert),
        tooltip: l10n.dawMoreActions,
        onSelected: (cb) => cb?.call(),
        itemBuilder: (ctx) => [
          for (final s in secondary)
            PopupMenuItem<VoidCallback?>(
              enabled: s.onPressed != null,
              value: s.onPressed,
              child: Row(
                children: [
                  Icon(
                    s.icon,
                    size: 20,
                    color: s.active ? scheme.primary : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(s.label)),
                  if (s.active)
                    Icon(Icons.check, size: 18, color: scheme.primary),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  Widget _editorWithBrowser({required Widget child}) => SafeArea(
        child: SoundBrowserDock(
          open: _browserOpen,
          onClose: () => setState(() => _browserOpen = false),
          showVoices: false,
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final daw = context.watch<DawService>(); // rebuild as clips are sent

    return LayoutBuilder(
      builder: (context, constraints) => _buildEditor(
        daw,
        scheme,
        l10n,
        constraints.maxWidth - MediaQuery.paddingOf(context).horizontal,
      ),
    );
  }

  Widget _buildEditor(
    DawService daw,
    ColorScheme scheme,
    AppLocalizations l10n,
    double width,
  ) {
    return Focus(
      // An explicit node so it can be disposed with the screen — and so a test
      // can claim it, since autofocus does not win against the route's focus
      // scope in the test binding.
      focusNode: _keyFocus,
      autofocus: true,
      onKeyEvent: _handleDawKey,
      child: Scaffold(
        appBar: GameAppBar(
          title: l10n.dawTitle,
          actions: _toolbarActions(context, daw, scheme, l10n, width),
        ),
        body: _editorWithBrowser(
          child: Column(
            children: [
              // WS-W3 — the shared transport, hosted for real.
              //
              // Only honest since WS-W2 step 2: until this screen ACCEPTED
              // play/stop from the transport, a bar that calls
              // `transport.togglePlay` would have moved a readout and sounded
              // nothing. Undo/redo are passed in because the bar cannot know
              // whose history it is showing — and since the W4 fold-in, ours is
              // the shared one, so these buttons act on the same stack the
              // history sheet lists.
              TransportBar(
                transport: _transport,
                onUndo: undo,
                onRedo: redo,
                canUndo: daw.canUndo,
                canRedo: daw.canRedo,
              ),
              // WS-X6 — the clipboard band, INLINE so a chip and the lanes below
              // are in one tree: that is what lets a groove put on in Loop Studio
              // be dragged straight onto a lane here, through the drop target
              // this screen already had.
              if (_trayOpen)
                TrayPanel(
                  tray: _tray,
                  title: l10n.trayTitle,
                  emptyHint: l10n.trayEmpty,
                  onPlace: _placeFromTray,
                ),
              // A DAW look from the first frame: the lanes/ruler are always shown
              // (even empty), with a gentle hint banner until the first clip lands.
              if (daw.clipCount == 0)
                Container(
                  width: double.infinity,
                  color: scheme.surfaceContainerHighest,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.dawEmpty,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _timeline(daw, scheme)),
              const Divider(height: 1),
              // The control strip wraps into many rows at narrow widths; bound it
              // to half the viewport and let it scroll so it never pushes the
              // timeline off-screen (keeps every control reachable on phone/web).
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Add clip is timeline material only. Instrument
                        // generation lives in the Sound Library; voice shaping
                        // lives in track FX.
                        MenuAnchor(
                          menuChildren: [
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.graphic_eq),
                              onPressed: addSample,
                              child: Text(l10n.dawAddFromLibrary),
                            ),
                            MenuItemButton(
                              leadingIcon:
                                  const Icon(Icons.file_upload_outlined),
                              onPressed: _importAudioFile,
                              child: Text(l10n.dawImportAudioFile),
                            ),
                            MenuItemButton(
                              leadingIcon:
                                  const Icon(Icons.library_music_outlined),
                              onPressed: _addMusic,
                              child: Text(l10n.dawAddMusic),
                            ),
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.colorize),
                              onPressed: _addFromExtractor,
                              child: Text(l10n.dawExtractSample),
                            ),
                            const Divider(height: 1),
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.music_note),
                              onPressed: addDemoBeat,
                              child: Text(l10n.dawAddBeat),
                            ),
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.piano),
                              onPressed: addDemoTune,
                              child: Text(l10n.dawAddTune),
                            ),
                          ],
                          builder: (context, controller, _) =>
                              FilledButton.icon(
                            onPressed: () => controller.isOpen
                                ? controller.close()
                                : controller.open(),
                            icon: const Icon(Icons.add),
                            label: Text(l10n.dawAddClip),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed:
                              daw.clipCount < 2 ? null : _mergeAllWithToast,
                          icon: const Icon(Icons.layers),
                          label: Text(l10n.dawMergeAll),
                        ),
                        OutlinedButton.icon(
                          onPressed: daw.clipCount == 0 ? null : _saveProject,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(l10n.dawSaveProject),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openProject,
                          icon: const Icon(Icons.folder_open),
                          label: Text(l10n.dawOpenProject),
                        ),
                        OutlinedButton.icon(
                          onPressed: addTrack,
                          icon: const Icon(Icons.add_road),
                          label: Text(l10n.dawAddTrack),
                        ),
                        OutlinedButton.icon(
                          onPressed: _masterFxMenu,
                          icon: const Icon(Icons.graphic_eq),
                          label:
                              Text(AppLocalizations.of(context)!.dawMasterFx),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busMenu,
                          icon: const Icon(Icons.call_merge),
                          label: Text(AppLocalizations.of(context)!.dawBuses),
                        ),
                        // WS-T3 — the keyboard reference. An unlisted shortcut
                        // does not exist, and this screen's shortcuts have
                        // never been written down anywhere.
                        OutlinedButton.icon(
                          onPressed: () => showKeymapSheet(
                            context,
                            keymap: _keymap.keymap,
                            supported: kDawIntents,
                            service: _keymap,
                          ),
                          icon: const Icon(Icons.keyboard),
                          label: Text(
                            AppLocalizations.of(context)!.trackerKeyHelp,
                          ),
                        ),
                        // WS-A5 — the meter. Disabled with nothing to measure,
                        // rather than opening onto "Silence".
                        OutlinedButton.icon(
                          onPressed: daw.clipCount == 0 ? null : _showLoudness,
                          icon: const Icon(Icons.speed),
                          label:
                              Text(AppLocalizations.of(context)!.dawLoudness),
                        ),
                        // O13 — drop a labelled marker at the playhead, and
                        // hop between them.
                        MenuAnchor(
                          menuChildren: [
                            MenuItemButton(
                              onPressed: _addMarkerAtPlayhead,
                              leadingIcon: const Icon(Icons.flag),
                              child: Text(l10n.dawAddMarker),
                            ),
                            MenuItemButton(
                              onPressed: daw.markerBefore(playheadMs) == null
                                  ? null
                                  : () => seekTo(
                                        daw.markerBefore(playheadMs)!.ms,
                                      ),
                              leadingIcon: const Icon(Icons.skip_previous),
                              child: Text(l10n.dawPreviousMarker),
                            ),
                            MenuItemButton(
                              onPressed: daw.markerAfter(playheadMs) == null
                                  ? null
                                  : () =>
                                      seekTo(daw.markerAfter(playheadMs)!.ms),
                              leadingIcon: const Icon(Icons.skip_next),
                              child: Text(l10n.dawNextMarker),
                            ),
                            MenuItemButton(
                              onPressed:
                                  daw.markers.isEmpty ? null : daw.clearMarkers,
                              leadingIcon: const Icon(Icons.flag_outlined),
                              child: Text(l10n.dawClearMarkers),
                            ),
                          ],
                          builder: (context, controller, _) =>
                              OutlinedButton.icon(
                            onPressed: () => controller.isOpen
                                ? controller.close()
                                : controller.open(),
                            icon: const Icon(Icons.flag),
                            label: Text(l10n.dawMarkers),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: daw.clipCount == 0 ? null : _markRangeIn,
                          icon: const Icon(Icons.keyboard_tab),
                          label: Text(AppLocalizations.of(context)!.dawMarkIn),
                        ),
                        OutlinedButton.icon(
                          onPressed: daw.clipCount == 0 ? null : _markRangeOut,
                          icon: const Icon(Icons.keyboard_return),
                          label: Text(AppLocalizations.of(context)!.dawMarkOut),
                        ),
                        MenuAnchor(
                          menuChildren: [
                            SubmenuButton(
                              leadingIcon: const Icon(Icons.auto_fix_high),
                              menuChildren: [
                                for (final preset in DawClipEffectPreset.values)
                                  MenuItemButton(
                                    onPressed: _hasFxRange
                                        ? () => _applyRangePreset(preset)
                                        : null,
                                    child: Text(_clipEffectPresetLabel(preset)),
                                  ),
                              ],
                              child:
                                  Text(AppLocalizations.of(context)!.dawPreset),
                            ),
                            SubmenuButton(
                              leadingIcon: const Icon(Icons.add_circle_outline),
                              menuChildren: [
                                for (final type in _clipEffectTypes)
                                  MenuItemButton(
                                    onPressed: _hasFxRange
                                        ? () => _addRangeEffect(type)
                                        : null,
                                    child: Text(_clipEffectLabel(type)),
                                  ),
                              ],
                              child:
                                  Text(AppLocalizations.of(context)!.dawEffect),
                            ),
                          ],
                          builder: (context, controller, _) =>
                              OutlinedButton.icon(
                            onPressed: _hasFxRange
                                ? () => controller.isOpen
                                    ? controller.close()
                                    : controller.open()
                                : null,
                            icon: const Icon(Icons.segment),
                            label: Text(_rangeLabel()),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _hasFxRange ? _rangeGainDialog : null,
                          icon: const Icon(Icons.tune),
                          label:
                              Text(AppLocalizations.of(context)!.dawRangeGain),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _hasFxRange ? _trackAutomationDialog : null,
                          icon: const Icon(Icons.timeline),
                          label:
                              Text(AppLocalizations.of(context)!.dawTrackAuto),
                        ),
                        MenuAnchor(
                          menuChildren: [
                            for (final curve in DawFadeCurve.values)
                              MenuItemButton(
                                onPressed: _hasFxRange
                                    ? () => _applyRangeFade(
                                          fadeIn: true,
                                          curve: curve,
                                        )
                                    : null,
                                leadingIcon: const Icon(Icons.trending_up),
                                child: Text(
                                  AppLocalizations.of(context)!
                                      .dawFadeInCurve(_fadeCurveLabel(curve)),
                                ),
                              ),
                            for (final curve in DawFadeCurve.values)
                              MenuItemButton(
                                onPressed: _hasFxRange
                                    ? () => _applyRangeFade(
                                          fadeIn: false,
                                          curve: curve,
                                        )
                                    : null,
                                leadingIcon: const Icon(Icons.trending_down),
                                child: Text(
                                  AppLocalizations.of(context)!
                                      .dawFadeOutCurve(_fadeCurveLabel(curve)),
                                ),
                              ),
                          ],
                          builder: (context, controller, _) =>
                              OutlinedButton.icon(
                            onPressed: _hasFxRange
                                ? () => controller.isOpen
                                    ? controller.close()
                                    : controller.open()
                                : null,
                            icon: const Icon(Icons.show_chart),
                            label: Text(
                              AppLocalizations.of(context)!.dawRangeFade,
                            ),
                          ),
                        ),
                        MenuAnchor(
                          menuChildren: [
                            MenuItemButton(
                              onPressed: _hasFxRange
                                  ? () => _setRangeMuted(true)
                                  : null,
                              leadingIcon: const Icon(Icons.volume_off),
                              child:
                                  Text(AppLocalizations.of(context)!.mixerMute),
                            ),
                            MenuItemButton(
                              onPressed: _hasFxRange
                                  ? () => _setRangeMuted(false)
                                  : null,
                              leadingIcon: const Icon(Icons.volume_up),
                              child:
                                  Text(AppLocalizations.of(context)!.dawUnmute),
                            ),
                          ],
                          builder: (context, controller, _) =>
                              OutlinedButton.icon(
                            onPressed: _hasFxRange
                                ? () => controller.isOpen
                                    ? controller.close()
                                    : controller.open()
                                : null,
                            icon: const Icon(Icons.volume_off),
                            label: Text(
                              AppLocalizations.of(context)!.dawRangeMute,
                            ),
                          ),
                        ),
                        // Destructive range edits: cut the marked segment out,
                        // or throw away everything around it.
                        MenuAnchor(
                          menuChildren: [
                            MenuItemButton(
                              onPressed:
                                  _hasFxRange ? _silenceMarkedRange : null,
                              leadingIcon: const Icon(Icons.content_cut),
                              child: Text(l10n.dawRangeSilence),
                            ),
                            MenuItemButton(
                              onPressed:
                                  _hasFxRange ? _cropToMarkedRange : null,
                              leadingIcon: const Icon(Icons.crop),
                              child: Text(l10n.dawRangeCrop),
                            ),
                            // D1. English labels, like the FX rack's: "ripple"
                            // is the term every DAW uses and the one a user
                            // searching for this behaviour will look for.
                            MenuItemButton(
                              onPressed:
                                  _hasFxRange ? _rippleDeleteMarkedRange : null,
                              leadingIcon: const Icon(Icons.compress),
                              child: Text(
                                AppLocalizations.of(context)!.dawRippleDelete,
                              ),
                            ),
                            MenuItemButton(
                              onPressed:
                                  _hasFxRange ? _rippleInsertMarkedRange : null,
                              leadingIcon: const Icon(Icons.expand),
                              child: Text(
                                AppLocalizations.of(context)!.dawRippleInsert,
                              ),
                            ),
                          ],
                          builder: (context, controller, _) =>
                              OutlinedButton.icon(
                            onPressed: _hasFxRange
                                ? () => controller.isOpen
                                    ? controller.close()
                                    : controller.open()
                                : null,
                            icon: const Icon(Icons.crop),
                            label: Text(l10n.dawRangeEdit),
                          ),
                        ),
                        // O14 — capture a mic take onto a new lane.
                        OutlinedButton.icon(
                          onPressed: _recording ? null : recordClip,
                          icon: Icon(
                            Icons.fiber_manual_record,
                            color: _recording ? scheme.error : null,
                          ),
                          label: Text(
                            _recording ? l10n.dawRecording : l10n.dawRecord,
                          ),
                        ),
                        // O12 — peak/RMS of what's sounding, live.
                        _levelMeter(l10n),
                        // O7 — build a tone/noise/silence clip from scratch.
                        OutlinedButton.icon(
                          onPressed: _generateClipDialog,
                          icon: const Icon(Icons.graphic_eq),
                          label: Text(l10n.dawGenerate),
                        ),
                        // O8 — timeline zoom.
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.zoom_out),
                              tooltip: l10n.dawZoomOut,
                              onPressed: _zoom <= _minZoom ? null : zoomOut,
                            ),
                            TextButton(
                              onPressed: zoomToFit,
                              child: Text(l10n.dawZoomFit),
                            ),
                            IconButton(
                              icon: const Icon(Icons.zoom_in),
                              tooltip: l10n.dawZoomIn,
                              onPressed: _zoom >= _maxZoom ? null : zoomIn,
                            ),
                          ],
                        ),
                        // Project tempo — defines the beat snap grid.
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove),
                              tooltip: l10n.dawTempoDown,
                              onPressed: () => setBpm(daw.bpm - 5),
                            ),
                            Text(l10n.dawBpm(daw.bpm.round())),
                            IconButton(
                              icon: const Icon(Icons.add),
                              tooltip: l10n.dawTempoUp,
                              onPressed: () => setBpm(daw.bpm + 5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Timeline (to-scale clips, draggable in time) --------------------------

  /// Timeline scale at 1x zoom. Everything that maps time↔pixels goes through
  /// [_pxPerSecond], so changing [_zoom] rescales the ruler, the clips, the
  /// beat grid, the range overlay and the drag maths together.
  static const double _basePxPerSecond = 80;
  static const double _minZoom =
      0.1; // ~8 px/s — a long arrangement at a glance
  static const double _maxZoom = 20; // ~1600 px/s — sample-level detail
  static const double _zoomStep = 1.5;

  double get _pxPerSecond => _basePxPerSecond * _zoom;
  static const double _laneHeight = 108;
  static const double _gutterWidth = 112;
  static const double _rulerHeight = 20;

  // The clip's start when a long-press drag begins (offsets are relative to it).
  double _dragOriginMs = 0;

  /// How many lanes up (−) or down (+) the in-flight drag currently sits. Shown
  /// on the dragged clip and committed on release.
  int _dragLaneDelta = 0;

  /// Where the last clip ends — the arrangement's length, which sets the lane
  /// width and what "zoom to fit" has to fit.
  double get _arrangementMs {
    var maxEndMs = 0.0;
    for (var i = 0; i < _daw.timeline.tracks.length; i++) {
      for (var j = 0; j < _daw.timeline.tracks[i].clips.length; j++) {
        final end = _daw.clipStartMs(i, j) + _daw.clipDurationMs(i, j);
        if (end > maxEndMs) maxEndMs = end;
      }
    }
    return maxEndMs;
  }

  Widget _timeline(DawService daw, ColorScheme scheme) {
    final laneWidth =
        math.max(320.0, _arrangementMs / 1000 * _pxPerSecond + 48);

    return SingleChildScrollView(
      controller: widget.initialRange == null ? null : _laneScroll,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fixed left gutter: a ruler-height spacer, then per-track name + mute.
          Column(
            children: [
              const SizedBox(height: _rulerHeight, width: _gutterWidth),
              for (var i = 0; i < daw.timeline.tracks.length; i++)
                _gutterHeader(daw, i, scheme),
            ],
          ),
          // Shared, horizontally-scrolling ruler + lanes (they scroll together).
          Expanded(
            child: SingleChildScrollView(
              controller: widget.initialRange == null ? null : _timeScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: laneWidth,
                child: Stack(
                  children: [
                    // Faint beat gridlines behind the lanes, when snapping.
                    if (daw.snapOn)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BeatGridPainter(
                            beatPx: daw.beatMs / 1000 * _pxPerSecond,
                            tempoMap: daw.tempoMap,
                            pxPerMs: _pxPerSecond / 1000,
                            color: scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    Column(
                      children: [
                        _ruler(laneWidth, scheme),
                        for (var i = 0; i < daw.timeline.tracks.length; i++)
                          SoundDropTarget(
                            key: ValueKey('daw-browser-lane-$i'),
                            onPreset: (chain) {
                              daw.setTrackEffects(i, chain);
                              if (_playing) play();
                            },
                            child: _lane(daw, i, scheme, laneWidth),
                          ),
                      ],
                    ),
                    if (_hasFxRange)
                      Positioned(
                        key: const Key('daw-marked-range'),
                        left: _rangeStartMs / 1000 * _pxPerSecond,
                        top: _rulerHeight,
                        width:
                            (_rangeEndMs - _rangeStartMs) / 1000 * _pxPerSecond,
                        bottom: 0,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.08),
                              border: Border.symmetric(
                                vertical: BorderSide(color: scheme.primary),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // The playhead: a thin line that sweeps across during play.
                    Positioned.fill(
                      child: ValueListenableBuilder<double>(
                        valueListenable: _positionMs,
                        builder: (context, ms, _) {
                          // Show while playing, or resting at a seek marker.
                          if (!_playing && ms <= 0) {
                            return const SizedBox.shrink();
                          }
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: ms / 1000 * _pxPerSecond,
                              ),
                              child: Container(width: 2, color: scheme.primary),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // A second-by-second time ruler aligned with the lanes below it.
  /// Seconds between ruler ticks. Zooming out must not produce a wall of
  /// unreadable labels, so the step grows until ticks are ≥60 px apart.
  int get _rulerStepSeconds {
    const steps = [1, 2, 5, 10, 15, 30, 60, 120, 300, 600];
    for (final s in steps) {
      if (s * _pxPerSecond >= 60) return s;
    }
    return steps.last;
  }

  Widget _ruler(double laneWidth, ColorScheme scheme) {
    final seconds = (laneWidth / _pxPerSecond).ceil();
    final step = _rulerStepSeconds;
    final markers = _daw.markers;
    return GestureDetector(
      // Click the ruler to move the playhead / play-start marker.
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => seekTo(d.localPosition.dx / _pxPerSecond * 1000),
      child: Container(
        width: laneWidth,
        height: _rulerHeight,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        // NB: no `clipBehavior:` here — the DAW's own `Clip` class shadows
        // Flutter's `Clip` enum in this file.
        child: Stack(
          children: [
            for (var s = 0; s <= seconds; s += step)
              Positioned(
                left: s * _pxPerSecond,
                top: 0,
                bottom: 0,
                child: Row(
                  children: [
                    Container(width: 1, color: scheme.outlineVariant),
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        '${s}s',
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // O13 — marker flags sit ON the ruler and take the tap themselves,
            // so hitting one opens its menu instead of moving the playhead.
            for (var i = 0; i < markers.length; i++)
              Positioned(
                left: markers[i].ms / 1000 * _pxPerSecond,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _markerMenu(i),
                  child: Tooltip(
                    message: markers[i].label.isEmpty
                        ? '${(markers[i].ms / 1000).toStringAsFixed(2)}s'
                        : markers[i].label,
                    child: Row(
                      children: [
                        Container(width: 2, color: scheme.tertiary),
                        if (markers[i].label.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            color: scheme.tertiaryContainer,
                            child: Text(
                              markers[i].label,
                              style: TextStyle(
                                fontSize: 10,
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gutterHeader(DawService daw, int i, ColorScheme scheme) {
    final track = daw.timeline.tracks[i];
    final selected = _selectedTracks.contains(i);
    final busIndex = track.busIndex;
    final busName = busIndex != null &&
            busIndex >= 0 &&
            busIndex < daw.timeline.buses.length
        ? daw.timeline.buses[busIndex].name
        : null;
    final sends = [
      for (final send in track.busSends.entries)
        if (send.value > 0 &&
            send.key >= 0 &&
            send.key < daw.timeline.buses.length)
          send,
    ];
    return SizedBox(
      width: _gutterWidth,
      height: _laneHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              IconButton(
                tooltip:
                    selected ? 'Deselect track for FX' : 'Select track for FX',
                icon: Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  size: 18,
                  color: selected ? scheme.primary : scheme.outline,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 24,
                  height: 24,
                ),
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() {
                    if (selected) {
                      _selectedTracks.remove(i);
                    } else {
                      _selectedTracks.add(i);
                    }
                  });
                },
              ),
              // A small badge when the lane has a voice — new clips adopt it.
              if (track.instrument != null)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child:
                      Icon(Icons.music_note, size: 12, color: scheme.primary),
                ),
              if (busName != null)
                Tooltip(
                  message: busName.isEmpty
                      ? AppLocalizations.of(context)!
                          .dawRoutedToBusN(busIndex! + 1)
                      : AppLocalizations.of(context)!.dawRoutedTo(busName),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Icon(
                      Icons.call_merge,
                      size: 12,
                      color: scheme.tertiary,
                    ),
                  ),
                ),
              if (sends.isNotEmpty)
                Tooltip(
                  message:
                      AppLocalizations.of(context)!.dawBusSends(sends.length),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Icon(
                      Icons.alt_route,
                      size: 12,
                      color: scheme.secondary,
                    ),
                  ),
                ),
              Expanded(
                child: InkWell(
                  onTap: () => _trackMenu(i),
                  child: Text(
                    track.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              InkWell(
                onTap: () => toggleTrackSolo(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    'S',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: track.soloed ? scheme.primary : scheme.outline,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => toggleTrackMute(i),
                child: Icon(
                  track.muted ? Icons.volume_off : Icons.volume_up,
                  size: 18,
                  color: track.muted ? scheme.error : null,
                ),
              ),
            ],
          ),
          // Per-track volume fader (0 – 150%).
          SliderTheme(
            data: const SliderThemeData(
              trackHeight: 2,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: track.gain.clamp(0.0, 1.5),
              max: 1.5,
              onChanged: (v) => setTrackGain(i, v),
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.mixerPan,
                style: const TextStyle(fontSize: 11),
              ),
              Expanded(
                child: Slider(
                  value: track.pan.clamp(-1.0, 1.0),
                  min: -1,
                  divisions: 40,
                  label: track.pan.toStringAsFixed(2),
                  onChanged: (v) {
                    _daw.setTrackPan(i, v);
                    if (_playing) play();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// WS-X2 — the kinds this timeline HOLDS, as clips, without converting.
  ///
  /// The Audio Editor is a container, not a mode: asking `ProjectBridge` to
  /// convert a score "to audio" correctly answers *unsupported* (a bounce is
  /// one-way), but that is the wrong question here — a score dropped on a lane
  /// becomes a `ScoreSource` clip and stays editable.
  static const Set<AppMode> kTimelineHolds = {
    AppMode.score,
    AppMode.tracker,
    AppMode.loop,
  };

  /// What dropping [payload] on this timeline would do — asked in three places
  /// (will-accept, the drag-over hint, the drop itself), so it is named once.
  DropDecision _dropDecision(MusicDragPayload payload) {
    // The timeline holds whole grooves, not arbitrary loop cell lists or
    // raw audio payloads. Validate direct hits before advertising a drop.
    final accepted = switch (payload.kind) {
      AppMode.score => payload.document is MultiPartScore,
      AppMode.tracker => payload.document is TrackerSong,
      AppMode.loop => payload.document is GrooveSpec,
      AppMode.tab => true, // the bridge validates and converts it
      AppMode.audio => false,
    };
    if (!accepted) {
      return const DropDecision(
        outcome: DropOutcome.unsupported,
        target: AppMode.audio,
        reason: 'This document cannot be placed on an audio lane.',
      );
    }
    return dropDecisionFor(
      payload,
      AppMode.audio,
      acceptsDirectly: kTimelineHolds,
    );
  }

  Widget _lane(DawService daw, int i, ColorScheme scheme, double laneWidth) {
    final clips = daw.timeline.tracks[i].clips;
    // WS-X2 — a lane is a drop target for music dragged from another surface.
    return DragTarget<MusicDragPayload>(
      onWillAcceptWithDetails: (details) => _dropDecision(details.data).canDrop,
      onAcceptWithDetails: (details) => _dropOnLane(details.data, i),
      builder: (context, candidate, rejected) => Container(
        width: laneWidth,
        height: _laneHeight,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          // Say what a release would do, while the finger is still down.
          color: candidate.isEmpty
              ? null
              : scheme.primaryContainer.withValues(alpha: 0.25),
        ),
        child: Stack(
          children: [
            for (var j = 0; j < clips.length; j++) _clipBox(daw, i, j, scheme),
            if (candidate.isNotEmpty && candidate.first != null)
              Positioned(
                left: 8,
                top: 6,
                child: Text(
                  dropSummary(_dropDecision(candidate.first!)),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Land a dragged document on lane [track], at the playhead.
  ///
  /// Confirms FIRST when the conversion costs something — the card's "show the
  /// loss report on drop" — and does nothing at all if the user declines. A
  /// drop that silently converted lossily would be the worst version of this.
  Future<void> _dropOnLane(MusicDragPayload payload, int track) async {
    final decision = _dropDecision(payload);
    if (!decision.canDrop || decision.document == null) return;

    if (decision.needsConfirmation) {
      final proceed = await confirmMusicDrop(
        context,
        decision.warnings,
        title: AppLocalizations.of(context)!.dawConversionLossy,
      );
      if (!proceed || !mounted) return;
    }
    _placeOnLane(decision, payload.credits, track);
  }

  @override
  Future<bool> debugDropOnLane(MusicDragPayload payload, int track) async =>
      _placeOnLane(_dropDecision(payload), payload.credits, track);

  bool _placeOnLane(DropDecision decision, ScoreCredits credits, int track) {
    final document = decision.document;
    if (!decision.canDrop || document == null) return false;
    final source = _sourceForDropped(document);
    if (source == null) return false;
    _daw.addClip(
      source,
      track: track,
      startMs: playheadMs,
      credits: credits.all.isEmpty ? null : credits,
    );
    return true;
  }

  /// The clip a dropped document becomes.
  ///
  /// ⚠️ Switches on the DOCUMENT's type, not on `payload.kind` — and that is not
  /// tidiness, it is required. Since a container may accept a kind it does not
  /// hold by CONVERTING it (a tab arrives as a `MultiPartScore`), the kind
  /// describes where the document came from, not what it now is. Keying on the
  /// kind meant a tab dropped here matched nothing and vanished silently: the
  /// same trap @loop-d1d4 documented for Loop Studio's target, reaching mine as
  /// soon as the protocol learned to convert into a held kind.
  ///
  /// Null for a document the timeline cannot hold — which the protocol should
  /// already have refused, so this is the belt to that braces.
  ClipSource? _sourceForDropped(Object document) => switch (document) {
        final MultiPartScore score => ScoreSource(score),
        final TrackerSong song => TrackerSource(song.snapshot()),
        final GrooveSpec spec => GrooveSource(spec),
        _ => null,
      };

  Widget _clipBox(DawService daw, int i, int j, ColorScheme scheme) {
    final clip = daw.timeline.tracks[i].clips[j];
    final frozen = daw.isClipFrozen(i, j);
    final startPx = daw.clipStartMs(i, j) / 1000 * _pxPerSecond;
    final widthPx =
        math.max(30.0, daw.clipDurationMs(i, j) / 1000 * _pxPerSecond);
    final bg = frozen ? scheme.secondaryContainer : scheme.primaryContainer;
    final fg = frozen ? scheme.onSecondaryContainer : scheme.onPrimaryContainer;
    final target = (track: i, index: j);
    final selected = _selectedClips.contains(target);
    final stereoPeaks = daw.clipStereoPeaks(
      i,
      j,
      buckets: math.max(8, widthPx ~/ 2),
    );
    final isStereo = clip.source is StereoSampleSource;

    return Positioned(
      left: startPx,
      top: 6,
      height: _laneHeight - 12,
      width: widthPx,
      child: GestureDetector(
        // Keyed by (track, index) so a test can find a clip and drive the
        // gesture below. It has no text and draws a waveform, so there was no
        // other handle on it — and the lane drag was therefore only ever
        // covered at the service level, never as the gesture a player makes.
        key: Key('daw-clip-$i-$j'),
        // Long-press then drag to reposition (a plain drag over the lane still
        // scrolls it); tap to open the inspector. Horizontal movement retimes
        // the clip live; VERTICAL movement moves it to another lane, but only
        // on release — re-parenting mid-drag would tear down the very gesture
        // that's driving it.
        onLongPressStart: (_) {
          _dragOriginMs = daw.clipStartMs(i, j);
          _dragLaneDelta = 0;
        },
        onLongPressMoveUpdate: (d) {
          moveClip(
            i,
            j,
            _dragOriginMs + d.localOffsetFromOrigin.dx / _pxPerSecond * 1000,
          );
          final delta = (d.localOffsetFromOrigin.dy / _laneHeight).round();
          if (delta != _dragLaneDelta) setState(() => _dragLaneDelta = delta);
        },
        onLongPressEnd: (_) {
          final delta = _dragLaneDelta;
          setState(() => _dragLaneDelta = 0);
          if (delta == 0) return;
          final target = (i + delta).clamp(0, daw.timeline.tracks.length - 1);
          if (target != i) moveClipToTrack(i, j, target);
        },
        onLongPressCancel: () {
          if (_dragLaneDelta != 0) setState(() => _dragLaneDelta = 0);
        },
        onTap: () => _openClipInspector(i, j),
        child: Stack(
          // The body must FILL, not size itself: as a bare non-positioned child
          // it collapsed to zero height and the waveform painter's clamp went
          // min > max. The Stack's own size comes from the lane's Positioned.
          fit: StackFit.expand,
          children: [
            _clipBody(
              daw,
              i,
              j,
              scheme,
              clip,
              frozen,
              bg,
              fg,
              selected,
              stereoPeaks,
              isStereo,
              widthPx,
              target,
            ),
            // WS-A1 — the edge handles, drawn OVER the body so they take the
            // gesture first. Only offered on a clip wide enough to hold them:
            // below that they would cover the clip itself, and the inspector
            // is still the way in.
            if (widthPx >= _kHandleMinClipPx) ...[
              _trimHandle(daw, i, j, scheme, leading: true),
              _trimHandle(daw, i, j, scheme, leading: false),
              _fadeHandle(daw, i, j, scheme, leading: true),
              _fadeHandle(daw, i, j, scheme, leading: false),
            ],
          ],
        ),
      ),
    );
  }

  /// WS-A1 — how wide a clip must be before edge handles are worth offering.
  /// Narrower than this they would cover the clip they are meant to edit.
  static const double _kHandleMinClipPx = 64;

  /// Handle hit width. Generous enough for a finger without eating the clip.
  static const double _kHandleWidth = 18;

  /// Drag an edge to trim. Sits on the LOWER part of the clip so the fade
  /// handles have the corners — two gestures on one edge need two places.
  Widget _trimHandle(
    DawService daw,
    int i,
    int j,
    ColorScheme scheme, {
    required bool leading,
  }) {
    return Positioned(
      // Keyed so a gesture test can aim at the affordance itself rather than
      // guess its coordinates from the clip's label.
      key: ValueKey('trim-$i-$j-${leading ? 'in' : 'out'}'),
      left: leading ? 0 : null,
      right: leading ? null : 0,
      top: _kHandleWidth,
      bottom: 0,
      width: _kHandleWidth,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        child: GestureDetector(
          // A PLAIN horizontal drag, deliberately: the clip's move gesture is
          // long-press precisely so a plain drag scrolls the lane, and that
          // still holds everywhere except these narrow strips. Handing the
          // whole clip a plain-drag handler is what would break scrolling.
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => daw.trimClipEdge(
            i,
            j,
            leading: leading,
            deltaMs: d.delta.dx / _pxPerSecond * 1000,
          ),
          // End the coalesced run so the NEXT drag is its own undo entry.
          onHorizontalDragEnd: (_) => daw.endCoalescedEdit(),
          onHorizontalDragCancel: daw.endCoalescedEdit,
          child: Align(
            alignment: leading ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: 3,
              margin: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: scheme.onPrimaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Drag a top corner to set that side's fade. Shown filled once there IS a
  /// fade, so the clip says what it is doing without opening the inspector.
  Widget _fadeHandle(
    DawService daw,
    int i,
    int j,
    ColorScheme scheme, {
    required bool leading,
  }) {
    final clip = daw.timeline.tracks[i].clips[j];
    final fadeMs = leading ? clip.fadeInMs : clip.fadeOutMs;
    return Positioned(
      key: ValueKey('fade-$i-$j-${leading ? 'in' : 'out'}'),
      left: leading ? 0 : null,
      right: leading ? null : 0,
      top: 0,
      height: _kHandleWidth,
      width: _kHandleWidth,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) {
            // Dragging INWARD lengthens the fade on both sides, so the gesture
            // means the same thing at each end rather than being mirrored.
            final deltaMs =
                (leading ? d.delta.dx : -d.delta.dx) / _pxPerSecond * 1000;
            final next = math.max(0.0, fadeMs + deltaMs);
            daw.setClipFades(
              i,
              j,
              fadeInMs: leading ? next : null,
              fadeOutMs: leading ? null : next,
            );
          },
          onHorizontalDragEnd: (_) => daw.endCoalescedEdit(),
          onHorizontalDragCancel: daw.endCoalescedEdit,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              decoration: BoxDecoration(
                color: fadeMs > 0
                    ? scheme.tertiary.withValues(alpha: 0.85)
                    : scheme.onPrimaryContainer.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The clip's own visuals, split out so the handles can sit above them.
  Widget _clipBody(
    DawService daw,
    int i,
    int j,
    ColorScheme scheme,
    Clip clip,
    bool frozen,
    Color bg,
    Color fg,
    bool selected,
    ({List<double> left, List<double> right}) stereoPeaks,
    bool isStereo,
    double widthPx,
    ({int track, int index}) target,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        // While a drag is heading for another lane, say so on the clip —
        // otherwise the move only becomes visible after the drop.
        border: Border.all(
          color: _dragLaneDelta != 0
              ? scheme.tertiary
              : (selected ? scheme.primary : scheme.outline),
          width: _dragLaneDelta != 0 || selected ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            // The clip's audio shape, filling the box behind the label.
            Positioned.fill(
              child: CustomPaint(
                painter: _ClipWaveformPainter(
                  stereoPeaks.left,
                  fg.withValues(alpha: 0.35),
                  rightPeaks: isStereo ? stereoPeaks.right : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 28, right: 2),
              child: Row(
                children: [
                  if (frozen && widthPx >= 68)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(Icons.lock, size: 14, color: fg),
                    ),
                  // A music clip stays linked to the notation editors: open
                  // it in Score/Tab and "Send to Audio Editor" updates it in
                  // place. The badge makes that round-trip discoverable.
                  if (!frozen && daw.isScoreClip(i, j) && widthPx >= 68)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(Icons.link, size: 14, color: fg),
                    ),
                  if (widthPx >= 36)
                    Expanded(
                      child: Text(
                        _clipKind(clip),
                        overflow: TextOverflow.clip,
                        softWrap: false,
                        style: TextStyle(color: fg),
                      ),
                    ),
                  if (widthPx >= 50)
                    InkWell(
                      onTap: () => removeClip(i, j),
                      child: Icon(Icons.close, size: 16, color: fg),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              child: IconButton(
                tooltip:
                    selected ? 'Deselect clip for FX' : 'Select clip for FX',
                icon: Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  size: 18,
                  color: fg,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 26,
                  height: 26,
                ),
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() {
                    if (selected) {
                      _selectedClips.remove(target);
                    } else {
                      _selectedClips.add(target);
                    }
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Faint vertical lines marking the beat grid clips snap to.
///
/// Takes the TEMPO MAP rather than a single spacing (D6): once the tempo can
/// change, "a line every N pixels" is not the grid any more, and a painter that
/// only knows one number cannot draw the right thing. The constant-tempo case
/// still walks a fixed step, because that is the overwhelming majority and the
/// map's own fast path.
class _BeatGridPainter extends CustomPainter {
  _BeatGridPainter({
    required this.beatPx,
    required this.color,
    this.tempoMap,
    this.pxPerMs,
  });

  /// Spacing at the opening tempo — used when the tempo never changes.
  final double beatPx;
  final Color color;

  /// The project tempo over time. Null (or constant) keeps the fixed step.
  final TempoMap? tempoMap;

  /// Pixels per millisecond, needed to place a beat that is not on a fixed
  /// step. Null falls back to the fixed step.
  final double? pxPerMs;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final map = tempoMap;
    final scale = pxPerMs;

    if (map != null && !map.isConstant && scale != null && scale > 0) {
      // Ask the map where the beats actually are.
      for (final ms in map.beatTimes(size.width / scale)) {
        final x = ms * scale;
        if (x <= 0 || x >= size.width) continue;
        canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), paint);
      }
      return;
    }

    if (beatPx < 4) return; // too dense to be useful
    for (var x = beatPx; x < size.width; x += beatPx) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_BeatGridPainter old) =>
      old.beatPx != beatPx ||
      old.color != color ||
      old.pxPerMs != pxPerMs ||
      !identical(old.tempoMap, tempoMap);
}

/// Draws a clip's downsampled [peaks] (0..1) as a centre-line waveform that
/// fills the clip box. Repaints only when the peak list identity changes.
class _ClipWaveformPainter extends CustomPainter {
  _ClipWaveformPainter(this.peaks, this.color, {this.rightPeaks});
  final List<double> peaks;
  final Color color;
  final List<double>? rightPeaks;

  @override
  void paint(Canvas canvas, Size size) {
    if (peaks.isEmpty) return;
    final paint = Paint()..color = color;
    void drawLane(List<double> lane, double center, double laneHeight) {
      final dx = size.width / lane.length;
      for (var i = 0; i < lane.length; i++) {
        final h = (lane[i] * laneHeight).clamp(1.0, laneHeight);
        canvas.drawRect(
          Rect.fromLTWH(
            i * dx,
            center - h / 2,
            dx <= 1 ? 1 : dx - 0.5,
            h,
          ),
          paint,
        );
      }
    }

    final right = rightPeaks;
    if (right == null) {
      drawLane(peaks, size.height / 2, size.height);
    } else {
      drawLane(peaks, size.height / 4, size.height / 2);
      drawLane(right, size.height * 3 / 4, size.height / 2);
    }
  }

  @override
  bool shouldRepaint(_ClipWaveformPainter old) =>
      !identical(old.peaks, peaks) ||
      !identical(old.rightPeaks, rightPeaks) ||
      old.color != color;
}

/// How a picked score should arrive on the timeline.
class _MusicInsertOptions {
  const _MusicInsertOptions({
    required this.quarterMs,
    required this.instrument,
    required this.freeze,
  });

  /// The tempo the score plays at, as milliseconds per quarter note — the unit
  /// [ScoreSource] already speaks, so nothing has to convert on the way in.
  final int quarterMs;

  /// The voice the notes sound through; null = the default synth timbre.
  final TrackerInstrument? instrument;

  /// Render it down to fixed audio on arrival (a frozen clip) rather than
  /// leaving it as live notation.
  final bool freeze;
}

/// Asks how to bring a picked score in: as editable notation, or rendered.
///
/// Deliberately a THIN sheet with a sensible default rather than a wizard.
/// Notation with the default voice is the right answer most of the time and is
/// one tap away; the tempo and voice controls are there for the case where the
/// user already knows what they want, so they do not have to insert-then-fix.
class _MusicInsertSheet extends StatefulWidget {
  const _MusicInsertSheet({required this.pickInstrument});

  final Future<TrackerInstrument?> Function() pickInstrument;

  @override
  State<_MusicInsertSheet> createState() => _MusicInsertSheetState();
}

class _MusicInsertSheetState extends State<_MusicInsertSheet> {
  /// 120 bpm — `ScoreSource`'s own default, so leaving this alone reproduces
  /// exactly the previous behaviour.
  int _bpm = 120;
  TrackerInstrument? _instrument;
  bool _freeze = false;

  int get _quarterMs => (60000 / _bpm).round();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.library_music_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.dawInsertMusicTitle,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: Text(l10n.dawInsertMusicSymbolic),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.graphic_eq, size: 18),
                  label: Text(l10n.dawInsertMusicRendered),
                ),
              ],
              selected: {_freeze},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _freeze = v.first),
            ),
            const SizedBox(height: 4),
            Text(
              _freeze
                  ? l10n.dawInsertMusicRenderedHint
                  : l10n.dawInsertMusicSymbolicHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const Divider(height: 24),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.music_note),
              title: Text(l10n.dawInstrument),
              subtitle: Text(
                _instrument?.id ?? l10n.dawInstrumentDefault,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final inst = await widget.pickInstrument();
                if (inst != null && mounted) {
                  setState(() => _instrument = inst);
                }
              },
            ),
            Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    l10n.dawInsertMusicTempo,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: _bpm.toDouble(),
                    min: 40,
                    max: 208,
                    divisions: 168,
                    label: '$_bpm',
                    onChanged: (v) => setState(() => _bpm = v.round()),
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text('$_bpm', textAlign: TextAlign.end),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(
                _MusicInsertOptions(
                  quarterMs: _quarterMs,
                  instrument: _instrument,
                  freeze: _freeze,
                ),
              ),
              icon: const Icon(Icons.add),
              label: Text(l10n.dawInsertMusicConfirm),
            ),
          ],
        ),
      ),
    );
  }
}
