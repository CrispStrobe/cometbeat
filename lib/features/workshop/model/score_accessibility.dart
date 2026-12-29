import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show MusicElement, NoteElement, Pitch, RestElement, Step;

/// Describes written notes and rests in the score browser's language.
String describeScoreElement(AppLocalizations l10n, MusicElement element) {
  final base = element.duration.base.name;
  final undotted = switch (element) {
    RestElement() => l10n.workshopSpokenRestValue(base),
    NoteElement() => l10n.workshopSpokenNoteValue(base),
  };
  final dots = element.duration.dots;
  final duration =
      dots == 0 ? undotted : l10n.workshopSpokenDots(dots, undotted);
  if (element is! NoteElement || element.pitches.isEmpty) return duration;
  final pitches = element.pitches.map((p) => _spokenPitch(l10n, p)).join(', ');
  return element.pitches.length == 1
      ? l10n.workshopSpokenNote(pitches, duration)
      : l10n.workshopSpokenChord(pitches, duration);
}

String _spokenPitch(AppLocalizations l10n, Pitch pitch) {
  final german = l10n.localeName.startsWith('de');
  if (german && pitch.step == Step.b && pitch.alter == -1) {
    return l10n.workshopSpokenPitch('B', 'natural', pitch.octave);
  }
  final step =
      german && pitch.step == Step.b ? 'H' : pitch.step.name.toUpperCase();
  final accidental = pitch.microtone?.name ??
      switch (pitch.alter) {
        -2 => 'doubleFlat',
        -1 => 'flat',
        1 => 'sharp',
        2 => 'doubleSharp',
        _ => 'natural',
      };
  return l10n.workshopSpokenPitch(step, accidental, pitch.octave);
}
