// lib/features/games/cello/tuner_screen.dart
//
// Live cello/chromatic tuner: open the mic, detect the pitch you play/sing, and
// show how many cents sharp or flat you are — the whole chain (mic → PCM →
// detector → intonation meter). Grew out of the play-along capture spike; now a
// real, localized tuner tile in the cello corner.

import 'dart:async';

import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/tuner.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/cello/tuner_session.dart';
import 'package:comet_beat/features/games/note_reading/note_names.dart';
import 'package:comet_beat/features/games/widgets/game_app_bar.dart';
import 'package:comet_beat/features/games/widgets/practice_input_button.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/tutorial/app_guides.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart' show Tuning;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

export 'package:comet_beat/core/audio/tuner.dart' show TunerInstrument;

class TunerScreen extends StatefulWidget {
  const TunerScreen({super.key, this.createSession}) : tab = null;

  const TunerScreen.forTab({super.key, required this.tab, this.createSession});

  /// A Tab Workshop visit is tied to the active track, even for custom tunings.
  final ({String name, Tuning tuning, int capo})? tab;

  /// Each screen owns its session and disposes it on leaving the tuner.
  final TunerSession Function()? createSession;

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> with WidgetsBindingObserver {
  late final TunerSession _session;

  @override
  void initState() {
    super.initState();
    _session = widget.createSession?.call() ?? TunerSession();
    _session.addListener(_refresh);
    WidgetsBinding.instance.addObserver(this);
  }

  void _refresh() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      unawaited(_session.stop());
    }
  }

  TunerInstrument _instrument = TunerInstrument.chromatic;
  int? _selectedString;
  bool _withCapo = false;

  Future<void> _calibrate() async {
    final settings = context.read<SettingsService>();
    final l = AppLocalizations.of(context)!;
    var hz = settings.tunerA4;
    var tolerance = settings.tunerTolerance;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: Text(l.tunerReference),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'A4 = $hz Hz',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Slider(
                  min: TunerMeter.minA4.toDouble(),
                  max: TunerMeter.maxA4.toDouble(),
                  divisions: TunerMeter.maxA4 - TunerMeter.minA4,
                  value: hz.toDouble(),
                  label: '$hz Hz',
                  semanticFormatterCallback: (v) => '${v.round()} Hz',
                  onChanged: (v) => update(() => hz = v.round()),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final preset in [415, 440, 442])
                      ChoiceChip(
                        label: Text('$preset Hz'),
                        selected: hz == preset,
                        onSelected: (_) => update(() => hz = preset),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(l.tunerTolerance),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final value in TunerMeter.tolerances)
                      ChoiceChip(
                        label: Text(l.tunerCents('±$value')),
                        selected: tolerance == value,
                        onSelected: (_) => update(() => tolerance = value),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      ),
    );
    if (save == true && mounted) {
      await settings.setTunerCalibration(hz, tolerance);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_refresh);
    _session.dispose();
    super.dispose();
  }

  String _instrumentName(AppLocalizations l, TunerInstrument i) => switch (i) {
        TunerInstrument.chromatic => l.tunerInstrumentChromatic,
        TunerInstrument.cello => l.tunerInstrumentCello,
        TunerInstrument.guitar => l.tunerInstrumentGuitar,
        TunerInstrument.violin => l.tunerInstrumentViolin,
        TunerInstrument.viola => l.workshopInstrumentViola,
        TunerInstrument.ukulele => l.highwayInstrumentUkulele,
        TunerInstrument.mandolin => l.tunerMandolin,
        TunerInstrument.banjo => 'Banjo (Open G)',
        TunerInstrument.dropD ||
        TunerInstrument.dadgad ||
        TunerInstrument.openG =>
          '${l.tunerInstrumentGuitar} · ${i.tuning!.name}',
      };

  String _errorText(AppLocalizations l, PitchCaptureException e) =>
      switch (e.reason) {
        PitchCaptureError.permissionDenied => l.micPermissionDenied,
        PitchCaptureError.inputUnavailable => l.micInputUnavailable,
        PitchCaptureError.interrupted => l.micInterrupted,
        PitchCaptureError.unsupported => l.micUnsupported,
        _ => l.micStartFailed(e.detail ?? e.reason.name),
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context)!;
    final settings = context.watch<SettingsService>();
    final hz = settings.tunerA4;
    final tolerance = settings.tunerTolerance;
    final tab = widget.tab;
    final strings = tab == null
        ? _instrument.strings
        : tunerStrings(tab.tuning, capo: _withCapo ? tab.capo : 0);
    final unavailable = {
      for (final midi in strings)
        if (!_session.canMeasure(hz, midi)) midi,
    };
    final index = _selectedString;
    final targetMidi = index == null ||
            index >= strings.length ||
            unavailable.contains(strings[index])
        ? null
        : strings[index];
    _session.configure(
      a4: hz,
      target: targetMidi,
      soundOn: settings.soundOn,
    );
    final canEdit = !_session.busy && !_session.playing;
    final active = _session.listening || _session.playing;
    final refName = spelledMidiName(context, targetMidi ?? 69);
    final refHz = referenceHz(hz, target: targetMidi).toStringAsFixed(1);
    final measurement = _session.meter.measure(hz, target: targetMidi);
    final displayCents = measurement?.cents;
    final inTune = displayCents != null && displayCents.abs() <= tolerance;
    final labelMidi =
        targetMidi ?? (_session.playing ? 69 : measurement?.nearest);

    return Scaffold(
      appBar: GameAppBar(
        title: l.gameTuner,
        tutorial: tunerGuide,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: l.tunerReference,
            onPressed: canEdit ? _calibrate : null,
          ),
          if (tab == null)
            PopupMenuButton<TunerInstrument>(
              icon: const Icon(Icons.music_note),
              tooltip: l.tunerInstrument,
              enabled: canEdit,
              initialValue: _instrument,
              onSelected: (i) => setState(() {
                _instrument = i;
                _selectedString = null;
              }),
              itemBuilder: (context) => [
                for (final i in TunerInstrument.values)
                  PopupMenuItem(value: i, child: Text(_instrumentName(l, i))),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextButton(
              onPressed: canEdit ? _calibrate : null,
              child: Text('A4 = $hz Hz  ·  ${l.tunerCents('±$tolerance')}'),
            ),
            Semantics(
              liveRegion: _session.listening,
              child: Text(
                labelMidi != null ? spelledMidiName(context, labelMidi) : '—',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: inTune ? Colors.green : scheme.onSurface,
                    ),
              ),
            ),
            Text(
              _session.playing
                  ? '${l.tunerTone} · $refHz Hz'
                  : measurement != null
                      ? '${_session.meter.frequency!.toStringAsFixed(1)} Hz'
                      : (targetMidi != null
                          ? l.tunerTuneString(
                              spelledMidiName(context, targetMidi),
                            )
                          : l.tunerPrompt),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 84,
              child: CustomPaint(
                painter: _CentsMeterPainter(
                  cents: displayCents,
                  tolerance: tolerance,
                  color: scheme.primary,
                  trackColor: scheme.surfaceContainerHighest,
                  inTuneColor: Colors.green,
                  labelColor: scheme.onSurfaceVariant,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              inTune
                  ? l.tunerStringInTune
                  : (displayCents != null
                      ? l.tunerCents(
                          '${displayCents >= 0 ? '+' : ''}${displayCents.toStringAsFixed(0)}',
                        )
                      : ' '),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: inTune ? Colors.green : scheme.onSurface,
                  ),
            ),
            const SizedBox(height: 24),
            if (tab != null) ...[
              Text(
                [tab.name, if (tab.tuning.name != null) tab.tuning.name!]
                    .join(' · '),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (tab.capo > 0)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    for (final useCapo in [false, true])
                      ChoiceChip(
                        label: Text(
                          useCapo
                              ? '${l.tabCapo} ${tab.capo}'
                              : l.tunerOpenStrings,
                        ),
                        selected: _withCapo == useCapo,
                        onSelected: canEdit
                            ? (selected) {
                                if (!selected) return;
                                setState(() {
                                  _withCapo = useCapo;
                                  _selectedString = null;
                                });
                              }
                            : null,
                      ),
                  ],
                ),
            ],
            if (strings.isNotEmpty)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final (i, midi) in strings.indexed)
                    ChoiceChip(
                      label: Text(spelledMidiName(context, midi)),
                      selected: targetMidi != null && index == i,
                      // A played string that isn't the target still lights up
                      // faintly so you can see what the tuner hears.
                      backgroundColor:
                          targetMidi == null && measurement?.nearest == midi
                              ? scheme.primaryContainer
                              : null,
                      onSelected: !canEdit || unavailable.contains(midi)
                          ? null
                          : (sel) => setState(() {
                                _selectedString = sel ? i : null;
                              }),
                    ),
                ],
              ),
            if (unavailable.isNotEmpty)
              Text(
                l.tunerOutOfRange,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (strings.isNotEmpty &&
                targetMidi == null &&
                strings.any((midi) => !unavailable.contains(midi)))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l.tunerPickString,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            const SizedBox(height: 20),
            if (_session.error != null || _session.playbackFailed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _session.playbackFailed
                      ? l.tunerPlaybackFailed
                      : _errorText(l, _session.error!),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.error),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: active
                      ? _session.stop
                      : _session.busy
                          ? null
                          : () => _session.start(input: settings.practiceInput),
                  icon: Icon(active ? Icons.stop : Icons.mic),
                  label: Text(active ? l.micStop : l.micStart),
                ),
                OutlinedButton.icon(
                  onPressed: canEdit && settings.soundOn
                      ? _session.playReference
                      : null,
                  icon: Icon(
                    settings.soundOn ? Icons.volume_up : Icons.volume_off,
                  ),
                  label: Text('${l.tunerTone} · $refName'),
                ),
                PracticeInputButton(
                  enabled: canEdit && !active,
                  listInputs: _session.listInputs,
                ),
              ],
            ),
            if (_session.history.frames.isNotEmpty) ...[
              const SizedBox(height: 20),
              _HistoryView(history: _session.history, tolerance: tolerance),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// A horizontal −50..+50 cent meter with a moving needle and a green centre
/// zone. Null [cents] parks the needle at centre and dims it.
class _CentsMeterPainter extends CustomPainter {
  _CentsMeterPainter({
    required this.cents,
    required this.tolerance,
    required this.color,
    required this.trackColor,
    required this.inTuneColor,
    required this.labelColor,
  });

  final double? cents;
  final int tolerance;
  final Color color;
  final Color trackColor;
  final Color inTuneColor;
  final Color labelColor;

  static const double _range = 50; // cents shown left/right of centre

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final track = Paint()
      ..color = trackColor
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), track);

    // The band and the needle share the same threshold.
    final centre = size.width / 2;
    final zoneHalf = size.width * (tolerance / (2 * _range));
    final zone = Paint()..color = inTuneColor.withValues(alpha: 0.25);
    canvas.drawRect(
      Rect.fromLTRB(centre - zoneHalf, midY - 20, centre + zoneHalf, midY + 20),
      zone,
    );

    // Tick marks at -50 -25 0 +25 +50.
    final tick = Paint()
      ..color = labelColor
      ..strokeWidth = 1.5;
    for (final c in [-50, -25, 0, 25, 50]) {
      final x = centre + size.width * (c / (2 * _range));
      final h = c == 0 ? 22.0 : 12.0;
      canvas.drawLine(Offset(x, midY - h), Offset(x, midY + h), tick);
    }

    if (cents == null) return;

    final clamped = cents!.clamp(-_range, _range);
    final needleX = centre + size.width * (clamped / (2 * _range));
    final onTune = cents!.abs() <= tolerance;
    final needle = Paint()
      ..color = onTune ? inTuneColor : color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(needleX, midY - 34),
      Offset(needleX, midY + 34),
      needle,
    );
    canvas.drawCircle(Offset(needleX, midY), 7, needle);
  }

  @override
  bool shouldRepaint(_CentsMeterPainter old) =>
      old.cents != cents ||
      old.tolerance != tolerance ||
      old.trackColor != trackColor ||
      old.color != color ||
      old.inTuneColor != inTuneColor;
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.history, required this.tolerance});

  final TunerHistory history;
  final int tolerance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final percent = history.inTunePercent(tolerance);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(l.tunerHistory, style: theme.textTheme.labelLarge),
            if (percent != null)
              Text(
                '${l.tunerInTuneShare} $percent%',
                style: theme.textTheme.labelMedium,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            SizedBox(
              height: 100,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final mark in ['+50¢', '0', '−50¢'])
                    Text(mark, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: RepaintBoundary(
                child: CustomPaint(
                  size: const Size(double.infinity, 84),
                  painter: _HistoryPainter(
                    history,
                    tolerance,
                    theme.colorScheme,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryPainter extends CustomPainter {
  _HistoryPainter(this.history, this.tolerance, this.colors)
      : revision = history.revision;

  final TunerHistory history;
  final int revision;
  final int tolerance;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final halfBand = size.height * tolerance / 100;
    final grid = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainer,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, middle - halfBand, size.width, middle + halfBand),
      Paint()..color = Colors.green.withValues(alpha: 0.22),
    );
    for (var second = 1; second < TunerHistory.seconds; second++) {
      final x = size.width * second / TunerHistory.seconds;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    canvas.drawLine(Offset(0, middle), Offset(size.width, middle), grid);
    final ink = Paint()
      ..color = colors.primary
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var index = history.capacity - history.frames.length;
    Offset? previous;
    int? nearest;
    for (final frame in history.frames) {
      final x = size.width * (++index / history.capacity);
      if (frame == null || frame.cents.abs() > 50) {
        previous = null;
        continue;
      }
      final point = Offset(x, middle - size.height * frame.cents / 100);
      // A chromatic snap can jump straight from +49 to −49 cents.
      // Do not draw a crossing of the green band at that boundary.
      if (previous != null && nearest == frame.nearest) {
        canvas.drawLine(previous, point, ink);
      } else {
        canvas.drawCircle(point, 1.5, ink);
      }
      previous = point;
      nearest = frame.nearest;
    }
  }

  @override
  bool shouldRepaint(_HistoryPainter old) =>
      revision != old.revision ||
      history != old.history ||
      tolerance != old.tolerance ||
      colors != old.colors;
}
