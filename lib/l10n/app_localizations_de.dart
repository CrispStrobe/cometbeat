// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get workshopPlayingState => 'Spielweise';

  @override
  String get workshopPizzicato => 'pizz.';

  @override
  String get workshopArco => 'arco';

  @override
  String get workshopBowing => 'Bogenführung';

  @override
  String get workshopBowDown => 'Abstrich';

  @override
  String get workshopBowUp => 'Aufstrich';

  @override
  String get workshopBowAuto => 'Automatisch';

  @override
  String workshopPlayBelowRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Noten unter dem Tonumfang',
      one: '1 Note unter dem Tonumfang',
    );
    return '$_temp0';
  }

  @override
  String workshopPlayAboveRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Noten über dem Tonumfang',
      one: '1 Note über dem Tonumfang',
    );
    return '$_temp0';
  }

  @override
  String workshopPlayOutOfReach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Noten über diesem Niveau',
      one: '1 Note über diesem Niveau',
    );
    return '$_temp0';
  }

  @override
  String get tabAddFingerings => 'Fingersatz einfügen';

  @override
  String get workshopFingeringsGuitar => 'Einfügen — Gitarre';

  @override
  String get workshopInstrumentViolin => 'Violine';

  @override
  String get workshopInstrumentViola => 'Bratsche';

  @override
  String get workshopInstrumentCello => 'Violoncello';

  @override
  String get workshopInstrumentDoubleBass => 'Kontrabass';

  @override
  String get workshopInstrumentBlank => 'Leere Stimme';

  @override
  String get workshopEditFingerings => 'Fingersatz bearbeiten';

  @override
  String get workshopReviewFingerings => 'Fingersatz prüfen';

  @override
  String get workshopCurrentFingering => 'Bisher';

  @override
  String get workshopFingeringHint =>
      'Wähle die zu ändernden Noten aus. Noten mit Fingersatz sind zunächst abgewählt.';

  @override
  String get workshopStringNumbers => 'Saitennummern';

  @override
  String get workshopApplyFingerings => 'Übernehmen';

  @override
  String get workshopClearFingerings => 'Löschen';

  @override
  String get workshopNoFingerings => 'Keine passenden Noten in dieser Stimme.';

  @override
  String get workshopFingeringsStale =>
      'Die Partitur wurde geändert. Prüfe den Fingersatz erneut.';

  @override
  String get workshopPartFingerings => 'Fingersatzvorschläge';

  @override
  String get workshopFingeringsFirst => 'Einfügen — 1. Lage';

  @override
  String get workshopFingeringsNeck => 'Einfügen — Lagen 1–4';

  @override
  String get workshopFingeringsAdvanced => 'Einfügen — ganzer Hals + Daumen';

  @override
  String celloPositionRaised(int n) {
    return '$n. Lage erhöht';
  }

  @override
  String get appTitle => 'CometBeat';

  @override
  String get homeTagline => 'Entdecke das Universum der Musik!';

  @override
  String get moduleNoteValues => 'Notenwerte';

  @override
  String get moduleNoteValuesSubtitle =>
      'Ganze, halbe, Viertel — wie lange klingt eine Note?';

  @override
  String get moduleNoteReading => 'Noten lesen';

  @override
  String get moduleNoteReadingSubtitle =>
      'Violin- und Bassschlüssel — welche Note ist das?';

  @override
  String get moduleMeasures => 'Takte';

  @override
  String get moduleMeasuresSubtitle => 'Fülle den Takt, bis alles aufgeht';

  @override
  String get moduleScales => 'Tonleitern';

  @override
  String get moduleScalesSubtitle => 'Dur und Moll, Schritt für Schritt';

  @override
  String get moduleChords => 'Akkorde & Intervalle';

  @override
  String get moduleChordsSubtitle => 'Baue Dreiklänge und trainiere dein Gehör';

  @override
  String get moduleHarmony => 'Harmonik';

  @override
  String get moduleHarmonySubtitle => 'Tonika, Subdominante, Dominante';

  @override
  String get comingSoon => 'Kommt bald!';

  @override
  String get locked => 'Gesperrt';

  @override
  String get advancedGameHint =>
      'Für Fortgeschrittene! Hol dir zuerst 2 Sterne in den anderen Cello-Ecke-Spielen.';

  @override
  String unlockHintProgress(String module, int have, int need) {
    return 'Spiele $module weiter, um das freizuschalten — $have von $need geschafft!';
  }

  @override
  String unlockHint(String module) {
    return 'Spiele zuerst $module, um das freizuschalten!';
  }

  @override
  String get reviewTitle => 'Wiederholen';

  @override
  String dueForReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben zum Wiederholen',
      one: '1 Aufgabe zum Wiederholen',
      zero: 'Nichts zu wiederholen',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get progressTitle => 'Fortschritt';

  @override
  String get karteikastenTitle => 'Karteikasten';

  @override
  String get trickyNotesTitle => 'Deine kniffligen Stellen';

  @override
  String get trickyNotesHint =>
      'Was du am häufigsten verpasst — Lesen, Rhythmus, Akkorde und mehr. Die Wiederholung übt das zuerst.';

  @override
  String trickyMissed(int count) {
    return '$count× verpasst';
  }

  @override
  String get moduleProgressTitle => 'Module';

  @override
  String get boxNew => 'Neu';

  @override
  String get boxMastered => 'Gemeistert';

  @override
  String masteredOfTracked(int mastered, int tracked) {
    return '$mastered von $tracked gemeistert';
  }

  @override
  String get languageLabel => 'Sprache';

  @override
  String get systemDefault => 'Systemstandard';

  @override
  String get workshopTitle => 'Werkstatt';

  @override
  String get workshopComposeTitle => 'Kompositions-Werkstatt';

  @override
  String get workshopTimeSignature => 'Takt';

  @override
  String get workshopHint =>
      'Wähle einen Notenwert und tippe ins System, um deine Melodie zu schreiben.';

  @override
  String get workshopEditHint =>
      'Tippe ins System, um die Note zu verschieben, oder lösche sie.';

  @override
  String get workshopDelete => 'Löschen';

  @override
  String get workshopRest => 'Pause';

  @override
  String get workshopRestLength => 'Pausenlänge';

  @override
  String get workshopRedo => 'Wiederherstellen';

  @override
  String get workshopDot => 'Punktiert';

  @override
  String get workshopAccidental => 'Vorzeichen';

  @override
  String get workshopKey => 'Tonart';

  @override
  String get workshopSelectPrev => 'Vorherige auswählen';

  @override
  String get workshopSelectNext => 'Nächste auswählen';

  @override
  String get workshopUp => 'Einen Halbton höher';

  @override
  String get workshopDown => 'Einen Halbton tiefer';

  @override
  String get workshopReady => 'Wähle einen Wert und tippe eine Note';

  @override
  String get workshopTapStaff => 'Tippe ins System, um eine Note zu setzen';

  @override
  String get workshopScoreSettings => 'Noteneinstellungen';

  @override
  String get workshopClef => 'Schlüssel';

  @override
  String get workshopClefMidBar => 'Schlüssel (im Takt)';

  @override
  String get workshopVoice1 => 'St.1';

  @override
  String get workshopVoice2 => 'St.2';

  @override
  String get workshopVoice1Long => 'Stimme 1';

  @override
  String get workshopVoice2Long => 'Stimme 2';

  @override
  String get workshopVoiceSelectorHelp =>
      'Wähle die unabhängige Melodielinie, in die neue Noten eingefügt werden';

  @override
  String get workshopVoiceLegend => 'Unabhängige Stimmen';

  @override
  String get workshopVoiceOverlapHelp =>
      'Noten, die in V1 und V2 aufeinanderliegen, erklingen gemeinsam. Mit Akkord kannst du beliebig viele Noten in einer Stimme stapeln.';

  @override
  String get workshopSetTitle => 'Titel der Partitur festlegen';

  @override
  String get workshopMetadata => 'Titelangaben';

  @override
  String get workshopFieldTitle => 'Titel';

  @override
  String get workshopComposer => 'Komponist:in';

  @override
  String get workshopLyricist => 'Textdichter:in';

  @override
  String get workshopMoreActions => 'Weitere Partituraktionen';

  @override
  String get workshopZoomIn => 'Vergrößern';

  @override
  String get workshopZoomOut => 'Verkleinern';

  @override
  String get workshopOpen => 'Datei öffnen…';

  @override
  String get workshopLoadFromLibrary => 'Aus Musikbibliothek laden';

  @override
  String get workshopExport => 'Exportieren…';

  @override
  String get workshopExportChoose => 'Format wählen';

  @override
  String workshopExportAllParts(int count) {
    return 'Alle $count Stimmen';
  }

  @override
  String workshopExportActivePartOnly(String part) {
    return 'Nur „$part“ — dieses Format kann nicht mehrere Stimmen speichern';
  }

  @override
  String workshopSavedTo(String path) {
    return 'Gespeichert: $path';
  }

  @override
  String workshopDownloaded(String name) {
    return '$name heruntergeladen';
  }

  @override
  String get musicExportTitle => 'Exportieren als…';

  @override
  String get musicExportEmpty => 'Noch nichts zu exportieren';

  @override
  String get musicExportFailed => 'Export fehlgeschlagen';

  @override
  String get musicExportShared => 'Geteilt';

  @override
  String get musicExportPart => 'Stimme';

  @override
  String get musicExportAllParts => 'Alle Stimmen';

  @override
  String get audioExportTitle => 'Klang exportieren';

  @override
  String get audioExportWav => 'WAV (unkomprimiert)';

  @override
  String get audioExportMp3 => 'MP3 (kleiner)';

  @override
  String get audioExportOpus => 'Opus (am kleinsten, beste Qualität)';

  @override
  String get audioExportAac => 'AAC (kleiner, Apple-freundlich)';

  @override
  String get audioExportOpusRateNote => 'Opus speichert immer mit 48 kHz.';

  @override
  String get audioExportEmpty => 'Noch nichts zu exportieren';

  @override
  String get audioExportStemsTitle => 'Spuren einzeln exportieren';

  @override
  String audioExportStemsCount(int count) {
    return '$count Spuren, je eine Datei';
  }

  @override
  String get audioExportStemsSave => 'Ordner wählen';

  @override
  String audioExportStemsSaved(int count) {
    return '$count Spuren gespeichert';
  }

  @override
  String get audioExportFailed => 'Export fehlgeschlagen';

  @override
  String audioExportSavedTo(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get workshopExportXml => 'MusicXML exportieren';

  @override
  String get workshopExportSvg => 'SVG exportieren (Druck)';

  @override
  String get workshopExportImage => 'Bild exportieren (PNG)';

  @override
  String get workshopExportedImage => 'Bild gespeichert';

  @override
  String get workshopMarquee => 'Noten auswählen (Gummiband)';

  @override
  String get workshopCut => 'Ausschneiden';

  @override
  String get workshopPaste => 'Einfügen';

  @override
  String get workshopMoveLeft => 'Nach links';

  @override
  String get workshopMoveRight => 'Nach rechts';

  @override
  String get workshopTransferSelection =>
      'Auswahl in andere Stimme verschieben';

  @override
  String get workshopTransferApply => 'Verschieben';

  @override
  String get workshopTransferContiguous =>
      'Wähle aufeinanderfolgende Noten oder Pausen in einer Stimme.';

  @override
  String get workshopTransferTransposition =>
      'Wähle eine Instrumentalstimme mit derselben Transposition.';

  @override
  String get workshopTransferFull => 'In der Zielstimme ist kein Platz mehr.';

  @override
  String get workshopTransferLinked =>
      'Dadurch würde ein Haltebogen, eine N-Tole, ein Legatobogen oder eine Dynamikgabel unterbrochen.';

  @override
  String get workshopTransferStructure =>
      'Die Auswahl enthält einen Schlüssel-, Takt-, Tempo-, Tonart- oder Taktstrichwechsel.';

  @override
  String get workshopExtendLeft => 'Auswahl nach links';

  @override
  String get workshopExtendRight => 'Auswahl nach rechts';

  @override
  String workshopSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get workshopRepeatStart => 'Wiederholung beginnt hier';

  @override
  String get workshopRepeatEnd => 'Wiederholung endet hier';

  @override
  String get workshopChangeHere => 'Ab hier ändern…';

  @override
  String get workshopChangeHereTitle => 'Ab dieser Note ändern';

  @override
  String get workshopNoChange => 'Keine Änderung';

  @override
  String get workshopVolta => 'Klammer';

  @override
  String get workshopNavigation => 'Navigation';

  @override
  String get workshopTempo => 'Tempo';

  @override
  String get workshopInitialTempo => 'Anfangstempo…';

  @override
  String get workshopTempoNone => 'Ohne';

  @override
  String get workshopGraceNotes => 'Vorschlagsnoten…';

  @override
  String get workshopGraceEmpty =>
      'Noch keine Vorschlagsnoten — tippe eine Note zum Hinzufügen.';

  @override
  String get workshopGraceAcciaccatura => 'Acciaccatura';

  @override
  String get workshopGraceAppoggiatura => 'Appoggiatura';

  @override
  String get workshopStop => 'Stopp';

  @override
  String get workshopPlayWithInstrument => 'Mit einem Instrument spielen…';

  @override
  String get workshopMutePart => 'Stumm';

  @override
  String get workshopPartView => 'Nur diese Stimme zeigen';

  @override
  String get workshopPlaybackSpeed => 'Wiedergabetempo';

  @override
  String get workshopCountIn => 'Einzähler';

  @override
  String get workshopLoopSelection => 'Auswahl wiederholen';

  @override
  String get workshopLoopSelectionHelp =>
      'Den ausgewählten Bereich bei der Wiedergabe wiederholen; ohne Auswahl läuft das Stück normal';

  @override
  String get workshopArticulations => 'Artikulation & Bindebögen';

  @override
  String get workshopOrnament => 'Verzierung';

  @override
  String get workshopStaccato => 'Staccato';

  @override
  String get workshopTenuto => 'Tenuto';

  @override
  String get workshopAccent => 'Akzent';

  @override
  String get workshopMarcato => 'Marcato';

  @override
  String get workshopFermata => 'Fermate';

  @override
  String get workshopBarNumbers => 'Taktzahlen';

  @override
  String get workshopBrowseScore => 'Partitur lesen';

  @override
  String get workshopBrowsePart => 'Stimme';

  @override
  String workshopSpokenNoteValue(String base) {
    String _temp0 = intl.Intl.selectLogic(
      base,
      {
        'maxima': 'Maxima Note',
        'long': 'Longa Note',
        'breve': 'Brevis Note',
        'whole': 'ganze Note',
        'half': 'halbe Note',
        'quarter': 'Viertelnote',
        'eighth': 'Achtelnote',
        'sixteenth': 'Sechzehntelnote',
        'thirtySecond': 'Zweiunddreißigstelnote',
        'sixtyFourth': 'Vierundsechzigstelnote',
        'oneHundredTwentyEighth': 'Hundertachtundzwanzigstelnote',
        'twoHundredFiftySixth': 'Zweihundertsechsundfünfzigstelnote',
        'fiveHundredTwelfth': 'Fünfhundertzwölftelnote',
        'oneThousandTwentyFourth': 'Tausendvierundzwanzigstelnote',
        'other': 'Note',
      },
    );
    return '$_temp0';
  }

  @override
  String workshopSpokenRestValue(String base) {
    String _temp0 = intl.Intl.selectLogic(
      base,
      {
        'maxima': 'Maxima Pause',
        'long': 'Longa Pause',
        'breve': 'Brevis Pause',
        'whole': 'ganze Pause',
        'half': 'halbe Pause',
        'quarter': 'Viertelpause',
        'eighth': 'Achtelpause',
        'sixteenth': 'Sechzehntelpause',
        'thirtySecond': 'Zweiunddreißigstelpause',
        'sixtyFourth': 'Vierundsechzigstelpause',
        'oneHundredTwentyEighth': 'Hundertachtundzwanzigstelpause',
        'twoHundredFiftySixth': 'Zweihundertsechsundfünfzigstelpause',
        'fiveHundredTwelfth': 'Fünfhundertzwölftelpause',
        'oneThousandTwentyFourth': 'Tausendvierundzwanzigstelpause',
        'other': 'Pause',
      },
    );
    return '$_temp0';
  }

  @override
  String workshopSpokenDots(int dots, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      dots,
      locale: localeName,
      other: 'doppelt punktierte $value',
      one: 'punktierte $value',
    );
    return '$_temp0';
  }

  @override
  String workshopSpokenPitch(String step, String accidental, int octave) {
    String _temp0 = intl.Intl.selectLogic(
      accidental,
      {
        'doubleFlat': ' mit Doppel-Be',
        'flat': ' mit Be',
        'sharp': ' mit Kreuz',
        'doubleSharp': ' mit Doppelkreuz',
        'halfFlat': ' um einen Viertelton erniedrigt',
        'halfSharp': ' um einen Viertelton erhöht',
        'sesquiFlat': ' um drei Vierteltöne erniedrigt',
        'sesquiSharp': ' um drei Vierteltöne erhöht',
        'other': '',
      },
    );
    return '$step$_temp0, Oktave $octave';
  }

  @override
  String workshopSpokenNote(String pitches, String duration) {
    return '$pitches, $duration';
  }

  @override
  String workshopSpokenChord(String pitches, String duration) {
    return 'Akkord $pitches, $duration';
  }

  @override
  String workshopBrowseBar(int number) {
    return 'Takt $number';
  }

  @override
  String workshopBrowseVoice(int number) {
    return 'Notenstimme $number';
  }

  @override
  String get workshopNoteNames => 'Notennamen';

  @override
  String get workshopAnalysis => 'Analyse (nach Harmonie einfärben)';

  @override
  String get workshopAnalysisHelp =>
      'Noten nach Tonika-, Subdominant- oder Dominantfunktion einfärben und die Harmonie anzeigen';

  @override
  String get workshopInspector => 'Inspektor';

  @override
  String get workshopInspectorEmpty =>
      'Wähle eine Note, um ihre Eigenschaften zu sehen.';

  @override
  String get workshopStructure => 'Struktur';

  @override
  String get workshopInsertMode => 'Einfügen';

  @override
  String get workshopInsertModeHelp =>
      'Im Einfügen-Modus werden neue Noten gesetzt; im Auswahl-Modus kannst du Noten auswählen und prüfen, ohne neue einzufügen';

  @override
  String get workshopSelectMode => 'Auswählen';

  @override
  String get workshopStudioMode => 'Studio-Modus';

  @override
  String get workshopSplitNotes => 'Noten über Taktstriche binden';

  @override
  String get workshopScanImage => 'Notenblatt scannen…';

  @override
  String get workshopScanning => 'Notenblatt wird gelesen…';

  @override
  String get workshopScanUnavailable =>
      'Bild konnte nicht gelesen werden (oder das Scannen von Notenblättern ist hier nicht verfügbar).';

  @override
  String get workshopTranscribe => 'Aufnahme transkribieren…';

  @override
  String get workshopTranscribing => 'Aufnahme wird angehört…';

  @override
  String get workshopPasteTokens => 'Noten tippen oder einfügen…';

  @override
  String get workshopPasteTokensHint =>
      'ABC (X:1 K:G GABc|d2B2|), Notennamen (c4:q d4 e4:h), LilyPond oder Scanner-Tokens';

  @override
  String get workshopVoiceLimit =>
      'Stimmen 3 und 4 bleiben in ihren ursprünglichen Takten. Du kannst Stimmen 1 und 2 bearbeiten. Beim Aktualisieren der Projektspur müssen Rhythmus und geschützte Stimmen erhalten bleiben. Speichere Rhythmusänderungen in einer Kopie.';

  @override
  String get workshopProjectTracks => 'Projektspuren';

  @override
  String workshopProjectUpdate(String name) {
    return '„$name“ aktualisieren';
  }

  @override
  String get workshopProjectUpdated => 'Projektspur aktualisiert';

  @override
  String get workshopProjectBlocked =>
      'Die Projektspur bleibt unverändert. Prüfe Rhythmus und Vortragszeichen oder füge deine Änderungen als neue Spur hinzu.';

  @override
  String workshopRhythmChanged(String part, int bar) {
    return 'In $part weicht der Rhythmus ab Takt $bar vom Original ab. Prüfe vor dem Export das Zusammenspiel mit den Stimmen 3 und 4.';
  }

  @override
  String get workshopPasteTokensLoad => 'Laden';

  @override
  String get workshopAddInstrument => 'Instrument hinzufügen';

  @override
  String get workshopRemoveInstrument => 'Diese Stimme entfernen';

  @override
  String get workshopPartClef => 'Schlüssel';

  @override
  String get workshopPartTransposition => 'Transposition';

  @override
  String get workshopConcertPitch => 'Klingend (C)';

  @override
  String get workshopBraceBelow => 'Klammer mit Stimme darunter';

  @override
  String get workshopBreakBarlineBelow => 'Taktstrich darunter trennen';

  @override
  String get workshopTuplet => 'Triole (3 statt 2)';

  @override
  String get workshopTie => 'Bindebogen';

  @override
  String get workshopDynamics => 'Dynamik';

  @override
  String get workshopDynamicNone => 'Keine';

  @override
  String get workshopChord => 'Akkord: beliebig viele Töne stapeln';

  @override
  String get workshopSlur => 'Legatobogen (Auswahl phrasieren)';

  @override
  String get workshopCrescendo => 'Crescendo (lauter werden)';

  @override
  String get workshopDiminuendo => 'Diminuendo (leiser werden)';

  @override
  String get workshopPickup => 'Auftakt';

  @override
  String get workshopPickupNone => 'Kein Auftakt';

  @override
  String get workshopLyric => 'Liedtext';

  @override
  String get workshopLyricHint => 'Silbe…';

  @override
  String get workshopLyricVerse => 'Strophe';

  @override
  String get workshopShortcuts => 'Tastenkürzel';

  @override
  String get workshopHelpTitle => 'Hilfe';

  @override
  String get workshopHelpControls => 'Bedienung';

  @override
  String get workshopHelpModes =>
      'Einfügen setzt Noten, während du auf System oder Klaviatur tippst; Auswählen lässt dich Noten zum Bearbeiten, Binden oder Löschen markieren.';

  @override
  String get workshopHelpVoices =>
      'V1 und V2 sind zwei unabhängige Stimmen auf einem System (V1 Hälse nach oben, V2 nach unten). Wähle, in welche Stimme deine Eingabe schreibt.';

  @override
  String get workshopHelpOctave =>
      'Oktave: Option/Alt + Buchstabe setzt den Ton eine Oktave höher; mit Shift eine Oktave tiefer. Option/Alt + ↑/↓ verschiebt die Eingabe-Oktave — die 8va −/+ Schaltflächen machen das auf dem Touchscreen, Tippen auf die Anzeige setzt sie zurück. Eine vorhandene Note verschiebst du stattdessen mit ↑/↓ (Halbton) oder Ctrl/⌘+↑/↓ (Oktave).';

  @override
  String get workshopHelpChord =>
      'Akkord: Halte Shift und tippe einen Buchstaben, um den Ton über dem ausgewählten Akkord hinzuzufügen (MuseScore/Sibelius). Oder drücke Q, um weitere Buchstaben an derselben Stelle zu stapeln (Dorico). Auf dem Touchscreen: Akkord-Schaltfläche (Ebenen-Symbol). Die 8va-Steuerung wählt die Oktave des hinzugefügten Tons.';

  @override
  String get workshopHelpButton => 'Hilfe: Eingabe, Oktaven, Akkorde';

  @override
  String get workshopChordToggle => 'Akkordmodus ein / aus';

  @override
  String get workshopHelpMarquee =>
      'Auswahlrahmen: Ziehe ein Rechteck über das System, um alle Noten darin auszuwählen.';

  @override
  String get workshopHelpLoopSel =>
      'Auswahl-Schleife: Bei ausgewählten Noten wiederholt die Wiedergabe nur diesen Bereich zum Üben.';

  @override
  String get workshopHelpAnalysis =>
      'Analyse färbt jede Note nach ihrer harmonischen Funktion (Ruhe / Weg / Spannung) und benennt die erkannte Tonart.';

  @override
  String get workshopHelpDetails =>
      'Titelangaben setzen Titel, Komponist:in und Textdichter:in — sie wandern in PDF- und MusicXML-Export.';

  @override
  String get workshopShortcutPlaceNote => 'Note setzen (ihre Tonhöhe)';

  @override
  String get workshopShortcutAddToChord => 'Note zum Akkord hinzufügen';

  @override
  String get workshopShortcutPlaceOctaveUp => 'Note eine Oktave höher setzen';

  @override
  String get workshopShortcutPlaceOctaveDown =>
      'Note eine Oktave tiefer setzen';

  @override
  String get workshopShortcutEntryOctave => 'Eingabe-Oktave verschieben';

  @override
  String get workshopShortcutOctave => 'Tonhöhe um eine Oktave hoch / runter';

  @override
  String get workshopOctaveUp => 'Noten eine Oktave höher setzen';

  @override
  String get workshopOctaveDown => 'Noten eine Oktave tiefer setzen';

  @override
  String get workshopOctaveLabel => 'Eingabe-Oktave (zum Zurücksetzen tippen)';

  @override
  String get workshopShortcutNoteValue => 'Notenwert (ganze … Sechzehntel)';

  @override
  String get workshopShortcutSelect => 'Vorherige / nächste auswählen';

  @override
  String get workshopShortcutTranspose => 'Tonhöhe hoch / runter';

  @override
  String get workshopShortcutUndoRedo => 'Rückgängig / Wiederholen';

  @override
  String get workshopShortcutCopyPaste => 'Kopieren / ausschneiden / einfügen';

  @override
  String get workshopExitTitle => 'Werkstatt verlassen?';

  @override
  String get workshopExitMessage =>
      'Deine Partitur hat ungespeicherte Änderungen.';

  @override
  String get workshopKeepEditing => 'Weiter bearbeiten';

  @override
  String get workshopDiscard => 'Verwerfen';

  @override
  String get instrumentLabel => 'Instrumentenklang';

  @override
  String get instrumentPiano => 'Klavier';

  @override
  String get instrumentCello => 'Cello';

  @override
  String get instrumentFlute => 'Flöte';

  @override
  String get instrumentMusicBox => 'Spieluhr';

  @override
  String get voicePickerTitle => 'Instrumentklang';

  @override
  String get voiceSearchHint => 'Klänge suchen';

  @override
  String get voiceCatAll => 'Alle';

  @override
  String get voiceCatTonal => 'Tonal';

  @override
  String get voiceCatChiptune => 'Chiptune';

  @override
  String get voiceCatPlucked => 'Gezupft';

  @override
  String get voicePreview => 'Tippen zum Hören · lang drücken zum Wählen';

  @override
  String voiceChoose(String name) {
    return '$name auswählen';
  }

  @override
  String get voiceUnavailable =>
      'Klang konnte nicht geladen werden. Prüfe, ob die Samples noch installiert sind.';

  @override
  String get voicePluck => 'Zupfsaite';

  @override
  String get voiceHarp => 'Harfe';

  @override
  String get voicePluckBass => 'Zupfbass';

  @override
  String get voiceEPiano => 'E-Piano';

  @override
  String get voiceFmBell => 'FM-Glocke';

  @override
  String get voiceFmBass => 'FM-Bass';

  @override
  String get voicePad => 'Pad';

  @override
  String get voiceLead => 'Lead';

  @override
  String get voiceSynthBass => 'Synth-Bass';

  @override
  String get noteNamingLabel => 'Notennamen';

  @override
  String get noteNamingAuto => 'Der Sprache folgen';

  @override
  String get noteNamingGerman => 'Deutsch (C D E F G A H)';

  @override
  String get noteNamingEnglish => 'Englisch (C D E F G A B)';

  @override
  String get noteNamingSolfege => 'Solfège (Do Re Mi Fa Sol La Si)';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage in Folge',
      one: '1 Tag in Folge',
    );
    return '$_temp0';
  }

  @override
  String get statsTitle => 'Lernstatistik';

  @override
  String get statsTracked => 'Erfasste Aufgaben';

  @override
  String get statsLearning => 'Noch am Lernen';

  @override
  String get gameNoteValueQuiz => 'Zeichen-Quiz';

  @override
  String get gameNoteValueQuizSubtitle => 'Welche Note oder Pause ist das?';

  @override
  String get gameDurationDuel => 'Dauer-Duell';

  @override
  String get gameDurationDuelSubtitle =>
      'Tippe auf das Zeichen, das länger dauert';

  @override
  String get whichLastsLonger => 'Was dauert länger?';

  @override
  String get gameTempoDuel => 'Schneller oder langsamer?';

  @override
  String get gameTempoDuelSubtitle =>
      'Lies zwei Tempo-Wörter und tippe das schnellere';

  @override
  String get whichIsFaster => 'Welches Tempo ist schneller?';

  @override
  String get gameDynamicsDuel => 'Lauter oder leiser?';

  @override
  String get gameDynamicsDuelSubtitle =>
      'Lies zwei Dynamik-Zeichen und tippe das lautere';

  @override
  String get whichIsLouder => 'Welches Zeichen ist lauter?';

  @override
  String get gameNoteReadingTreble => 'Violinschlüssel';

  @override
  String get gameNoteReadingBass => 'Bassschlüssel';

  @override
  String get gameNoteReadingTenor => 'Tenorschlüssel';

  @override
  String get gameNoteReadingAlto => 'Altschlüssel';

  @override
  String get gameNoteReadingSubtitle => 'Wie heißt die Note auf den Linien?';

  @override
  String get gamePitchSort => 'Hoch oder tief?';

  @override
  String get gamePitchSortBass => 'Hoch oder tief? (Bass)';

  @override
  String get gamePitchSortSubtitle =>
      'Zieh jede Note in den hohen oder tiefen Korb';

  @override
  String get pitchSortPrompt =>
      'Ist jede Note hoch oder tief? Zieh sie in den richtigen Korb!';

  @override
  String get pitchHighLabel => 'Hoch';

  @override
  String get pitchLowLabel => 'Tief';

  @override
  String get gameAccidentalSort => 'Kreuz oder B?';

  @override
  String get gameAccidentalSortBass => 'Kreuz oder B? (Bass)';

  @override
  String get gameAccidentalSortSubtitle =>
      'Zieh jede Note in den Kreuz- oder B-Korb';

  @override
  String get accidentalSortPrompt =>
      'Hat die Note ein Kreuz oder ein B? Zieh sie in den richtigen Korb!';

  @override
  String get accidentalSharpLabel => 'Kreuz';

  @override
  String get accidentalFlatLabel => 'B';

  @override
  String get accidentalNaturalLabel => 'Auflösung';

  @override
  String get gameDirectionEar => 'Höher oder tiefer?';

  @override
  String get gameDirectionEarSubtitle =>
      'Hör hin: geht die zweite Note hoch oder runter?';

  @override
  String get directionEarPrompt =>
      'Zwei Töne erklingen. Ist der zweite höher oder tiefer?';

  @override
  String get directionUpLabel => 'Höher';

  @override
  String get directionDownLabel => 'Tiefer';

  @override
  String get gameCrescendoEar => 'Lauter oder leiser?';

  @override
  String get gameCrescendoEarSubtitle =>
      'Hör hin: wird der Puls lauter oder verklingt er?';

  @override
  String get crescendoEarPrompt =>
      'Ein Puls erklingt. Wird er lauter oder leiser?';

  @override
  String get crescendoLouderLabel => 'Wird lauter';

  @override
  String get crescendoSofterLabel => 'Wird leiser';

  @override
  String get gameCrescendoRead => 'Crescendo oder Diminuendo?';

  @override
  String get gameCrescendoReadSubtitle =>
      'Lies die Gabel: wird die Musik lauter oder leiser?';

  @override
  String get crescendoReadPrompt =>
      'Schau auf die Gabel unter den Noten. Wird es lauter oder leiser?';

  @override
  String get gameTempoChangeEar => 'Schneller oder langsamer?';

  @override
  String get gameTempoChangeEarSubtitle =>
      'Hör hin: rücken die Schläge zusammen oder auseinander?';

  @override
  String get tempoChangeEarPrompt =>
      'Ein Puls erklingt. Wird er schneller oder langsamer?';

  @override
  String get tempoFasterLabel => 'Wird schneller';

  @override
  String get tempoSlowerLabel => 'Wird langsamer';

  @override
  String get gameArticulationEar => 'Gebunden oder kurz?';

  @override
  String get gameArticulationEarSubtitle =>
      'Hör hin: sind die Töne verbunden oder hüpfend?';

  @override
  String get articulationEarPrompt =>
      'Eine Melodie erklingt. Ist sie gebunden oder kurz und getrennt?';

  @override
  String get articulationSmoothLabel => 'Gebunden';

  @override
  String get articulationShortLabel => 'Kurz';

  @override
  String get primerCrescendoExplain =>
      'Musik kann lauter werden (Crescendo) oder leiser verklingen (Diminuendo). Hör hin — dieser Ton wird lauter, dann leiser.';

  @override
  String get primerCrescendoTry => 'Hör hin. Wird es lauter oder leiser?';

  @override
  String get primerTempoExplain =>
      'Musik kann schneller (Accelerando) oder langsamer (Ritardando) werden. Hör hin — die Schläge rücken zusammen, dann auseinander.';

  @override
  String get primerTempoTry => 'Hör hin. Wird es schneller oder langsamer?';

  @override
  String get primerArticulationExplain =>
      'Töne können gebunden und weich sein (Legato) oder kurz und getrennt (Staccato). Hör hin — erst gebunden, dann kurz.';

  @override
  String get primerArticulationTry =>
      'Jetzt du: Punkte über den Noten bedeuten…?';

  @override
  String get gameStepSkip => 'Schritt oder Sprung?';

  @override
  String get gameStepSkipBass => 'Schritt oder Sprung? (Bass)';

  @override
  String get gameStepSkipSubtitle =>
      'Gehen die zwei Noten zum Nachbarn oder springen sie?';

  @override
  String get stepSkipPrompt =>
      'Geht die zweite Note zum Nachbarn, oder springt sie über eine Lücke?';

  @override
  String get stepLabel => 'Schritt';

  @override
  String get skipLabel => 'Sprung';

  @override
  String get leapLabel => 'Großer Sprung';

  @override
  String get gameArticulation => 'Lies das Zeichen';

  @override
  String get gameArticulationSubtitle =>
      'Ordne das Artikulationszeichen an der Note seinem Namen zu';

  @override
  String get articulationPrompt => 'Welches Zeichen steht an der Note?';

  @override
  String get articulationStaccato => 'Staccato';

  @override
  String get articulationTenuto => 'Tenuto';

  @override
  String get articulationAccent => 'Akzent';

  @override
  String get articulationMarcato => 'Marcato';

  @override
  String get gameTieSlur => 'Haltebogen oder Bindebogen?';

  @override
  String get gameTieSlurSubtitle =>
      'Gleiche Tonhöhe = Haltebogen; verschiedene = Bindebogen';

  @override
  String get tieSlurPrompt => 'Ist der Bogen ein Halte- oder ein Bindebogen?';

  @override
  String get tieLabel => 'Haltebogen';

  @override
  String get slurLabel => 'Bindebogen';

  @override
  String get gameEnharmonic => 'Enharmonische Zwillinge';

  @override
  String get gameEnharmonicSubtitle =>
      'Gleicher Klang, zwei Schreibweisen – oder verschiedene Töne?';

  @override
  String get enharmonicPrompt => 'Klingen diese beiden Noten gleich?';

  @override
  String get enharmonicSame => 'Gleicher Klang';

  @override
  String get enharmonicDifferent => 'Verschieden';

  @override
  String get gameBeamFlag => 'Balken oder Fähnchen?';

  @override
  String get gameBeamFlagSubtitle =>
      'Achtel mit Balken verbunden oder jede mit eigenem Fähnchen?';

  @override
  String get beamFlagPrompt =>
      'Sind die Achtel mit Balken verbunden oder haben sie Fähnchen?';

  @override
  String get beamLabel => 'Balken';

  @override
  String get flagLabel => 'Fähnchen';

  @override
  String get gameSpotUpbeat => 'Auftakt finden';

  @override
  String get gameSpotUpbeatSubtitle =>
      'Beginnt das Stück auf der Zählzeit oder mit einem Auftakt?';

  @override
  String get spotUpbeatPrompt => 'Wo beginnt die Melodie?';

  @override
  String get spotUpbeatUpbeat => 'Auftakt';

  @override
  String get spotUpbeatOnBeat => 'Volltakt';

  @override
  String get gameWhichClef => 'Welcher Schlüssel?';

  @override
  String get gameWhichClefSubtitle =>
      'Violin- oder Bassschlüssel? (Alt & Tenor ab 2★.)';

  @override
  String get whichClefPrompt => 'Welcher Notenschlüssel ist das?';

  @override
  String get trebleClefLabel => 'Violin';

  @override
  String get bassClefLabel => 'Bass';

  @override
  String get altoClefLabel => 'Alt';

  @override
  String get tenorClefLabel => 'Tenor';

  @override
  String get gameWholeHalf => 'Ganz- oder Halbton?';

  @override
  String get gameWholeHalfSubtitle =>
      'Zwei Nachbarnoten — ein Ganzton oder ein Halbton?';

  @override
  String get wholeHalfPrompt => 'Ist der Abstand ein Ganzton oder ein Halbton?';

  @override
  String get wholeStepLabel => 'Ganzton';

  @override
  String get halfStepLabel => 'Halbton';

  @override
  String get gameSameDiff => 'Gleich oder anders?';

  @override
  String get gameSameDiffSubtitle =>
      'Zwei Töne erklingen — gleicher Ton oder verschieden?';

  @override
  String get sameDiffPrompt => 'Sind die zwei Töne gleich oder verschieden?';

  @override
  String get sameLabel => 'Gleich';

  @override
  String get differentLabel => 'Anders';

  @override
  String get gameDottedSort => 'Mit oder ohne Punkt?';

  @override
  String get gameDottedSortSubtitle =>
      'Sortiere die Noten — trägt sie einen Punkt (halb so lang dazu)?';

  @override
  String get dottedSortPrompt => 'Zieh jede Note: hat sie einen Punkt?';

  @override
  String get dottedLabel => 'Punktiert';

  @override
  String get plainLabel => 'Ohne Punkt';

  @override
  String get gameRunDirection => 'Aufsteigend oder absteigend?';

  @override
  String get gameRunDirectionSubtitle =>
      'Eine kleine Tonfolge erklingt — steigt sie auf oder ab?';

  @override
  String get runDirectionPrompt => 'Geht die Tonfolge aufwärts oder abwärts?';

  @override
  String get gameCountNotes => 'Töne zählen';

  @override
  String get gameCountNotesSubtitle =>
      'Hör genau hin — wie viele Töne hast du gehört?';

  @override
  String get countNotesPrompt => 'Wie viele Töne hast du gehört?';

  @override
  String get ascendingLabel => 'Aufsteigend';

  @override
  String get descendingLabel => 'Absteigend';

  @override
  String get moduleGuitar => 'Gitarren-Ecke';

  @override
  String get moduleGuitarSubtitle => 'Tabulatur lesen und die Saiten lernen';

  @override
  String get gameGuitarStringQuiz => 'Leere Saiten';

  @override
  String get gameGuitarStringQuizSubtitle =>
      'Benenne die leere Saite (E A D G H E)';

  @override
  String get guitarStringPrompt => 'Welche Note ist diese leere Saite?';

  @override
  String get gameGuitarTabRead => 'Tabulatur lesen';

  @override
  String get gameGuitarTabReadSubtitle => 'Welche Note spielt dieser Bund?';

  @override
  String get gameFretboardFind => 'Note finden';

  @override
  String get gameFretboardFindSubtitle =>
      'Tippe, wo die Note auf dem Griffbrett liegt';

  @override
  String get gameCapoMatch => 'Kapo-Rätsel';

  @override
  String get gameCapoMatchSubtitle => 'Wie klingt der Griff mit Kapodaster?';

  @override
  String get gamePowerChord => 'Power-Akkorde';

  @override
  String get gamePowerChordSubtitle =>
      'Benenne den Zwei-Ton-Rockakkord (Grundton + Quinte)';

  @override
  String get powerChordPrompt =>
      'Welcher Power-Akkord ist das? (R = Grundton, 5 = Quinte)';

  @override
  String get primerFretboardTitle => 'Eine Note, viele Plätze';

  @override
  String get primerFretboardSame =>
      'Dieselbe Note gibt es an mehreren Stellen auf dem Griffbrett — verschiedene Saiten, verschiedene Bünde.';

  @override
  String get primerFretboardAny =>
      'Wenn du eine Note suchst, ist JEDER ihrer Plätze richtig!';

  @override
  String get primerCapoTitle => 'Was ein Kapo macht';

  @override
  String get primerCapoClamp =>
      'Ein Kapodaster klemmt alle Saiten einen Bund höher — wie ein neuer Sattel weiter oben.';

  @override
  String get primerCapoShape => 'Ein Griff, den du kennst, wie C…';

  @override
  String get primerCapoSounds =>
      '…klingt HÖHER. Mit dem Kapo im 2. Bund klingt der C-Griff wie ein D.';

  @override
  String get capoMatchPrompt => 'Wie klingt dieser Griff mit dem Kapodaster?';

  @override
  String get capoMatchShapeLabel => 'Griffform';

  @override
  String capoMatchCapo(int fret) {
    return 'Kapo $fret';
  }

  @override
  String fretboardFindPrompt(String note) {
    return 'Finde $note auf dem Griffbrett';
  }

  @override
  String get guitarTabReadPrompt => 'Welche Note ist das?';

  @override
  String get moduleCello => 'Cello-Ecke';

  @override
  String get moduleCelloSubtitle =>
      'Saiten, Finger und Schlüssel für junge Cellisten';

  @override
  String get gameCelloStringQuiz => 'Welche Saite?';

  @override
  String get gameCelloStringQuizSubtitle => 'Finde die richtige Cello-Saite';

  @override
  String get celloStringPrompt => 'Welche leere Saite ist das?';

  @override
  String get gameCelloFingerQuiz => 'Finger-Quiz';

  @override
  String get gameCelloFingerQuizSubtitle => 'Erste Lage: welcher Finger?';

  @override
  String get moduleComposition => 'Komponieren';

  @override
  String get moduleCompositionSubtitle =>
      'Schlüsse, Phrasen — und eigene Melodien';

  @override
  String get gameEndingDetective => 'Schluss-Detektiv';

  @override
  String get gameEndingDetectiveSubtitle => 'Klingt die Melodie fertig?';

  @override
  String get endingDetectivePrompt => 'Hör zu! Klingt diese Melodie fertig?';

  @override
  String get soundsFinished => 'Fertig!';

  @override
  String get soundsOpen => 'Noch nicht...';

  @override
  String get gameQuestionAnswer => 'Frage & Antwort';

  @override
  String get gameQuestionAnswerSubtitle => 'Finde die passende Antwort-Phrase';

  @override
  String get questionAnswerPrompt =>
      'Die Melodie stellt eine Frage — welche Antwort macht sie fertig?';

  @override
  String get gameMyMelody => 'Meine Melodie';

  @override
  String get gameMyMelodySubtitle =>
      'Komponiere und spiele deine eigene Melodie';

  @override
  String get gameGridComposer => 'Farb-Melodie';

  @override
  String get gameGridComposerSubtitle =>
      'Tippe Farben und bau eine Melodie — ohne Lesen';

  @override
  String get gridComposerPrompt => 'Tippe die Farben und mach eine Melodie!';

  @override
  String get gameMelodyDoodle => 'Melodie malen';

  @override
  String get gameMelodyDoodleSubtitle =>
      'Mal eine Linie und hör sie als Melodie';

  @override
  String get melodyDoodlePrompt =>
      'Zieh eine Linie durch das Feld — oben ist höher!';

  @override
  String get gridComposerPlay => 'Abspielen';

  @override
  String get gridComposerClear => 'Löschen';

  @override
  String get gameLoopMixer => 'Loop-Mixer';

  @override
  String get gameLoopMixerSubtitle =>
      'Staple Grooves übereinander — du bist die Band';

  @override
  String get loopArrangementRecord => 'Arrangement aufnehmen';

  @override
  String get loopArrangementStop => 'Arrangement-Aufnahme beenden';

  @override
  String get loopArrangementSend => 'Arrangement an den Audio-Editor senden';

  @override
  String get loopArrangementLoops => 'Loops im Arrangement';

  @override
  String get loopArrangementHint =>
      'Tippe auf einen Loop, um ihn in Loop Studio zu spielen. Zuschnitt und Mix-Effekte bleiben im Audio-Editor.';

  @override
  String get loopArrangementEmpty =>
      'Sende einen Loop oder ein aufgenommenes Arrangement an den Audio-Editor. Die Loops erscheinen dann hier.';

  @override
  String get loopArrangementReplace => 'Durch aktuellen Loop ersetzen';

  @override
  String get loopArrangementConfirm =>
      'Die Musik dieses Clips durch den aktuellen Loop ersetzen? Startzeit und Mix-Einstellungen bleiben erhalten.';

  @override
  String get loopArrangementChanged =>
      'Dieser Clip wurde geändert. Wähle ihn erneut aus.';

  @override
  String get loopArrangementUndo =>
      'Änderung im Audio-Editor rückgängig machen';

  @override
  String get loopArrangementRedo => 'Änderung im Audio-Editor wiederholen';

  @override
  String get loopSectionHint =>
      'Abschnitt antippen, um ihn im Audio-Editor zu öffnen. Zum Sortieren gedrückt halten und ziehen.';

  @override
  String loopSectionOpen(String section) {
    return 'Abschnitt $section im Audio-Editor öffnen';
  }

  @override
  String get loopSectionAddTitle => 'Song als neue Spur hinzufügen?';

  @override
  String get loopSectionAddBody =>
      'Keine Spur passt zu Reihenfolge, Timing und Mix der Abschnitte. Den ganzen Song als Loop-Clips hinzufügen und den gewählten Abschnitt markieren? Vorhandene Spuren bleiben unverändert.';

  @override
  String get loopSectionAdd => 'Spur hinzufügen und öffnen';

  @override
  String get loopSectionAudio =>
      'Loop-Clips können keine Audiospuren übernehmen. Exportiere das Arrangement als Audio, um diese Spuren zu behalten.';

  @override
  String get loopArrangementTrack => 'Loop-Studio-Arrangement';

  @override
  String loopArrangementLength(int passes) {
    String _temp0 = intl.Intl.pluralLogic(
      passes,
      locale: localeName,
      other: '$passes Loops aufgenommen',
      one: '1 Loop aufgenommen',
    );
    return '$_temp0';
  }

  @override
  String get loopStudioTitle => 'Loop Studio';

  @override
  String get loopStudioSubtitle =>
      'Loops in einer Werkstatt erstellen, bearbeiten und arrangieren';

  @override
  String get loopStudioSimple => 'Einfach';

  @override
  String get loopStudioAdvanced => 'Erweitert';

  @override
  String get loopStudioClose => 'Schließen';

  @override
  String get loopVoiceWithInstrument => 'Mit gespeichertem Instrument spielen';

  @override
  String get loopVoiceReset => 'Auf Originalklang zurücksetzen';

  @override
  String get loopVoiceUnavailable =>
      'Für diese Stimme fehlt die SoundFont-Datei – hier nicht nutzbar.';

  @override
  String get loopMixerPrompt => 'Tippe die Karten und starte deine Band!';

  @override
  String get loopMixerStop => 'Stopp';

  @override
  String get loopMixerSwing => 'Swing';

  @override
  String get loopMixerSwingStraight => 'Gerade';

  @override
  String get loopMixerSwingShuffle => 'Shuffle';

  @override
  String get loopMixerFilterDark => 'Dunkel';

  @override
  String get loopMixerFilterThin => 'Dünn';

  @override
  String get loopMixerHarmony => 'Harmonie';

  @override
  String get loopMixerHarmonyMake => 'Eigene bauen';

  @override
  String get loopMixerHarmonyMakeTitle => 'Harmonie bauen';

  @override
  String get loopMixerHarmonyMakeHint =>
      'Wähle für jeden der 4 Takte einen Akkord — sie klingen immer gut zusammen.';

  @override
  String get loopMixerHarmonyMakeCreate => 'Erstellen';

  @override
  String get loopMixerCancel => 'Abbrechen';

  @override
  String get loopMixerKey => 'Tonart';

  @override
  String get loopMixerScale => 'Tongeschlecht';

  @override
  String get loopMixerScaleMajor => 'Dur';

  @override
  String get loopMixerScaleMinor => 'Moll';

  @override
  String get loopMixerKit => 'Set';

  @override
  String get loopMixerKitClean => 'Klar';

  @override
  String get loopMixerKitDeep => 'Tief';

  @override
  String get loopMixerKitWarm => 'Warm';

  @override
  String get loopMixerKitLofi => 'Lo-fi';

  @override
  String get loopMixerKitPunchy => 'Punchy';

  @override
  String get loopMixerKitBoom => 'Boom';

  @override
  String get loopMixerKitTight => 'Tight';

  @override
  String get loopMixerKitTape => 'Tape';

  @override
  String get loopMixerEditTrack => 'Noten dieser Spur bearbeiten';

  @override
  String get loopMixerOpenWorkshopEditor => 'Im Noten-Workshop öffnen';

  @override
  String get gameDrumKit => 'Schlagzeug';

  @override
  String get gameDrumKitSubtitle =>
      'Bau einen Beat auf den Pads — Sounds tauschen, Takte hinzufügen';

  @override
  String get loopMixerFilter => 'Filter';

  @override
  String get primerLoopMixerTitle => 'Loop-Mixer';

  @override
  String get primerLoopMixerConcept =>
      'Das ist deine Band! Tippe ein Wesen an, um seine Spur ein- oder auszuschalten. Staple ein paar — sie spielen sofort im Takt zusammen.';

  @override
  String get primerLoopMixerVariant =>
      'Der Buchstabe (A / B / C) auf einer Karte ist das Muster dieser Spur — tippe für ein anderes, halte für ein neues, zufälliges.';

  @override
  String get primerLoopMixerLevel =>
      'Der kleine Regler auf einer Karte macht diese Spur lauter oder leiser, damit du die Band ausbalancierst.';

  @override
  String get primerLoopMixerCapture =>
      'Sing eine Melodie oder beatboxe einen Beat — es zählt ein, nimmt auf und fügt DEINE Spur als neue Karte hinzu.';

  @override
  String get primerLoopMixerStyle =>
      'Stil ändert den ganzen Band-Charakter. Harmonie bringt Akkordwechsel statt nur eines Vamps.';

  @override
  String get primerLoopMixerKeyScale =>
      'Tonart verschiebt alle Spuren zusammen höher oder tiefer. Tonleiter wählt Dur (fröhlich) oder Moll (düster) — die Band bleibt immer stimmig.';

  @override
  String get primerLoopMixerKitFeel =>
      'Kit tauscht den Schlagzeug-Sound, Swing bringt Shuffle, und Filter ist der große Sweep: links Dunkel, rechts Dünn.';

  @override
  String get primerLoopMixerScore =>
      'Schalte die Noten ein, um deinen Groove aufgeschrieben zu SEHEN — und jede Note leuchtet auf, während sie spielt.';

  @override
  String get loopMixerQuantize => 'Quantisiert starten (im Takt einsetzen)';

  @override
  String get loopMixerSolo => 'Solo-Pad (ziehen für Töne in der Tonart)';

  @override
  String get loopMixerSoloKeep => 'Behalten';

  @override
  String get loopMixerScenes => 'Teile';

  @override
  String get loopMixerScenesHint =>
      'Tippen zum Starten, halten zum Speichern der Schichten';

  @override
  String get loopMixerChain => 'Teile verketten (automatisch weiter)';

  @override
  String get loopMixerExportArrangement => 'Teile als einen Track exportieren';

  @override
  String get loopMixerNoPitchedNotes =>
      'Bisher nur Schlagzeug – es gibt noch keine Töne mit Tonhöhe';

  @override
  String get loopMixerSoloTrack => 'Solo';

  @override
  String get loopMixerUnsoloTrack => 'Solo aufheben';

  @override
  String get loopMixerChallengeSparkle =>
      'Versuch: etwas Hohes und Glitzerndes ✨';

  @override
  String get loopMixerChallengeBass => 'Versuch: eine tiefe Basslinie';

  @override
  String get loopMixerChallengeMelody => 'Versuch: eine Melodie obendrauf';

  @override
  String get loopMixerChallengeLayers => 'Versuch: drei Schichten gleichzeitig';

  @override
  String get loopMixerChallengeFullBand => 'Versuch: die ganze Band zusammen';

  @override
  String get loopMixerChallengeDone => 'Super! Tippe für eine neue Idee →';

  @override
  String get loopMixerStyle => 'Stil';

  @override
  String get loopMixerStyleClassic => 'Klassisch';

  @override
  String get loopMixerStyleFour => 'Four-on-Floor';

  @override
  String get loopMixerStyleChill => 'Lounge';

  @override
  String get loopStyleGallery => 'Stil-Galerie';

  @override
  String get loopStyleDice => 'Zufall: ganz neuer Groove';

  @override
  String loopStyleRolled(String style) {
    return 'Neuer Groove: $style';
  }

  @override
  String get loopStyleUndo => 'Rückgängig';

  @override
  String loopStyleBpm(String bpm) {
    return '$bpm BPM';
  }

  @override
  String get loopStyleGenrePopRock => 'Pop & Rock';

  @override
  String get loopStyleGenreGroove => 'Groove';

  @override
  String get loopStyleGenreWorld => 'Welt';

  @override
  String get loopStyleGenreClassic => 'Klassiker';

  @override
  String get loopStyleFeelStraight => 'gerade';

  @override
  String get loopStyleFeelDriving => 'treibend';

  @override
  String get loopStyleFeelSwung => 'geswingt';

  @override
  String get loopStyleFeelShuffle => 'Shuffle';

  @override
  String get loopStyleFeelLaidBack => 'entspannt';

  @override
  String get loopStyleFeelGentle => 'sanft';

  @override
  String get loopStyleNamePop => 'Pop';

  @override
  String get loopStyleNameRock => 'Rock';

  @override
  String get loopStyleNameBallad => 'Ballade';

  @override
  String get loopStyleNameFunk => 'Funk';

  @override
  String get loopStyleNameHiphop => 'Hip-Hop';

  @override
  String get loopStyleNameHouse => 'House';

  @override
  String get loopStyleNameLofi => 'Lo-Fi';

  @override
  String get loopStyleNameReggae => 'Reggae';

  @override
  String get loopStyleNameBossa => 'Bossa Nova';

  @override
  String get loopStyleNameSwing => 'Swing';

  @override
  String get loopStyleNameMarch => 'Marsch';

  @override
  String get loopStyleNameWaltz => 'Walzer';

  @override
  String get loopStyleNameJig => 'Jig';

  @override
  String loopStyleNewMeter(String meter) {
    return 'Neuen Groove im $meter-Takt beginnen?';
  }

  @override
  String get loopStyleReplaceGrid =>
      'Du beginnst mit einer neuen Band ohne Abschnitte. Mit „Rückgängig“ holst du deinen Groove und seine Abschnitte zurück.';

  @override
  String get loopStyleStart => 'Groove starten';

  @override
  String get loopStyleNameKinderlied => 'Kinderlied';

  @override
  String loopStyleDiceTrack(String track) {
    return 'Zufall für $track';
  }

  @override
  String loopStyleLock(String track) {
    return '$track sperren';
  }

  @override
  String loopStyleUnlock(String track) {
    return '$track entsperren';
  }

  @override
  String loopStylePreview(String style) {
    return '$style anhören';
  }

  @override
  String get loopStyleStopPreview => 'Anhören stoppen';

  @override
  String get loopStyleSavePreset => 'Als meine Vorlage speichern';

  @override
  String get loopStyleMyPresets => 'Meine Vorlagen';

  @override
  String get loopMixerHarmonyOff => 'Frei';

  @override
  String get loopMixerRoll => 'Überrasch mich — neuen Groove würfeln';

  @override
  String get loopMixerSaveSlot => 'In meinen Grooves speichern';

  @override
  String get loopMixerMySlots => 'Meine Grooves';

  @override
  String get loopMixerSlotNameHint => 'Benenne deinen Groove';

  @override
  String get loopMixerSave => 'Speichern';

  @override
  String loopMixerAssignMeter(String meter) {
    return 'Dieses Pattern hat keine Taktart. Es wird im $meter-Takt abgespielt.';
  }

  @override
  String loopMixerTrimSteps(int steps) {
    return 'Nur die ersten zwei Takte passen. Am Ende entfallen $steps Schritte.';
  }

  @override
  String loopMixerSlotSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String get loopMixerNoSlots => 'Noch keine gespeicherten Grooves';

  @override
  String loopMixerComboFound(String name) {
    return 'Combo entdeckt: $name!';
  }

  @override
  String get loopMixerCombosTip => 'Gefundene Geheim-Combos';

  @override
  String get loopMixerComboRhythmSection => 'Rhythmusgruppe';

  @override
  String get loopMixerComboDuo => 'Duo';

  @override
  String get loopMixerComboDreamy => 'Verträumt';

  @override
  String get loopMixerComboMarching => 'Blaskapelle';

  @override
  String get loopMixerComboFullBand => 'Ganze Band';

  @override
  String get loopMixerScore => 'Als Noten zeigen';

  @override
  String get loopMixerEditHistory => 'Änderungsverlauf';

  @override
  String get loopMixerBeatEdit => 'Beat bearbeiten';

  @override
  String get loopMixerBeatEditHint =>
      'Tippe ins Raster, um einen Beat zu bauen — halte einen Schlag für einen leisen Ghost-Schlag.';

  @override
  String get loopMixerTuneEdit => 'Melodie bearbeiten';

  @override
  String get loopMixerTuneEditHint =>
      'Tippe ins Raster, um eine Melodie zu bauen — tippe eine Note nochmal für länger, halte sie für leise.';

  @override
  String get loopMixerTuneMine => 'Meine Melodie';

  @override
  String get firstRunLoopTitle => 'Mach live einen Song';

  @override
  String get firstRunLoopStart =>
      'Tipp eine Karte an — deine Band spielt sofort los. Das ist dein Loop, immer im Kreis.';

  @override
  String get firstRunLoopLayer =>
      'Stapel weitere Karten für den Groove: Drums, Bass, Akkorde, Melodie, Sparkle. Alles passt zusammen — du kannst nichts falsch machen.';

  @override
  String get firstRunLoopRecord =>
      'Sing oder beatboxe deine eigene Spur — sie nimmt zwei Takte auf und wird zu einer eigenen Karte.';

  @override
  String get firstRunLoopEdit =>
      'Tipp ✎ auf einer Karte (oder eine Note in den Noten), um zu ändern, was sie spielt — du hörst es sofort.';

  @override
  String get firstRunLoopMore =>
      'Keine Idee? Würfle 🎲 für eine Überraschung. Mehr willst du? Öffne den Beat im Schlagzeug oder den ganzen Song im Tracker oder Noten-Workshop.';

  @override
  String get loopMixerTuneWide => 'Großer Tonumfang';

  @override
  String get loopMixerSongBookLoaded => 'In „Meine Melodie“ geladen.';

  @override
  String get loopMixerSongBookShortened =>
      'Der Anfang ist in „Meine Melodie“ gelandet — ein Loop ist zwei Takte lang.';

  @override
  String get loopMixerSongBookSilent =>
      'Dieses Stück hat keine Melodie, die wir zu einem Loop machen können.';

  @override
  String get loopEditorSimple => 'Einfach';

  @override
  String get loopEditorPrecise => 'Genau';

  @override
  String get loopEditorClear => 'Stimme leeren';

  @override
  String loopEditorMidiStep(String position) {
    return 'MIDI-Schritt $position';
  }

  @override
  String get loopEditorReset => 'Auf Vorlage zurücksetzen';

  @override
  String get loopEditorAddLane => 'Trommel hinzufügen';

  @override
  String get loopEditorPreciseIdle =>
      'Tippe auf ein Feld, um Note, Länge und Position zu sehen.';

  @override
  String get loopEditorFollowsChords =>
      'Diese Stimme folgt den Akkorden. Wenn du sie bearbeitest, wird sie auf deine eigenen Noten festgelegt.';

  @override
  String get loopMixerTuneInTracker => 'Im Tracker feinschleifen';

  @override
  String get loopMixerScoreEmpty =>
      'Schalte eine Spur ein, um sie als Noten zu sehen.';

  @override
  String get loopMixerShare => 'Teile deinen Groove';

  @override
  String get loopMixerUndo => 'Rückgängig';

  @override
  String get loopMixerRedo => 'Wiederholen';

  @override
  String get loopMixerDeleteTrack => 'Diese Spur entfernen';

  @override
  String get loopMixerTrackLength =>
      'Wie oft diese Spur wiederholt — tippen, um sie kürzer zu machen; dann verschiebt sie sich gegen die anderen';

  @override
  String get loopMixerPan => 'Links ↔ rechts (Doppeltippen zum Zentrieren)';

  @override
  String get loopMixerMore => 'Mehr';

  @override
  String get loopMixerGroupView => 'Ansicht';

  @override
  String get loopMixerGroupPerform => 'Performen';

  @override
  String get loopMixerGroupShare => 'Teilen & Export';

  @override
  String get loopMixerShareExport => 'Teilen & Export…';

  @override
  String get loopMixerSoundFeel => 'Klang & Feel';

  @override
  String get loopMixerHelp => 'So funktioniert\'s';

  @override
  String get loopMixerTempo => 'Tempo';

  @override
  String get loopMixerArrangementStrip => 'Dein Song bisher';

  @override
  String get loopMixerArrange => 'Abschnitte';

  @override
  String get loopMixerSendNone => 'aus';

  @override
  String get loopMixerSendReverb => 'Hall';

  @override
  String get loopMixerSendDelay => 'Echo';

  @override
  String get loopMixerCopyCode => 'Groove-Code kopieren';

  @override
  String get loopMixerPasteCode => 'Groove-Code einfügen';

  @override
  String get loopMixerCodeCopied =>
      'Groove-Code kopiert — füge ihn irgendwo ein!';

  @override
  String get loopMixerCodeInvalid => 'Dieser Groove-Code hat nicht geklappt';

  @override
  String get loopMixerSaveAudio => 'Als Audio speichern (WAV)';

  @override
  String get loopMixerSaveSongBook => 'Ins Liederbuch speichern';

  @override
  String get loopMixerExportMusicXml => 'Als Noten exportieren (MusicXML)';

  @override
  String get loopMixerOpenTracker => 'Im Tracker öffnen';

  @override
  String get loopMixerOpenWorkshop => 'In der Noten-Werkstatt öffnen';

  @override
  String get loopMixerSaveTitle => 'Benenne deinen Groove';

  @override
  String get loopMixerSaveFailed => 'Audio speichern geht hier nicht';

  @override
  String get loopMixerLoad => 'Laden';

  @override
  String get loopMixerInfinite =>
      'Endlos-Modus — jeder Loop ein bisschen anders';

  @override
  String get loopMixerDuplicateSection =>
      'Diesen Abschnitt in einen neuen kopieren';

  @override
  String get loopMixerSectionsFull =>
      'Alle vier Abschnitte sind belegt — erst einen frei machen';

  @override
  String get loopMixerRepeats => 'Wiederh.';

  @override
  String get loopMixerSwingPerTrack => 'Swing pro Spur';

  @override
  String get loopMixerSwingPerTrackHint =>
      'tippen für eigenen Swing dieser Spur (– folgt dem Groove)';

  @override
  String get loopMixerAutomation => 'Verlauf über den Loop';

  @override
  String get loopMixerAutomationVolume => 'Lautstärke';

  @override
  String get loopMixerAutomationPan => 'Links / rechts';

  @override
  String get loopMixerAutomationFilter => 'Klang';

  @override
  String get loopMixerAutomationHint =>
      'auf ein Kästchen tippen, um diese Spur über den Loop zu formen; Namen halten löscht den Verlauf';

  @override
  String get loopMixerDuplicateTrack => 'Weitere Spur hinzufügen';

  @override
  String get loopMixerDuplicateTrackHint =>
      'tippen für eine Kopie dieser Spur samt aller Einstellungen';

  @override
  String get loopMixerAddToProject => 'Diesen Groove zum Projekt hinzufügen';

  @override
  String get loopMixerInProject => 'Im Projekt — Änderungen gehen zurück';

  @override
  String get loopMixerAddedToProject => 'Zum Projekt hinzugefügt';

  @override
  String get loopMixerAddTrack => 'Neue Spur hinzufügen';

  @override
  String get loopMixerAddTrackHint =>
      'auf eine Stimme tippen, um eine frische davon zu bekommen';

  @override
  String get loopMixerAddEmpty => 'Leer';

  @override
  String get projectBrowser => 'Projekte';

  @override
  String get projectTemplates => 'Vorlagen';

  @override
  String get projectTemplateEmpty => 'Leeres Projekt';

  @override
  String get projectTemplateBeat => 'Nur ein Beat';

  @override
  String get projectTemplateBand => 'Ganze Band';

  @override
  String get projectTemplateSlowBand => 'Ganze Band, langsamer';

  @override
  String get projectCatalog => 'Katalog';

  @override
  String get projectBrowserTitle => 'Deine Musik';

  @override
  String get trayPutClip => 'Quellmusik auf die Ablage kopieren';

  @override
  String get trayPutSample => 'Sample in die Zwischenablage';

  @override
  String get trayTitle => 'Zwischenablage';

  @override
  String get trayEmpty => 'Noch nichts da. Leg etwas aus einem Editor hinein.';

  @override
  String get trayPutGroove => 'Groove in die Zwischenablage';

  @override
  String get projectSave => 'Speichern';

  @override
  String get projectOpen => 'Öffnen';

  @override
  String get projectDelete => 'Löschen';

  @override
  String get projectRename => 'Umbenennen';

  @override
  String get projectNone =>
      'Noch keine gespeicherten Projekte — speichere dieses, um es zu behalten.';

  @override
  String get projectRenameFailed => 'Dieser Name ist schon vergeben';

  @override
  String projectOpenConfirm(String name) {
    return '„$name“ öffnen? Was gerade geladen ist, wird ersetzt.';
  }

  @override
  String projectDeleteConfirm(String name) {
    return '„$name“ löschen? Das lässt sich nicht rückgängig machen.';
  }

  @override
  String projectOpenFailed(String name) {
    return '„$name“ konnten wir nicht öffnen';
  }

  @override
  String get loopMixerCopyPattern => 'Muster kopieren';

  @override
  String get loopMixerCopyPatternHint =>
      'tippen, um das Muster dieser Spur auf eine andere zu legen';

  @override
  String loopMixerCopyPatternTo(String name) {
    return '$name kopieren auf…';
  }

  @override
  String loopMixerCopiedPattern(String from, String to) {
    return '$from auf $to kopiert';
  }

  @override
  String get loopMixerAddAudio => 'Loop importieren';

  @override
  String get loopMixerAddAudioHint =>
      'einen aufgenommenen Loop aus einer Datei holen — er wird auf den Groove gedehnt';

  @override
  String get loopMixerTrackAudio => 'Loop';

  @override
  String get loopMixerAudioImportFailed =>
      'Diese Audiodatei konnten wir nicht lesen';

  @override
  String loopMixerAudioStretched(String name, String percent) {
    return '$name wurde um $percent% gedehnt, um in den Groove zu passen';
  }

  @override
  String get loopMixerAddEmptyHint =>
      'eine stille Spur hinzufügen und selbst eine Melodie hineinmalen';

  @override
  String get loopMixerTrackEmpty => 'Spur';

  @override
  String get loopMixerRenameTrack => 'Spur umbenennen';

  @override
  String get loopMixerRenameTrackHint =>
      'tippen, um dieser Spur einen eigenen Namen zu geben';

  @override
  String get loopMixerRenameHint => 'z. B. Ukulele';

  @override
  String get loopMixerTrackFilter => 'Klang pro Spur';

  @override
  String get loopMixerTrackFilterHint =>
      'tippen, um diese Spur dunkler oder dünner zu machen (– lässt sie in Ruhe, ~ heißt: der Verlauf unten steuert sie)';

  @override
  String get loopMixerMasterFx => 'Master-Effekte';

  @override
  String get loopMixerMasterFxHint =>
      'Effekte auf den ganzen Mix. Sie laufen über die Loop-Naht hinweg, Hallfahnen brechen also nicht auf der Eins ab.';

  @override
  String get loopMixerSend => 'Raum-Effekt (Hall / Echo)';

  @override
  String get loopMixerSing => 'Sing eine Spur!';

  @override
  String get loopMixerSingAgain => 'Sing deine Spur neu';

  @override
  String get loopMixerSingNow => 'Jetzt singen!';

  @override
  String get loopMixerSingNothing =>
      'Wir haben keine Melodie gehört — probier\'s nochmal!';

  @override
  String get loopMixerTrackVoice => 'Meine Stimme';

  @override
  String get loopMixerBeatbox => 'Beatbox einen Beat!';

  @override
  String get loopMixerBeatboxAgain => 'Nochmal beatboxen';

  @override
  String get loopMixerBeatNow => 'Jetzt beatboxen!';

  @override
  String get loopMixerTrackBeat => 'Mein Beat';

  @override
  String get loopMixerJam => 'Mitspielen — am besten mit Kopfhörern';

  @override
  String get loopMixerJamHint =>
      'Spiel oder sing mit — grün passt zum Akkord! Mit Kopfhörern hört das Mikro nur dich.';

  @override
  String get loopMixerJamHintAec =>
      'Spiel oder sing mit — die Band hört zu! Grün passt zum Akkord.';

  @override
  String get loopMixerJamGraded => '🎧 Band rausgerechnet — das bewertet dich';

  @override
  String get loopMixerJamHeadphones => 'Mit Kopfhörern hört das Mikro nur dich';

  @override
  String get loopMixerFollow => 'Der Melodie folgen';

  @override
  String loopMixerFollowScore(int pct) {
    return '🎯 Melodie-Treffer: $pct%';
  }

  @override
  String get loopMixerTempoChill => 'Gemütlich';

  @override
  String get loopMixerTempoGroove => 'Groove';

  @override
  String get loopMixerTempoFast => 'Schnell';

  @override
  String get loopMixerTrackDrums => 'Schlagzeug';

  @override
  String get loopMixerTrackBass => 'Bass';

  @override
  String get loopMixerTrackChords => 'Akkorde';

  @override
  String get loopMixerTrackMelody => 'Melodie';

  @override
  String get loopMixerTrackSparkle => 'Glitzer';

  @override
  String get gameTracker => 'Tracker';

  @override
  String get gameTrackerSubtitle => 'Bau dir einen Loop — Spur für Spur';

  @override
  String get gameTrackerAdvanced => 'Profi-Tracker';

  @override
  String get workshopModeScore => 'Noten-Werkstatt';

  @override
  String get workshopModeTracker => 'Tracker';

  @override
  String get workshopModeTab => 'Gitarren-Tabulatur';

  @override
  String get workshopModePerform => 'Live-Looper';

  @override
  String get workshopModeLoop => 'Loop-Mixer';

  @override
  String get workshopModeLoopStudio => 'Loop Studio';

  @override
  String get workshopModeDrums => 'Schlagzeug';

  @override
  String get workshopModeTranscribe => 'Notieren';

  @override
  String get transcribeTitle => 'Aufnahme notieren';

  @override
  String get transcribeIntro =>
      'Verwandle eine Aufnahme in Noten. Am besten funktioniert eine einzelne klare Melodie oder Stimme; Akkorde und ganze Lieder nutzen die neuronale Engine, sofern verfügbar.';

  @override
  String get transcribePickFile => 'Audiodatei wählen (WAV)';

  @override
  String get transcribeEngineAuto => 'Auto';

  @override
  String get transcribeEngineMono => 'Melodie';

  @override
  String get transcribeEngineNeural => 'Neuronal';

  @override
  String get transcribeNeuralWebNote =>
      'Die neuronale Engine braucht die App (nicht die Web-Version) – hier wird die Melodie-Engine verwendet.';

  @override
  String get transcribeNeuralPitch => 'Neuronale Tonhöhe (CREPE)';

  @override
  String get transcribeWholeSong => 'Ganzer Song (in Stimmen trennen)';

  @override
  String get transcribeWholeSongHint =>
      'Teilt den Mix in Stimmen und notiert jede einzeln';

  @override
  String transcribeSongResult(int count) {
    return '$count Stimmen';
  }

  @override
  String get transcribeSaveSongBook => 'Im Liederbuch speichern';

  @override
  String get transcribeSongSaved => 'Im Liederbuch gespeichert';

  @override
  String transcribeResult(int count, int bpm) {
    return '$count Noten · $bpm BPM';
  }

  @override
  String transcribeEngineUsed(String engine) {
    return 'Engine: $engine';
  }

  @override
  String get transcribeOpenSongBook => 'Im Liederbuch öffnen';

  @override
  String get transcribeOpenScore => 'Im Noten-Editor öffnen';

  @override
  String get transcribeOpenTab => 'Im Tab-Editor öffnen';

  @override
  String get transcribeNoNotes =>
      'Keine Noten gefunden – versuche eine klarere Solo-Aufnahme.';

  @override
  String transcribeError(String message) {
    return 'Konnte nicht notieren: $message';
  }

  @override
  String get dawTitle => 'Audio-Editor';

  @override
  String get dawAddBeat => 'Beat hinzufügen';

  @override
  String get dawAddSample => 'Sample hinzufügen';

  @override
  String get dawAddTune => 'Melodie hinzufügen';

  @override
  String get dawAddMusic => 'Musik hinzufügen (Lied / Import)';

  @override
  String get musicPickerTitle => 'Musik hinzufügen';

  @override
  String get musicPickerImport =>
      'Datei importieren (MIDI · MusicXML · ABC · GP · MEI · kern · MuseScore)';

  @override
  String get musicPickerBuiltin => 'Liederbuch';

  @override
  String get musicPickerYours => 'Deine Lieder';

  @override
  String get musicPickerEmpty =>
      'Noch keine gespeicherten Lieder — importiere eine Datei oder füge welche im Liederbuch hinzu.';

  @override
  String get musicPickerFailed => 'Musikdatei konnte nicht gelesen werden.';

  @override
  String get musicPickerCatalog => 'Online-Katalog durchsuchen';

  @override
  String get musicPickerCatalogEmpty => 'Keine Online-Noten gefunden.';

  @override
  String get musicPickerSearchHint => 'Titel oder Komponist suchen';

  @override
  String get musicPickerByTitle => 'Nach Titel';

  @override
  String get musicPickerByMelody => 'Nach Melodie';

  @override
  String get musicPickerSingIt => 'Sing oder summ sie';

  @override
  String get musicPickerFindThisTune => 'Welches Stück ist das?';

  @override
  String get musicPickerFindTuneTooShort =>
      'Noch zu wenige Töne, um nach einem Stück zu suchen.';

  @override
  String get musicPickerStopSinging => 'Stoppen und suchen';

  @override
  String get musicPickerListening => 'Ich höre zu — sing den Anfang…';

  @override
  String get musicPickerMicFailed =>
      'Das Mikrofon konnte nicht genutzt werden.';

  @override
  String musicPickerMelodyHint(int count) {
    return 'Tippe die ersten Töne der Melodie. Egal in welcher Tonart — wir vergleichen den Verlauf, nicht die Tonhöhe. ($count Stücke durchsuchbar.)';
  }

  @override
  String get dawInsertMusicTitle => 'Wie soll diese Musik ankommen?';

  @override
  String get dawInsertMusicSymbolic => 'Noten';

  @override
  String get dawInsertMusicRendered => 'Gerendert';

  @override
  String get dawInsertMusicSymbolicHint =>
      'Als Noten behalten — bearbeitbar, neu instrumentierbar, folgt dem Tempo.';

  @override
  String get dawInsertMusicRenderedHint =>
      'Jetzt zu festem Audio rendern. Du kannst es später wieder zu Noten auftauen.';

  @override
  String get dawInsertMusicTempo => 'Tempo';

  @override
  String get dawInsertMusicConfirm => 'Zur Timeline hinzufügen';

  @override
  String get musicPickerNoMatch =>
      'Dazu passt nichts. Versuch einen Komponistennamen oder einen Teil des Titels.';

  @override
  String get musicPickerCatalogFailed => 'Katalog nicht erreichbar.';

  @override
  String get dawAddClip => 'Clip hinzufügen';

  @override
  String get dawAddToTimeline => 'Zur Timeline hinzufügen';

  @override
  String get dawAddFromLibrary => 'Aus der Klangbibliothek';

  @override
  String get dawImportAudioFile => 'Audiodatei importieren';

  @override
  String get dawAddFx => 'FX erzeugen (Sound Lab)';

  @override
  String get dawAddVoice => 'Stimme formen (Voice Lab)';

  @override
  String get dawExtractSample => 'Aus Modul / Paket extrahieren';

  @override
  String get dawAddFromCatalog => 'Aus dem Asset-Katalog';

  @override
  String get dawTrackInstrument => 'Spur-Instrument…';

  @override
  String get dawEffect => 'Effekt';

  @override
  String get dawEffectNone => 'Keiner';

  @override
  String get dawEffectReverb => 'Hall';

  @override
  String get dawEffectEcho => 'Echo';

  @override
  String get dawVoiceShaping => 'Stimmformung';

  @override
  String get dawEffectVoiceChipmunk => 'Chipmunk';

  @override
  String get dawEffectVoiceDeep => 'Tief';

  @override
  String get dawEffectVoiceRobot => 'Roboter';

  @override
  String get dawEffectVoiceRadio => 'Radio';

  @override
  String get dawInstrument => 'Instrument';

  @override
  String get dawOpenInEditor => 'Im Editor öffnen';

  @override
  String get scoreRouterTitle => 'Diese Musik öffnen in…';

  @override
  String get dawInstrumentDefault => 'Standardklang';

  @override
  String dawInstrumentSet(String name) {
    return 'Klingt durch $name';
  }

  @override
  String get dawEmpty =>
      'Deine Spuren sind bereit — tippe auf „Clip hinzufügen“, um einen Beat, eine Melodie, ein Sample oder einen Effekt einzufügen, dann drücke Play.';

  @override
  String get dawSend => 'Zum Audio-Editor';

  @override
  String get dawSent => 'Zum Audio-Editor hinzugefügt';

  @override
  String get drumkitBars => 'Takte';

  @override
  String get drumkitSounds => 'Klänge';

  @override
  String get drumkitDefaultSound => 'Standard-Drum';

  @override
  String get drumkitChangeSound => 'Klang ändern';

  @override
  String get drumkitDone => 'Fertig — zurück ans Loop Studio';

  @override
  String get loopMixerEditDrumsInKit =>
      'Drums auf den Drum-Kit-Pads bearbeiten';

  @override
  String get drumkitResetSound => 'Auf Standard zurücksetzen';

  @override
  String get drumkitSoundUnavailable =>
      'Für diesen Klang muss erst sein SoundFont geladen werden';

  @override
  String get drumkitPresets => 'Vorlagen';

  @override
  String get drumkitPresetsTitle => 'Groove wählen';

  @override
  String get beatShare => 'Beat teilen';

  @override
  String get beatLoadShared => 'Geteilten laden';

  @override
  String get beatShared =>
      'Beat geteilt — im Loop-Mixer, Tracker oder Looper laden';

  @override
  String get beatLoaded => 'Geteilten Beat geladen';

  @override
  String get tuneShare => 'Melodie kopieren';

  @override
  String get tuneLoadShared => 'Melodie einfügen';

  @override
  String get tuneShared =>
      'Melodie kopiert — füge sie im Loop-Mixer, Tracker oder einem anderen Editor ein';

  @override
  String get tuneLoaded => 'Kopierte Melodie eingefügt';

  @override
  String dawBpm(int n) {
    return '$n BPM';
  }

  @override
  String get dawTempoUp => 'Schneller';

  @override
  String get dawTempoDown => 'Langsamer';

  @override
  String get dawAddTrack => 'Spur hinzufügen';

  @override
  String get dawLaneToTracker => 'Spur im erweiterten Tracker öffnen…';

  @override
  String get dawLaneCopyTitle => 'Kopie dieser Spur öffnen?';

  @override
  String get dawLaneCopyLosses =>
      'Der Tracker spielt ein Stereo-Sample ab Zeitnull. Pausen, Zuschnitte und Automation sind eingerechnet. Sends und Master-Effekte werden nur für diese Spur und ohne Summenlimiter berechnet. Der Pegel kann sich ändern.\n\nClips, Noten, Routing und Tempowechsel lassen sich nicht mehr einzeln bearbeiten. Das Raster nutzt das gerundete Anfangstempo. Am Ende kann Stille dazukommen. Die Originalspur bleibt hier.';

  @override
  String get dawLaneOpenCopy => 'Kopie öffnen';

  @override
  String get dawLaneNewScore => 'Neuer Notenclip…';

  @override
  String get dawLaneCopyFailed =>
      'Spur konnte nicht gerendert werden. Prüfe, ob sie hörbar ist, oder kürze sie.';

  @override
  String get dawTrackTitle => 'Spur';

  @override
  String get dawTrackName => 'Name';

  @override
  String get dawRenameTrack => 'Umbenennen';

  @override
  String get dawRemoveTrack => 'Spur entfernen';

  @override
  String get dawRename => 'Umbenennen';

  @override
  String get dawCancel => 'Abbrechen';

  @override
  String get dawSaveProject => 'Projekt speichern';

  @override
  String get dawOpenProject => 'Projekt öffnen';

  @override
  String get dawProjectSaved => 'Projekt gespeichert';

  @override
  String get dawProjectSaveFailed => 'Projekt konnte nicht gespeichert werden';

  @override
  String get dawProjectOpenFailed => 'Projekt konnte nicht geöffnet werden';

  @override
  String get dawMergeAll => 'Alles zusammenführen';

  @override
  String get dawMerged => 'Zu einer Audiospur zusammengeführt';

  @override
  String get dawDuplicate => 'Duplizieren';

  @override
  String get dawSplit => 'Teilen';

  @override
  String get dawReverse => 'Rückwärts';

  @override
  String get dawNormalize => 'Normalisieren';

  @override
  String get dawInvertPhase => 'Phase umkehren';

  @override
  String get dawRemoveDc => 'Gleichanteil entfernen';

  @override
  String get dawTrimSilence => 'Stille abschneiden';

  @override
  String get dawAmplify => 'Verstärken…';

  @override
  String get dawAmplifyApply => 'Anwenden';

  @override
  String get dawRangeEdit => 'Bereich bearbeiten';

  @override
  String get dawRangeSilence => 'Bereich löschen';

  @override
  String get dawRangeCrop => 'Auf Bereich zuschneiden';

  @override
  String get dawStatsClipping => 'Übersteuerung!';

  @override
  String get dawGenerate => 'Erzeugen…';

  @override
  String get dawFrequency => 'Frequenz';

  @override
  String get dawLength => 'Länge';

  @override
  String get dawLevel => 'Pegel';

  @override
  String get dawShapeSine => 'Sinuston';

  @override
  String get dawShapeSquare => 'Rechteckton';

  @override
  String get dawShapeSaw => 'Sägezahnton';

  @override
  String get dawShapeTriangle => 'Dreieckston';

  @override
  String get dawShapeWhiteNoise => 'Weißes Rauschen';

  @override
  String get dawShapePinkNoise => 'Rosa Rauschen';

  @override
  String get dawShapeSilence => 'Stille';

  @override
  String get dawZoomIn => 'Vergrößern';

  @override
  String get dawZoomOut => 'Verkleinern';

  @override
  String get dawZoomFit => 'Einpassen';

  @override
  String get dawMarkers => 'Marker';

  @override
  String get dawAddMarker => 'Marker setzen';

  @override
  String get dawMarkerName => 'Name';

  @override
  String get dawPreviousMarker => 'Vorheriger Marker';

  @override
  String get dawNextMarker => 'Nächster Marker';

  @override
  String get dawClearMarkers => 'Alle Marker löschen';

  @override
  String get dawDelete => 'Löschen';

  @override
  String get dawClose => 'Schließen';

  @override
  String get dawMoveToLane => 'In Spur verschieben';

  @override
  String get dawCurveHint =>
      'Punkt ziehen zum Formen · tippen zum Hinzufügen · halten zum Entfernen';

  @override
  String get dawExportBlocked => 'Export nicht möglich';

  @override
  String get licenseCannotExport => 'Export nicht möglich';

  @override
  String get licenseTermsTitle => 'Lizenzbedingungen';

  @override
  String get licenseCannotInclude => 'Kann nicht enthalten sein';

  @override
  String get licenseAgreeAndExport => 'Zustimmen und exportieren';

  @override
  String get dawExportFullMix => 'Gesamter Mix';

  @override
  String get dawExportStemsAll => 'Alle einzeln';

  @override
  String get dawExportStemsSelected => 'Auswahl einzeln';

  @override
  String dawExportTrackOnly(String track) {
    return 'Nur: $track';
  }

  @override
  String get dawSpectrogram => 'Spektrum';

  @override
  String get dawSpectrogramEmpty => 'Nichts anzuzeigen';

  @override
  String get dawRecord => 'Aufnehmen';

  @override
  String get dawRecording => 'Nimmt auf…';

  @override
  String get dawRecordFailed => 'Aufnahme nicht möglich — Mikrofon prüfen';

  @override
  String get dawSlower => 'Langsamer';

  @override
  String get dawFaster => 'Schneller';

  @override
  String get dawFreeze => 'In Audio umwandeln';

  @override
  String get dawFrozen => 'In eine Audiospur umgewandelt';

  @override
  String get dawEditHistory => 'Änderungsverlauf';

  @override
  String get dawUndo => 'Rückgängig';

  @override
  String get dawRedo => 'Wiederholen';

  @override
  String get dawGain => 'Lautstärke';

  @override
  String get dawFadeIn => 'Einblenden';

  @override
  String get dawTrimStart => 'Anfang beschneiden';

  @override
  String get dawTrimEnd => 'Ende beschneiden';

  @override
  String get dawFadeOut => 'Ausblenden';

  @override
  String get dawRemoveClip => 'Entfernen';

  @override
  String get dawLoop => 'Schleife';

  @override
  String get dawSnap => 'Am Raster ausrichten';

  @override
  String get dawHelpTooltip => 'Anleitung';

  @override
  String get dawHelpTitle => 'Audio-Editor – Anleitung';

  @override
  String get dawHelpIntro =>
      'Der Audio-Editor ist ein Mehrspur-Studio: Lege Clips auf Spuren übereinander, bearbeite sie, füge Effekte hinzu und spiele dann ab oder exportiere. Tippe auf einen Clip, um ihn zu bearbeiten.';

  @override
  String get dawHelpToolbarTitle => 'Obere Werkzeugleiste';

  @override
  String get dawHelpToolbarBody =>
      'Mache jede Änderung rückgängig oder wiederhole sie. Bei ausgewählten Clips kannst du sie kopieren, ausschneiden, an der Abspielposition einfügen oder über alle Spuren hinweg löschen. Abspielen oder stoppen, Schleife umschalten, am Raster ausrichten umschalten, den Mix exportieren oder alles leeren. „Erzeugen…“ legt einen neuen Ton-, Rausch- oder Stille-Clip auf einer eigenen Spur an, und mit den Zoom-Knöpfen dehnst oder stauchst du die Zeitleiste („Einpassen“ zeigt die ganze Anordnung auf einmal). Wenn du bei eingeschalteter Schleife einen Bereich markierst, wird nur dieser Bereich wiederholt.';

  @override
  String get dawHelpBuildTitle => 'Eine Spur aufbauen';

  @override
  String get dawHelpBuildBody =>
      'Über Clip hinzufügen fügst du einen Klang ein: ein Sample aus der Klangbibliothek, eine importierte Audiodatei, ein Lied oder eine Partitur (Musik hinzufügen), ein Sample aus einem Modul oder Pack oder einen fertigen Beat bzw. Groove. Spur hinzufügen erstellt eine neue Spur; ziehe einen Clip entlang der Spur, um ihn zeitlich zu verschieben.';

  @override
  String get dawHelpClipsTitle => 'Einen Clip bearbeiten';

  @override
  String get dawHelpClipsBody =>
      'Tippe auf einen Clip, um seinen Inspektor zu öffnen: Lautstärke einstellen, ein- und ausblenden, Anfang und Ende beschneiden, an der Abspielposition teilen, duplizieren, umkehren, Tempo ändern (langsamer oder schneller), in den nächsten Clip überblenden, zu einer reinen Audioaufnahme einfrieren oder entfernen. Über das kleine Kästchen auf einem Clip wählst du mehrere für Sammelaktionen aus.';

  @override
  String get dawHelpFxTitle => 'Effekte und Mischung';

  @override
  String get dawHelpFxBody =>
      'Effekte liegen in Ketten auf vier Ebenen: einem einzelnen Clip, einer ganzen Spur, einem Bus oder dem Master-Ausgang. Füge Effekte wie Hall, Delay, Kompressor, Gate, Chorus, Panorama oder Gain hinzu und automatisiere jeden Regler mit Stützpunkten über die Zeit. Jede Spur hat eigene Lautstärke und Panorama.';

  @override
  String get dawHelpRoundTripTitle => 'Verknüpfte Editoren';

  @override
  String get dawHelpRoundTripBody =>
      'Ein Musik-Clip (mit Noten-Symbol) bleibt mit den Noten-Editoren verknüpft. Im Editor öffnen bringt ihn in die Partitur- oder Tabulatur-Werkstatt; wenn du dort An Audio-Editor senden wählst, wird genau dieser Clip aktualisiert. Du kannst ihn auch einmalig an den erweiterten Tracker senden.';

  @override
  String get dawHelpShortcutsTitle => 'Tastenkürzel';

  @override
  String get dawHelpShortcutsBody =>
      'Mit Tastatur: Leertaste startet/stoppt; Entf löscht die ausgewählten Clips.';

  @override
  String get helpTooltip => 'Hilfe für diesen Bildschirm';

  @override
  String get helpHomeTitle => 'Überblick';

  @override
  String get helpHomeBody =>
      '• Lernen: Jede Spielkarte übt eine Fertigkeit.\n• Erstellen: Partitur-Workshop, Tab-Workshop, Tracker, Loop Studio und Audio-Editor öffnen sich über das Autoren-Menü (Klavier-Symbol).\n• Werkzeuge: Transkription, Stimmer, Sound Lab, Bibliothek und Songbuch findest du daneben.\n• Das ? auf jedem Bildschirm erklärt ihn; dieser erklärt die App.';

  @override
  String get helpTabTitle => 'Gitarren-Tab';

  @override
  String get helpTabBody =>
      '• Tippe eine Bund-Zelle und gib eine Bundnummer ein, oder nutze das Keypad.\n• Die Notenwerte-Leiste setzt die Länge; Buchstaben fügen Noten am Cursor ein.\n• Patterns und Akkorde fügen fertiges Material ein.\n• Stimmung und Kapodaster ändern, wie die Saiten klingen.\n• Das Mikrofon nimmt eine Performance aufs Raster auf.\n• Notation zeigt das System über dem Tab; Export speichert MusicXML, MIDI oder PDF.';

  @override
  String get helpTranscribeTitle => 'Transkription';

  @override
  String get helpTranscribeBody =>
      '• Importiere eine Audiodatei oder nimm über das Mikrofon auf.\n• Monophon passt zu einer Stimme oder Linie; polyphon zu Akkorden und Klavier.\n• Die Engine-Liste ist das Modell: CREPE/RMVPE verfolgen die Tonhöhe, Basic Pitch/MT3/CrispASR finden Noten.\n• Die Voreinstellungen sind ein guter Start; beim ersten Einsatz lädt ein Modell ggf. herunter.\n• Öffne das Ergebnis im Partitur- oder Tab-Workshop zum Bearbeiten.';

  @override
  String get helpPracticeTitle => 'Mit deinem Song üben';

  @override
  String get helpPracticeBody =>
      '• Wähle einen Song; die App trennt ihn in Stimmen (Gesang, Schlagzeug, Bass, Rest).\n• Wähle einen Separator: schneller oder höhere Qualität.\n• Stimmen stummschalten/solo, Abschnitt loopen und verlangsamen.\n• Songs über 10 Minuten werden auf dem Handy abgelehnt, um Speicher zu begrenzen.';

  @override
  String get helpTrackerTitle => 'Tracker';

  @override
  String get helpTrackerBody =>
      '• Zeilen sind Zeit; die Spalten sind Kanäle.\n• In der Notenspalte A–G und dann eine Oktavziffer tippen.\n• Instrument-Spalte: Nummer aus dem Instrumenten-Pool. Effekt-Spalte: Befehl + 2 Hex-Ziffern.\n• Lange auf eine Zelle oder Spaltenüberschrift drücken für Block- und Kanalmenüs.\n• Leertaste spielt ab dem Cursor; die Werkzeugleiste setzt Tempo und Edit-Schritt.';

  @override
  String get helpPerformTitle => 'Auftritt';

  @override
  String get helpPerformBody =>
      '• Die Transportleiste spielt, pausiert und nimmt auf.\n• Der Zähler zeigt Takte und Schläge.\n• Aufnahme erfasst, was du spielst; Stopp beendet den Take.\n• Stimmen vor der Aufnahme im Mixer ausbalancieren.';

  @override
  String get helpChartTitle => 'Chart-Editor';

  @override
  String get helpChartBody =>
      '• Zwischen jedem | steht ein Takt; zwei Akkorde teilen einen Takt.\n• % oder ein leerer Takt hält den vorigen Akkord.\n• [A] beginnt einen Abschnitt; [A] x2 wiederholt ihn.\n• Das Tonart-Menü setzt die Tonart; Transponieren verschiebt das ganze Chart.\n• Übungsloop spielt das Chart mit der Begleitband.';

  @override
  String get helpSoundLabTitle => 'Sound Lab';

  @override
  String get helpSoundLabBody =>
      '• Wähle eine Stimme oder ein Sample und forme sie mit den Reglern.\n• Vorschau spielt den aktuellen Klang.\n• In „Meine Instrumente“ speichern, um sie in Partituren und Loops zu nutzen.';

  @override
  String get helpVoiceLabTitle => 'Voice Lab';

  @override
  String get helpVoiceLabBody =>
      '• Wähle eine neurale Stimme; beim ersten Einsatz lädt ein kleines Modell.\n• Text eingeben und über die gewählte Stimme vorhören.\n• Tempo und Tonhöhe ändern den Vortrag.\n• Stimme für Lektionen und Erzählung speichern.';

  @override
  String get helpSongBookTitle => 'Songbuch';

  @override
  String get helpSongBookBody =>
      '• Tippe auf ein Lied, um es abzuspielen.\n• Wähle Kopie bearbeiten neben einem mitgelieferten Stück oder im ⋮-Menü eines gespeicherten Lieds. Speichern legt einen neuen Eintrag an.\n• Über den Schulhut findest du Unterrichtsstücke nach Titel oder Melodie.\n• Teile MusicXML- oder MXL-Dateien, damit die Quellenangaben bei den Stimmen bleiben.';

  @override
  String get helpLibraryTitle => 'Bibliothek';

  @override
  String get helpLibraryBody =>
      '• Durchsuche mitgelieferte Songs, Übungen und Soundfonts.\n• Nach Quelle oder Tag filtern.\n• Antippen hört vor und öffnet.\n• Lizenzhinweise erklären, was du teilen darfst.';

  @override
  String get helpMixerTitle => 'Mixer';

  @override
  String get helpMixerBody =>
      '• Jede Spur hat Pegel und Panorama.\n• Buses bündeln Spuren; Sends speisen Effekte.\n• Master setzt den Endpegel.\n• Solo und Mute isolieren eine Stimme.';

  @override
  String get helpSetlistTitle => 'Setlist';

  @override
  String get helpSetlistBody =>
      '• Songs in Spielreihenfolge hinzufügen.\n• Ziehen zum Umsortieren.\n• Start beginnt das Set; am Ende rückt der nächste Song nach.\n• Die Set-Länge schätzt die Zeit.';

  @override
  String get helpGigTitle => 'Bühnenmodus';

  @override
  String get helpGigBody =>
      '• Große, gut lesbare Bedienelemente für die Bühne.\n• Wischen oder tippen, um zwischen Songs zu wechseln.\n• Auto-Weiter folgt der Setlist.\n• Der Bildschirm bleibt aktiv.';

  @override
  String get helpTunerTitle => 'Stimmer';

  @override
  String get helpTunerBody =>
      '• Stelle den Kammerton und die Toleranz in Cent ein.\n• Wähle eine Saite und tippe auf „Ton spielen“. Ohne Auswahl hörst du A4.\n• Das Mikrofon pausiert während des Tons und schaltet sich danach wieder ein, wenn es vorher aktiv war.\n• Die Kurve zeigt die letzten fünf Sekunden. Für den Prozentwert zählen nur erkannte Töne.';

  @override
  String get helpSampleTitle => 'Sample-Extraktor';

  @override
  String get helpSampleBody =>
      '• Lade einen Song oder ein Sample.\n• Ziehe die Griffe für Anfang und Ende.\n• Loop hört die Auswahl vor.\n• Speichern schreibt ein neues Sample oder einen Soundfont-Eintrag.';

  @override
  String get helpImportTitle => 'Import';

  @override
  String get helpImportBody =>
      '• Datei wählen: MusicXML, MIDI, ABC, MuseScore, GP, LilyPond und mehr.\n• Fotos von Noten nutzen OMR; beim ersten Mal lädt ein Modell.\n• Lizenziertes Material ist markiert; Exportregeln werden angezeigt.\n• Das Ergebnis öffnet im Partitur- oder Tab-Workshop.';

  @override
  String get dawClipLinked => 'Mit Editor verknüpft';

  @override
  String get dawClipLinkedHint =>
      'Aus der Partitur- oder Tabulatur-Werkstatt zurückgesendete Änderungen aktualisieren diesen Clip direkt.';

  @override
  String get dawCopyClips => 'Ausgewählte Clips kopieren';

  @override
  String get dawCutClips => 'Ausgewählte Clips ausschneiden';

  @override
  String get dawPasteClips => 'Clips an der Abspielposition einfügen';

  @override
  String get dawDeleteClips => 'Ausgewählte Clips löschen';

  @override
  String get dawMoreActions => 'Weitere Aktionen';

  @override
  String get drumkitTitle => 'Schlagzeug';

  @override
  String get drumkitRecord => 'Aufnehmen';

  @override
  String get drumkitStopRecording => 'Aufnahme stoppen';

  @override
  String get drumkitBeatbox => 'Beatbox';

  @override
  String get drumkitStopListening => 'Stopp';

  @override
  String get drumkitBeatboxNothing => 'Nichts gehört — beatboxe lauter.';

  @override
  String get drumkitSave => 'Ins Liederbuch';

  @override
  String get drumkitExport => 'Exportieren';

  @override
  String get drumkitSaveTitle => 'Benenne deinen Beat';

  @override
  String get drumkitDefaultName => 'Mein Beat';

  @override
  String get drumkitSaved => 'Im Liederbuch gespeichert';

  @override
  String get drumkitStraight => 'Gerade';

  @override
  String get drumkitSwing => 'Swing';

  @override
  String get drumkitKick => 'Bass';

  @override
  String get drumkitSnare => 'Snare';

  @override
  String get drumkitHat => 'Hi-Hat';

  @override
  String get drumkitOpenHat => 'Offene Hi-Hat';

  @override
  String get drumkitClap => 'Klatschen';

  @override
  String get drumkitTom => 'Tom';

  @override
  String get drumkitRim => 'Rim';

  @override
  String get drumkitCowbell => 'Kuhglocke';

  @override
  String get drumkitCrash => 'Crash';

  @override
  String get drumkitRide => 'Ride';

  @override
  String get drumkitLowTom => 'Tiefes Tom';

  @override
  String get drumkitHighTom => 'Hohes Tom';

  @override
  String get tabWorkshopTitle => 'Gitarren-Tabulatur';

  @override
  String get tabImport => 'Datei öffnen';

  @override
  String get tabRig => 'Gitarren-Setup';

  @override
  String get tabRigNone => 'Clean (ohne Effekte)';

  @override
  String get tabRigHint =>
      'Effekte nur für diese Spur — die Begleitung kann verzerren, während die Melodie fuzzt.';

  @override
  String get tabMenu => 'Tab-Editor-Menü';

  @override
  String get tabTuning => 'Stimmung';

  @override
  String get tabCapo => 'Kapodaster';

  @override
  String get tabShowStandard => 'Notenschrift';

  @override
  String get tabTempo => 'Tempo';

  @override
  String get tabMic => 'Einspielen (Mikrofon)';

  @override
  String get tabMicDenied => 'Mikrofon-Berechtigung wird benötigt';

  @override
  String get tabMicFailed => 'Mikrofon konnte nicht gestartet werden';

  @override
  String get tabTracks => 'Spuren';

  @override
  String get tabAddTrack => 'Spur hinzufügen';

  @override
  String get tabRemoveTrack => 'Spur entfernen';

  @override
  String get tabOpenSongBook => 'Aus Liederbuch öffnen';

  @override
  String get tabOpenWorkshop => 'In Noten-Werkstatt öffnen';

  @override
  String get soundLabTitle => 'Klanglabor';

  @override
  String get soundLabPlay => 'Abspielen';

  @override
  String get soundLabExport => 'WAV exportieren';

  @override
  String get soundLabShare => 'Teilen-Code kopieren';

  @override
  String get soundLabRandomize => 'Zufall';

  @override
  String get soundLabMutate => 'Verändern';

  @override
  String get soundLabSetA => 'Schnappschuss A';

  @override
  String get soundLabSetB => 'Schnappschuss B';

  @override
  String get soundLabMorphHint =>
      'Zwei Klänge in A und B ablegen, dann dazwischen überblenden.';

  @override
  String get soundLabCopied => 'Teilen-Code kopiert';

  @override
  String get soundLabExportFailed => 'Export fehlgeschlagen';

  @override
  String soundLabSavedTo(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get soundLabSaveTitle => 'Speichern…';

  @override
  String get soundLabSaveRecipe => 'Rezept speichern (Meine Klänge)';

  @override
  String get soundLabToSamples => 'Als Sample speichern (Meine Samples)';

  @override
  String get soundLabSfxName => 'Sample-Name';

  @override
  String get soundLabMyTitle => 'Meine Klänge';

  @override
  String get soundLabSaveName => 'Name';

  @override
  String get soundLabCancel => 'Abbrechen';

  @override
  String get soundLabSave => 'Speichern';

  @override
  String get soundLabDelete => 'Löschen';

  @override
  String soundLabDefaultName(int n) {
    return 'Klang $n';
  }

  @override
  String soundLabSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String get soundLabMyEmpty =>
      'Noch keine gespeicherten Klänge. Erstelle einen und tippe auf das Lesezeichen.';

  @override
  String get soundLabSquare => 'Rechteck';

  @override
  String get soundLabSaw => 'Säge';

  @override
  String get soundLabSine => 'Sinus';

  @override
  String get soundLabNoise => 'Rauschen';

  @override
  String get soundLabPitch => 'Tonhöhe';

  @override
  String get soundLabSlide => 'Gleiten';

  @override
  String get soundLabAttack => 'Anschlag';

  @override
  String get soundLabHold => 'Halten';

  @override
  String get soundLabFade => 'Ausklang';

  @override
  String get soundLabPunch => 'Wucht';

  @override
  String get soundLabBuzz => 'Schnarren';

  @override
  String get soundLabWobble => 'Wobbeln';

  @override
  String get soundLabBright => 'Hell';

  @override
  String get soundLabCrunch => 'Verzerrung';

  @override
  String get soundLabEcho => 'Echo';

  @override
  String get voiceLabTitle => 'Stimmlabor';

  @override
  String get voiceLabPlay => 'Abspielen';

  @override
  String get voiceLabUndo => 'Rückgängig';

  @override
  String get voiceLabRedo => 'Wiederholen';

  @override
  String get voiceLabSurprise => 'Überrasch mich';

  @override
  String get voiceLabExport => 'WAV exportieren';

  @override
  String get voiceLabRecord => 'Aufnehmen';

  @override
  String get voiceLabLoad => 'Audio laden';

  @override
  String get voiceLabHint =>
      'Nimm deine Stimme auf oder lade einen Klang, dann verwandle ihn.';

  @override
  String get voiceLabCharacter => 'Charakter';

  @override
  String get voiceLabPitch => 'Tonhöhe';

  @override
  String get voiceLabSpeed => 'Tempo';

  @override
  String get voiceLabTremolo => 'Wobbeln';

  @override
  String get voiceLabGate => 'Gate';

  @override
  String get voiceLabReverb => 'Hall';

  @override
  String get voiceLabAlien => 'Alien';

  @override
  String get voiceLabCrunch => 'Verzerrung';

  @override
  String get voiceLabEcho => 'Echo';

  @override
  String get voiceLabNoMic => 'Mikrofon-Berechtigung wird benötigt';

  @override
  String get voiceLabRecordFailed => 'Aufnahme fehlgeschlagen';

  @override
  String get voiceLabExportFailed => 'Export fehlgeschlagen';

  @override
  String voiceLabSavedTo(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get voiceLabSaveTitle => 'In Meine Samples speichern';

  @override
  String get voiceLabMyTitle => 'Meine Samples';

  @override
  String get voiceLabSaveName => 'Name';

  @override
  String get voiceLabCancel => 'Abbrechen';

  @override
  String get voiceLabSave => 'Speichern';

  @override
  String get voiceLabDelete => 'Löschen';

  @override
  String voiceLabDefaultName(int n) {
    return 'Stimme $n';
  }

  @override
  String get voiceLabMyEmpty =>
      'Noch keine gespeicherten Samples. Bearbeite eine Stimme und tippe auf das Lesezeichen.';

  @override
  String get sampleExtractTitle => 'Sample-Extraktor';

  @override
  String get sampleExtractOpen => 'Module öffnen…';

  @override
  String get sampleExtractHint =>
      'Öffne eine oder mehrere Tracker-Module (.mod, .xm, .s3m, .it), um ihre Samples zu extrahieren. Du kannst jedes vorhören, als WAV exportieren oder zu Meine Samples hinzufügen.\n\nVerwende nur Dateien, für die du die Rechte hast — die App macht keine Lizenzaussage über die Samples eines Moduls.';

  @override
  String sampleExtractCount(int n) {
    return '$n Samples';
  }

  @override
  String sampleExtractLibrary(int n) {
    return 'Meine Samples: $n';
  }

  @override
  String sampleExtractMeta(String module, String secs) {
    return '$module · ${secs}s';
  }

  @override
  String get sampleExtractBrowsePacks => 'Freie Pakete durchsuchen';

  @override
  String get samplePackSearch => 'Instrumente suchen…';

  @override
  String get samplePackHint =>
      'Freie Instrument-Sample-Pakete. Es werden nur Pakete mit eindeutig freier Lizenz gelistet — Unklares wird ausgeblendet.';

  @override
  String get samplePackEmpty => 'Keine Pakete gefunden';

  @override
  String get mySamplesTitle => 'Meine Samples';

  @override
  String get myInstrumentsTitle => 'Meine Instrumente';

  @override
  String get myInstrumentsEmpty =>
      'Noch keine Instrumente. Forme eine Stimme und tippe „Als Instrument speichern“.';

  @override
  String get myInstrumentsAudition => 'Note spielen';

  @override
  String get myInstrumentsPlay => 'Spielen';

  @override
  String get instrumentPlayOctaveDown => 'Oktave runter';

  @override
  String get instrumentPlayOctaveUp => 'Oktave hoch';

  @override
  String get instrumentPlayHint =>
      'Tippe die Tasten, um dein Instrument zu spielen.';

  @override
  String get myInstrumentsDelete => 'Löschen';

  @override
  String get soundLibraryBrowseCatalog => 'Katalog durchsuchen';

  @override
  String get catalogNotInstallable =>
      'Installation nur in der App (Samples werden auf dem Gerät gespeichert) – Quelle zum Ansehen öffnen';

  @override
  String get catalogInstallInstrument => 'Instrument installieren';

  @override
  String get catalogInstalling => 'Samples werden geladen…';

  @override
  String catalogInstrumentInstalled(int n) {
    return 'Installiert ($n Dateien)';
  }

  @override
  String get catalogInstallUnplayable =>
      'Geladen, aber die Samples sind noch nicht abspielbar (FLAC folgt).';

  @override
  String get catalogKindAll => 'Alle';

  @override
  String get catalogKindSoundFonts => 'SoundFonts';

  @override
  String get catalogKindInstruments => 'Instrumente';

  @override
  String get catalogKindSamples => 'Samples';

  @override
  String get catalogKindModules => 'Module';

  @override
  String get catalogKindSongs => 'Lieder';

  @override
  String get catalogLicenseAll => 'Alle Lizenzen';

  @override
  String get catalogOpenInTracker => 'Im Tracker öffnen';

  @override
  String get catalogAudition => 'Anhören & Preset wählen';

  @override
  String get catalogAddToLibrary => 'Zur Bibliothek';

  @override
  String get catalogInsertInAudioTrack => 'In Audiospur einfügen';

  @override
  String get catalogPlay => 'Spielen';

  @override
  String get catalogOpenSource => 'Quellseite';

  @override
  String get catalogAdded => 'Zur Bibliothek hinzugefügt';

  @override
  String catalogItemCount(int n) {
    return '$n Einträge';
  }

  @override
  String get soundLibraryTitle => 'Klangbibliothek';

  @override
  String get soundLibraryAll => 'Alle';

  @override
  String get soundLibraryCatInstruments => 'Instrumente';

  @override
  String get soundLibraryCatSamples => 'Samples';

  @override
  String get soundLibraryCatFx => 'FX';

  @override
  String get soundLibraryCatSoundfonts => 'SoundFonts';

  @override
  String get soundLibraryCatDrums => 'Drums';

  @override
  String get soundLibraryNewFx => 'Neuer FX';

  @override
  String get soundLibraryFxTitle => 'Soundeffekt erzeugen';

  @override
  String get soundLibraryFxHint =>
      'Wähle einen Typ und tippe auf Speichern, um ihn zur Bibliothek hinzuzufügen.';

  @override
  String get soundLibraryAttribution => 'Nennung erforderlich';

  @override
  String get voiceLabSaveInstrument => 'Als Instrument speichern';

  @override
  String voiceLabInstrumentSaved(String name) {
    return '„$name“ in Meine Instrumente gespeichert';
  }

  @override
  String get voiceLabMyInstruments => 'Meine Instrumente';

  @override
  String get mySamplesEmpty =>
      'Noch keine Samples. Extrahiere welche aus einem Modul oder Paket, oder speichere eine Stimme.';

  @override
  String get mySamplesCredits => 'Credits';

  @override
  String get mySamplesClose => 'Schließen';

  @override
  String get mySamplesImport => 'Datei importieren';

  @override
  String get mySamplesImportFailed => 'Audiodatei konnte nicht gelesen werden.';

  @override
  String get mySamplesPreview => 'Vorhören';

  @override
  String get mySamplesDelete => 'Löschen';

  @override
  String get sampleExtractPreview => 'Vorhören';

  @override
  String get sampleExtractExport => 'WAV exportieren';

  @override
  String get sampleExtractExportFolder => 'Alle in einen Ordner exportieren';

  @override
  String sampleExtractSavedFolder(int n, String dir) {
    return '$n WAVs gespeichert in $dir';
  }

  @override
  String get sampleExtractAdd => 'Zu Meine Samples';

  @override
  String get sampleExtractAddAll => 'Alle zu Meine Samples';

  @override
  String sampleExtractAdded(String name) {
    return '„$name“ hinzugefügt';
  }

  @override
  String sampleExtractAddedAll(int n) {
    return '$n Samples hinzugefügt';
  }

  @override
  String sampleExtractFailed(String files) {
    return 'Konnte nicht gelesen werden: $files';
  }

  @override
  String get tabPasteAscii => 'ASCII-Tab einfügen';

  @override
  String get tabPasteAsciiHint => 'e|--0--3--|\nB|--1-----|\n...';

  @override
  String get tabSongBookEmpty => 'Dein Liederbuch ist leer';

  @override
  String get tabSaveSongBook => 'Ins Liederbuch speichern';

  @override
  String tabSaved(String title) {
    return '„$title“ gespeichert';
  }

  @override
  String get performTitle => 'Live-Looper';

  @override
  String get performPrompt =>
      'Tippe einen Loop an, dann staple weitere darüber. Ebenen stummschalten oder zurücknehmen, während du jammst.';

  @override
  String get performSeedBeat => 'Beat';

  @override
  String get performSeedBass => 'Bass';

  @override
  String get performSeedChords => 'Akkorde';

  @override
  String get performSeedMelody => 'Melodie';

  @override
  String get performEmptyHint => 'Tippe oben einen Loop an, um loszulegen!';

  @override
  String get performPlay => 'Abspielen';

  @override
  String get performStop => 'Stopp';

  @override
  String get performUndo => 'Ebene zurück';

  @override
  String get performRedo => 'Ebene wieder';

  @override
  String get performClear => 'Alles löschen';

  @override
  String get performPlayIn => 'Melodie spielen';

  @override
  String get performPlayInHint =>
      'Tippe die Tasten, um deine Melodie zu spielen — sie wird zu einer neuen Ebene.';

  @override
  String get performTempo => 'Tempo';

  @override
  String get performKey => 'Tonart';

  @override
  String get performLength => 'Länge';

  @override
  String get performFeel => 'Feel';

  @override
  String get performFeelStraight => 'Gerade';

  @override
  String get performFeelSwing => 'Swing';

  @override
  String performBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Takte',
      one: '1 Takt',
    );
    return '$_temp0';
  }

  @override
  String get performSing => 'Part singen';

  @override
  String get performBeatbox => 'Beatbox';

  @override
  String get performRecording => 'Aufnahme… sing oder beatboxe einen Takt';

  @override
  String performCountIn(int count) {
    return 'Achtung… $count';
  }

  @override
  String get performSingNothing =>
      'Ich habe nichts gehört — versuch es nochmal';

  @override
  String get performAccent => 'Dynamik';

  @override
  String get performAccentSoft => 'Leise';

  @override
  String get performAccentNormal => 'Normal';

  @override
  String get performAccentLoud => 'Laut';

  @override
  String get performPickSound => 'Klang wählen';

  @override
  String get performVoiceSample => 'Dein Klang';

  @override
  String get performVoiceSynth => 'Synth-Stimme';

  @override
  String get performPlayInBeat => 'Beat spielen';

  @override
  String get performPlayInBeatHint =>
      'Tippe die Pads, um einen Beat zu spielen — er wird zu einer neuen Ebene.';

  @override
  String get performPadKick => 'Kick';

  @override
  String get performPadSnare => 'Snare';

  @override
  String get performPadHat => 'Hi-Hat';

  @override
  String get performDone => 'Fertig';

  @override
  String get performCancel => 'Abbrechen';

  @override
  String get performTapBeat => 'Tippe ins Raster, um den Beat zu ändern';

  @override
  String get performTapMelody => 'Tippe ins Raster, um die Melodie zu ändern';

  @override
  String get performMute => 'Ebene stumm';

  @override
  String get performUnmute => 'Ebene laut';

  @override
  String get performDrop => 'Drop!';

  @override
  String get performAudioPath => 'Sound-Engine';

  @override
  String get performAudioAuto => 'Auto (beste verfügbare)';

  @override
  String get performAudioClassic => 'Klassisch';

  @override
  String get performAudioRealtime => 'Echtzeit (geringe Latenz)';

  @override
  String get performExport => 'Exportieren / teilen';

  @override
  String get performBounce => 'An Arranger senden';

  @override
  String get performBounceMix => 'Ganze Schleife als ein Clip';

  @override
  String get performBounceLayers => 'Jede Ebene als Clip';

  @override
  String get performBounceName => 'Perform-Schleife';

  @override
  String performBounceDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Clips in „Meine Samples“ gesichert — im Arranger nutzbar',
      one: 'In „Meine Samples“ gesichert — im Arranger nutzbar',
    );
    return '$_temp0';
  }

  @override
  String get performSceneSave => 'Szene sichern';

  @override
  String get performChainPlay => 'Szenen abspielen';

  @override
  String get performChainStop => 'Stopp';

  @override
  String performSceneLabel(int number, int active) {
    return 'Szene $number · $active an';
  }

  @override
  String get tabUndo => 'Rückgängig';

  @override
  String get tabRedo => 'Wiederholen';

  @override
  String get tabPlay => 'Abspielen';

  @override
  String get tabCountIn => 'Einzähler';

  @override
  String get tabClear => 'Leeren';

  @override
  String get tabDuration => 'Notenlänge';

  @override
  String get tabClearCell => 'Löschen';

  @override
  String get tabAddColumn => 'Schritt hinzufügen';

  @override
  String get tabRemoveColumn => 'Schritt entfernen';

  @override
  String get tabDuplicateBar => 'Takt duplizieren';

  @override
  String get tabTranspose => 'Tonart';

  @override
  String get tabTransposeUp => 'Einen Halbton höher';

  @override
  String get tabTransposeDown => 'Einen Halbton tiefer';

  @override
  String get tabTransposeLimit =>
      'Weiter geht\'s nicht — eine Note fiele vom Griffbrett.';

  @override
  String get tabTechnique => 'Technik';

  @override
  String get tabTechHammer => 'H/P';

  @override
  String get tabTechSlide => 'Slide';

  @override
  String get tabTechBend => 'Bending';

  @override
  String get tabTechVibrato => 'Vibrato';

  @override
  String get tabTechDead => 'Dead ✕';

  @override
  String get tabTechGhost => 'Ghost';

  @override
  String get tabTechHarmonic => 'Flageolett';

  @override
  String get tabChord => 'Akkord';

  @override
  String get tabChordPick => 'Akkord wählen';

  @override
  String get tabChordNone => 'Kein Akkord';

  @override
  String get tabPattern => 'Einfügen…';

  @override
  String get tabPatternChord => 'Akkord';

  @override
  String get tabPatternProgression => 'Abfolge';

  @override
  String get tabPatternRepeat => 'Wiederholen';

  @override
  String get tabPatternScale => 'Tonleiter';

  @override
  String get tabPatternStyle => 'Stil';

  @override
  String get tabPatternStrum => 'Anschlag';

  @override
  String get tabPatternUp => 'Auf';

  @override
  String get tabPatternDown => 'Ab';

  @override
  String get tabPatternUpDown => 'Auf-ab';

  @override
  String get tabPatternDownUp => 'Ab-auf';

  @override
  String get tabPatternTravis => 'Travis';

  @override
  String get tabPatternBoomChuck => 'Wumm-tschak';

  @override
  String get tabPatternStrumEighths => 'Achtel-Schlag';

  @override
  String get tabPatternIsland => 'Island';

  @override
  String get tabPatternRoot => 'Grundton';

  @override
  String get tabPatternScaleType => 'Tonleiter';

  @override
  String get tabPatternOctaves => 'Oktaven';

  @override
  String get tabPatternPosition => 'Lage';

  @override
  String get tabPatternPositionOpen => 'Offen';

  @override
  String get tabPatternPreview => 'Vorhören';

  @override
  String get tabPatternInsert => 'Einfügen';

  @override
  String tabPatternAdded(int count) {
    return '$count Schritte hinzugefügt';
  }

  @override
  String get tabExport => 'Exportieren';

  @override
  String get tabExportGp => 'GP tab (.gp)';

  @override
  String get tabExportMusicXml => 'MusicXML';

  @override
  String get tabExportMidi => 'MIDI';

  @override
  String get tabExportPdf => 'PDF (Druck)';

  @override
  String get tabExportFailed => 'Export fehlgeschlagen';

  @override
  String tabSavedTo(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get tabImportFailed => 'Datei konnte nicht geöffnet werden';

  @override
  String get tabOpenRecording => 'Aufnahme → Tab';

  @override
  String get tabRecordingLoaded => 'Aufnahme in Tabulatur umgewandelt';

  @override
  String get tabNoAudioModel =>
      'Tab-Modell nicht verfügbar (beim ersten Mal ist eine Verbindung nötig)';

  @override
  String get libraryTitle => 'Freie Musik-Bibliotheken';

  @override
  String get librarySaveToMy => 'In Meine Samples speichern';

  @override
  String librarySavedToMy(String name) {
    return '„$name“ in Meine Samples gespeichert';
  }

  @override
  String get librarySearchHint => 'Nach Titel oder Komponist suchen';

  @override
  String get libraryLoadMore => 'Mehr laden';

  @override
  String get librarySearchLyrics => 'Liedtext durchsuchen';

  @override
  String get libraryImport => 'Importieren';

  @override
  String libraryImported(String title) {
    return '„$title“ importiert';
  }

  @override
  String get libraryAlreadyImported => 'Schon in deinem Liederbuch';

  @override
  String get libraryLicenseBlocked =>
      'Dieses Werk ist nicht frei lizenziert – übersprungen';

  @override
  String get libraryImportFailed => 'Import fehlgeschlagen';

  @override
  String get libraryLoadFailed => 'Bibliothek konnte nicht geladen werden';

  @override
  String get libraryRetry => 'Erneut versuchen';

  @override
  String get libraryNoResults => 'Keine Treffer';

  @override
  String get librarySourcesCredits => 'Quellen & Nachweise';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsSubtitle =>
      'Heruntergeladene Daten verwalten & Speicher freigeben';

  @override
  String get downloadsEmpty => 'Noch nichts heruntergeladen.';

  @override
  String downloadsTotal(String size) {
    return '$size gesamt';
  }

  @override
  String get downloadsRemove => 'Entfernen';

  @override
  String downloadsFiles(int n) {
    return '$n Dateien';
  }

  @override
  String downloadsRemoveConfirm(String label) {
    return '$label entfernen? Wird bei Bedarf erneut geladen.';
  }

  @override
  String get downloadsWebNote =>
      'Downloads werden auf dem Gerät verwaltet; im Web wird nichts gespeichert.';

  @override
  String get libraryNoCredits => 'Noch nichts aus einer Bibliothek importiert';

  @override
  String get libraryCreditsSongs => 'Noten & Lieder';

  @override
  String get libraryCreditsSamples => 'Samples';

  @override
  String get libraryCreditsMusicSources => 'Musikquellen';

  @override
  String get libraryCreditsIntro =>
      'Aus freien Musik-Bibliotheken importierte Werke mit ihren Lizenzen.';

  @override
  String get librarySupportDev => 'Entwickler unterstützen';

  @override
  String get trackerPrompt => 'Wähle ein Instrument und tippe deinen Loop!';

  @override
  String get trackerClear => 'Leeren';

  @override
  String get trackerChannelMelody => 'Melodie';

  @override
  String get trackerChannelSparkle => 'Glitzer';

  @override
  String get trackerChannelZap => 'Zap';

  @override
  String get trackerChannelBass => 'Bass';

  @override
  String get trackerChannelDrums => 'Schlagzeug';

  @override
  String get trackerChannelVoice => 'Stimme';

  @override
  String get trackerToggleNotation => 'Noten zeigen';

  @override
  String get trackerWideRange => 'Großer Tonumfang (mehr Oktaven)';

  @override
  String get trackerSimplified =>
      'Für den Anfänger-Modus vereinfacht (Töne aufs Raster gerundet; Schlagzeug entfällt)';

  @override
  String get trackerImportTune => 'Melodie laden';

  @override
  String get trackerSwing => 'Swing';

  @override
  String get trackerDemoTune => 'Kurze Melodie (C D E G)';

  @override
  String get trackerChangeInstrument => 'Instrument wechseln';

  @override
  String get trackerPattern => 'Muster';

  @override
  String get trackerSong => 'Song';

  @override
  String get trackerPlaySong => 'Song spielen';

  @override
  String get trackerSoftNote => 'Leise Note';

  @override
  String get trackerEffect => 'Effekt';

  @override
  String get trackerEffectNone => 'Keiner';

  @override
  String get trackerEffectArp => 'Arpeggio';

  @override
  String get trackerEffectVibrato => 'Vibrato';

  @override
  String get trackerEffectSlideUp => 'Rauf gleiten';

  @override
  String get trackerEffectSlideDown => 'Runter gleiten';

  @override
  String get trackerImportMod => 'Melodie importieren (MOD/XM/S3M/IT)…';

  @override
  String get trackerExportMod => '.mod exportieren…';

  @override
  String get trackerImportMidi => 'MIDI importieren…';

  @override
  String get trackerImportAbc => 'ABC importieren…';

  @override
  String get trackerExportMidi => 'MIDI exportieren…';

  @override
  String get trackerModFailed => 'Diese .mod ließ sich nicht lesen/schreiben.';

  @override
  String get trackerBorrowSample => 'Instrument leihen…';

  @override
  String get trackerSaveSong => 'Ins Liederbuch';

  @override
  String get trackerImportScore =>
      'Noten importieren (MusicXML/ABC/MEI/kern/MIDI)…';

  @override
  String get trackerExportXml => 'MusicXML exportieren…';

  @override
  String get trackerExportAbc => 'ABC exportieren…';

  @override
  String get trackerExportModule => 'Modul exportieren (.mod/.xm/.s3m/.it)…';

  @override
  String get trackerExport16Bit => '16-Bit-Samples';

  @override
  String get trackerExport16BitHint =>
      'Höhere Qualität, ~2× Dateigröße. MOD ist immer 8-Bit.';

  @override
  String get trackerExportLossTitle => 'Einschränkungen beim Export';

  @override
  String trackerExportLossBody(String format) {
    return 'Das Format $format kann nicht alles in diesem Song abbilden:';
  }

  @override
  String get trackerExportLossContinue => 'Trotzdem exportieren';

  @override
  String get trackerFlowTimeline => 'Ablauf-Timeline';

  @override
  String get trackerFlowTimelineHint =>
      'Wie dieser Song tatsächlich abgespielt wird, sobald die Ablaufbefehle (Sprünge, Umbrüche, Schleifen, Tempo) befolgt werden.';

  @override
  String trackerFlowEntry(int order, int pattern, int first, int last) {
    return 'Order $order · Pattern $pattern · Zeilen $first–$last';
  }

  @override
  String trackerFlowTiming(int tempo, int speed) {
    return 'Tempo $tempo · Speed $speed';
  }

  @override
  String trackerFlowJump(int order) {
    return '→ Sprung zu Order $order';
  }

  @override
  String trackerFlowBreak(int row) {
    return '→ Umbruch zu Zeile $row';
  }

  @override
  String get trackerFlowLoop => 'Pattern-Schleife';

  @override
  String trackerFlowSetSpeed(int value) {
    return 'Speed → $value';
  }

  @override
  String trackerFlowSetTempo(int value) {
    return 'Tempo → $value';
  }

  @override
  String trackerFlowEditTitle(int order) {
    return 'Ablauf bearbeiten · Order $order';
  }

  @override
  String get trackerFlowEditHint =>
      'Ablaufbefehl für diesen Eintrag festlegen.';

  @override
  String get trackerFlowEdit => 'Ablauf bearbeiten';

  @override
  String get trackerFlowSetJump => 'Sprung zu Order…';

  @override
  String get trackerFlowSetBreak => 'Umbruch zu Zeile…';

  @override
  String get trackerFlowSetSpeedCmd => 'Speed festlegen…';

  @override
  String get trackerFlowSetTempoCmd => 'Tempo festlegen…';

  @override
  String get trackerFlowSetLoop => 'Pattern-Schleife…';

  @override
  String trackerFlowRemove(String label) {
    return '$label entfernen';
  }

  @override
  String get trackerFlowPickOrder => 'Sprung zu welcher Order?';

  @override
  String get trackerFlowPickRow => 'Umbruch zu welcher Zeile?';

  @override
  String get trackerFlowPickSpeed => 'Speed (Ticks pro Zeile)';

  @override
  String get trackerFlowPickTempo => 'Tempo (BPM)';

  @override
  String get trackerFlowPickLoop => 'Wiederholungen (0 = Schleifenstart)';

  @override
  String get trackerFlowApply => 'Übernehmen';

  @override
  String get trackerOpenWorkshop => 'In der Notenwerkstatt öffnen';

  @override
  String get trackerMenuOpenLibrary => 'Öffnen und Bibliothek';

  @override
  String get trackerMenuEdit => 'Bearbeiten';

  @override
  String get trackerMenuPlayback => 'Wiedergabe';

  @override
  String get trackerMenuView => 'Ansicht';

  @override
  String get trackerMenuSaveExport => 'Speichern und Exportieren';

  @override
  String get trackerMenuShareSend => 'Teilen und Senden';

  @override
  String get trackerSavedSong => 'Im Liederbuch gespeichert';

  @override
  String get trackerSaveEmpty => 'Erst ein paar Noten setzen';

  @override
  String get trackerBorrowEmpty => 'Dieses Modul hat keine Samples zum Leihen.';

  @override
  String get trackerFxAdvanced => 'Erweiterte Effekte';

  @override
  String get trackerFxCustomise => 'Anpassen';

  @override
  String get trackerFxCustomiseHint =>
      'Macht aus den gewählten Effekten eine vollständige Kette, die du verändern, umsortieren und automatisieren kannst — dieselben Effekte wie im Audio-Editor.';

  @override
  String get trackerChangeEffect => 'Kanal-Effekt';

  @override
  String get trackerFxNone => 'Kein';

  @override
  String get trackerFxDelay => 'Echo';

  @override
  String get trackerFxChorus => 'Chorus';

  @override
  String get trackerFxFlanger => 'Flanger';

  @override
  String get trackerFxReverb => 'Hall';

  @override
  String get trackerFxRingMod => 'Roboter';

  @override
  String get trackerFxCrunch => 'Verzerrung';

  @override
  String get trackerSfxrZap => 'Zap';

  @override
  String get trackerSfxrBlip => 'Blip';

  @override
  String get trackerSfxrLaser => 'Laser';

  @override
  String get trackerSfxrCoin => 'Münze';

  @override
  String get trackerSfxrBell => 'Glocke';

  @override
  String get trackerSfxrExplosion => 'Bumm';

  @override
  String get trackerRecord => 'Aufnehmen';

  @override
  String get trackerRecording => 'Nimmt auf…';

  @override
  String get trackerRecordFailed => 'Mikrofon nicht verfügbar.';

  @override
  String get trackerRecordPrompt =>
      'Wähle eine Stimme und nimm 2 Sekunden auf!';

  @override
  String get trackerVoiceNormal => 'Normal';

  @override
  String get trackerVoiceChipmunk => 'Eichhörnchen';

  @override
  String get trackerVoiceMonster => 'Monster';

  @override
  String get trackerVoiceDeep => 'Tief';

  @override
  String get trackerVoiceRobot => 'Roboter';

  @override
  String get trackerVoiceAlien => 'Alien';

  @override
  String get trackerVoiceCyborg => 'Cyborg';

  @override
  String get trackerVoiceRadio => 'Radio';

  @override
  String get trackerVoiceDemon => 'Dämon';

  @override
  String get trackerSpeedSlow => 'Langsam';

  @override
  String get trackerSpeedNormal => 'Normal';

  @override
  String get trackerSpeedFast => 'Schnell';

  @override
  String get trackerAdvancedTitle => 'Tracker · Fortgeschritten';

  @override
  String get trackerOpenAdvanced => 'Tracker (Fortgeschritten)';

  @override
  String get trackerModeToAdvanced => 'Fortgeschritten-Modus';

  @override
  String get trackerModeToBeginner => 'Einsteiger-Modus';

  @override
  String get trackerLength => 'Länge';

  @override
  String get trackerAddTrack => 'Spur hinzufügen';

  @override
  String get trackerRemoveTrack => 'Diese Spur entfernen';

  @override
  String get trackerPlay => 'Abspielen';

  @override
  String get trackerPause => 'Pause';

  @override
  String get trackerStop => 'Stopp';

  @override
  String get trackerBack => 'Zurück';

  @override
  String get trackerForward => 'Vor';

  @override
  String get trackerLoop => 'Schleife';

  @override
  String get trackerPickNote => 'Note wählen';

  @override
  String get trackerOctave => 'Oktave';

  @override
  String get trackerEditStep => 'Schritt';

  @override
  String get trackerPatternNew => 'Neues Pattern';

  @override
  String get trackerPatternClone => 'Pattern klonen';

  @override
  String get trackerRenamePattern => 'Abschnitt umbenennen';

  @override
  String get trackerRenamePatternHint => 'z. B. Intro, Strophe, Refrain';

  @override
  String get trackerTempo => 'Tempo';

  @override
  String get trackerSwingOff => 'Aus';

  @override
  String get trackerSwingHelp =>
      'Groove: verzögert jeden Off-Beat-Schritt für ein Shuffle-Gefühl (0 = gerade)';

  @override
  String get trackerCustomLength => 'Eigene…';

  @override
  String get trackerCustomLengthPrompt => 'Zeilen (z. B. 64, 128, 256)';

  @override
  String get trackerEditStepHelp =>
      'Zeilen, die der Cursor nach jeder Note nach unten springt';

  @override
  String get trackerCancel => 'Abbrechen';

  @override
  String get trackerOk => 'OK';

  @override
  String get trackerEntryPiano => 'Klaviertasten';

  @override
  String get trackerEntryNames => 'Notennamen';

  @override
  String get trackerKeyHelp => 'Tastatur';

  @override
  String get trackerShowKeys => 'Tastenhinweise zeigen';

  @override
  String get trackerRecordLive => 'Live-Aufnahme (ins Pattern jammen)';

  @override
  String get trackerInterpolate => 'Lautstärken interpolieren';

  @override
  String get trackerInterpNotes => 'Noten interpolieren (Lauf)';

  @override
  String get trackerChord => 'Akkord';

  @override
  String get trackerChordRoot => 'Grundton';

  @override
  String get trackerChordAcross => 'Über Spuren';

  @override
  String get trackerChordArp => 'Arpeggio (abwärts)';

  @override
  String get trackerBlockFillVoice => 'Stimme über Block füllen';

  @override
  String get trackerBlockFillVoiceHelp =>
      'Block-Menü — füllt jede Spalte ab der obersten Stimme';

  @override
  String get trackerInstColumn => 'Instrument-Spalte';

  @override
  String get trackerInstColumnHelp =>
      'Mit Tab anwählen, Pool-Nummer tippen (Rücktaste = Spur-Standard)';

  @override
  String get trackerField => 'Spalte (Note / Lautst. / FX)';

  @override
  String get trackerPlayFromCursor => 'Ab Cursor abspielen';

  @override
  String get trackerMetronome => 'Metronom';

  @override
  String get trackerQuantize => 'Quantisieren (auf Beat einrasten)';

  @override
  String get trackerFollow => 'Abspielposition folgen';

  @override
  String get trackerScope => 'Oszilloskop ein/aus';

  @override
  String get trackerLoadDemo => 'Demo-Song laden';

  @override
  String get trackerZoomIn => 'Vergrößern';

  @override
  String get trackerZoomOut => 'Verkleinern';

  @override
  String get trackerClassicSkin => 'Klassischer Tracker-Look';

  @override
  String get trackerInsertRow => 'Zeile einfügen (am Cursor)';

  @override
  String get trackerDeleteRow => 'Zeile löschen (am Cursor)';

  @override
  String get trackerFxHelp => 'In der FX-Spalte tippen: Befehl + 2 Hex-Ziffern';

  @override
  String get trackerFxPitch =>
      'Arpeggio · Porta rauf/runter · Ton-Porta · Vibrato';

  @override
  String get trackerFxTremVolSet =>
      'Tremolo · Lautstärke-Slide · Lautstärke setzen';

  @override
  String get trackerFxFlow =>
      'Sprung · Pattern-Break · Speed/Tempo · Erweitert';

  @override
  String get trackerOrderMoveLeft => 'Platz nach links';

  @override
  String get trackerOrderMoveRight => 'Platz nach rechts';

  @override
  String get trackerOrderInsert => 'Kopie einfügen';

  @override
  String get trackerOrderPrevPat => 'Platz → vorheriges Pattern';

  @override
  String get trackerOrderNextPat => 'Platz → nächstes Pattern';

  @override
  String get trackerClearCell => 'Zelle löschen';

  @override
  String get trackerClearConfirm =>
      'Das ganze Pattern löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String get trackerCursor => 'Cursor bewegen';

  @override
  String get trackerZoneInstrument => 'Zonen-Instrument';

  @override
  String get trackerZoneReplaceInstrument => 'Ersetzen';

  @override
  String get trackerZoneInstrumentPickerTitle => 'Instrument der Zone zuweisen';

  @override
  String get trackerZoneVelocityRange => 'Velocity-Bereich';

  @override
  String get trackerZoneVelocityFull => 'Ganzer Bereich (alle Velocities)';

  @override
  String get trackerZoneProcedural => 'Diese Zone ist prozedural';

  @override
  String get trackerZoneProceduralHint =>
      'Mit „Ersetzen“ ein Sample oder eine andere Stimme zuweisen.';

  @override
  String get trackerFxColumn => 'Effekt-Spalte (MOD)';

  @override
  String get trackerMixer => 'Spuren & Mixer';

  @override
  String get trackerGain => 'Lautstärke';

  @override
  String get trackerPan => 'Panorama (links ↔ rechts)';

  @override
  String get trackerEnvelope => 'Lautstärkeverlauf (Hüllkurve)';

  @override
  String get trackerEnvCustom => 'Eigene';

  @override
  String get trackerEnvVolCustom => 'Eigene Lautstärke-Hüllkurve';

  @override
  String get trackerEnvPanCustom => 'Eigene Panorama-Hüllkurve';

  @override
  String get trackerEnvAddPoint => 'Punkt hinzufügen';

  @override
  String get trackerEnvFlat => 'Gleichbleibend';

  @override
  String get trackerEnvFadeIn => 'Einblenden';

  @override
  String get trackerEnvFadeOut => 'Ausblenden';

  @override
  String get trackerEnvPluck => 'Zupfen (schnell abklingend)';

  @override
  String get trackerEnvSwell => 'Anschwellen';

  @override
  String get trackerAutoPan => 'Auto-Panorama';

  @override
  String get trackerPanOff => 'Aus (fest)';

  @override
  String get trackerPanLR => 'Links → rechts';

  @override
  String get trackerPanRL => 'Rechts → links';

  @override
  String get trackerPanPingPong => 'Ping-Pong';

  @override
  String get trackerInstruments => 'Instrument für neue Noten';

  @override
  String get trackerInstrumentDefault => 'Spur-Standard';

  @override
  String get trackerLongPressToHear =>
      'Zum Anhören lange auf eine Stimme drücken';

  @override
  String get trackerRecordSample => 'Sample aufnehmen';

  @override
  String get trackerSampleTrim => 'Stille kürzen';

  @override
  String get trackerSampleTrimDrag => 'Zum Kürzen die Griffe ziehen';

  @override
  String get trackerSampleNormalize => 'Normalisieren';

  @override
  String get trackerSampleReverse => 'Umkehren';

  @override
  String get trackerSampleSustain => 'Halten';

  @override
  String get trackerAssignSample => 'Für diese Spur verwenden';

  @override
  String get trackerLoadWav => 'WAV-Datei laden…';

  @override
  String get trackerMySamples => 'Aus Meine Samples';

  @override
  String get trackerFreeSounds => 'Freie Klänge durchsuchen…';

  @override
  String get trackerStarterBeat => 'Starter-Beat hinzufügen';

  @override
  String get trackerLoadSoundFont => 'SoundFont laden…';

  @override
  String get trackerMyInstruments => 'Meine Instrumente';

  @override
  String get trackerSoundLibrary => 'Klangbibliothek';

  @override
  String get trackerAddFromLibrary => 'Aus Bibliothek hinzufügen…';

  @override
  String get trackerLibTonal => 'Tonal';

  @override
  String get trackerLibPlucked => 'Gezupft';

  @override
  String get trackerLibChiptune => 'Chiptune';

  @override
  String get trackerLibDrum => 'Schlagzeug';

  @override
  String get trackerLibRecorded => 'Aufgenommen';

  @override
  String get trackerLibPercussion => 'Perkussion (CC0)';

  @override
  String get trackerRemove => 'Entfernen';

  @override
  String get trackerShareSong => 'Song teilen (Token)';

  @override
  String get trackerLoadSong => 'Song laden (Token)';

  @override
  String get trackerSongCopied => 'Song-Token in die Zwischenablage kopiert';

  @override
  String get trackerCopy => 'Kopieren';

  @override
  String get trackerClose => 'Schließen';

  @override
  String get trackerPasteToken => 'Song-Token einfügen (CBS1.…)';

  @override
  String get trackerLoad => 'Laden';

  @override
  String get trackerTokenInvalid => 'Das ist kein gültiges Song-Token.';

  @override
  String get trackerModArchive => 'The Mod Archive durchsuchen…';

  @override
  String get modArchiveTitle => 'The Mod Archive';

  @override
  String get modArchiveKeyPrompt =>
      'Durchsucht nur CC0-/Public-Domain-Module und benötigt deinen eigenen kostenlosen API-Schlüssel von modarchive.org.';

  @override
  String get modArchiveKeyLabel => 'API-Schlüssel';

  @override
  String get modArchiveGetKey => 'Schlüssel holen';

  @override
  String get modArchiveSaveKey => 'Speichern';

  @override
  String get trackerPreview => 'Vorhören';

  @override
  String get trackerCopyInstrument => 'Instrument kopieren nach…';

  @override
  String get trackerBlock => 'Block';

  @override
  String get trackerBlockMark => 'Markieren (Zellen antippen)';

  @override
  String get trackerBlockTrack => 'Spur auswählen';

  @override
  String get trackerBlockPattern => 'Pattern auswählen';

  @override
  String get trackerBlockCopy => 'Kopieren';

  @override
  String get trackerBlockCut => 'Ausschneiden';

  @override
  String get trackerBlockPaste => 'Einfügen (überschreiben)';

  @override
  String get trackerBlockPasteMix => 'Misch-Einfügen (Lücken füllen)';

  @override
  String get trackerBlockTransUp => 'Transponieren +1';

  @override
  String get trackerBlockTransDown => 'Transponieren −1';

  @override
  String get trackerBlockOctUp => 'Transponieren +Oktave';

  @override
  String get trackerBlockOctDown => 'Transponieren −Oktave';

  @override
  String get trackerBlockClear => 'Block löschen';

  @override
  String get trackerBlockUnmark => 'Markierung aufheben';

  @override
  String get trackerTutGrid =>
      'Das ist ein Pattern-Raster: Die Zeit läuft von oben nach unten in Zeilen, jede Spalte ist eine Spur. Tippe eine Zelle an, um den Cursor zu setzen, und spiele dann eine Note hinein.';

  @override
  String get trackerTutKeys =>
      'Gib Noten über die Computertastatur ein. „Klaviertasten“ nutzt das klassische Tracker-Layout (Z–M ist eine Oktave, Q–I die nächste). „Notennamen“ erlaubt Buchstabe + Oktavziffer, z. B. F dann 2 = F2. Der ⓘ-Knopf zeigt alle Tastenkürzel. Auf dem Touchscreen nutzt du das Klavier unten.';

  @override
  String get trackerTutStep =>
      '„Schritt“ ist, wie viele Zeilen der Cursor nach jeder Note nach unten springt — stell ihn auf deinen Takt (z. B. 4), um schnell Noten zu setzen, oder auf 0, um auf einer Zeile zu bleiben.';

  @override
  String get trackerTutTransport =>
      'In der oberen Leiste kannst du abspielen, pausieren, stoppen und Noten aufnehmen. Wische in der Mitte der Leiste zur Seite, um Tempo und Länge zu finden. Die Länge bestimmt die Zeilenzahl pro Muster.';

  @override
  String get trackerTutArrange =>
      'Öffne „Muster“, erstelle Abschnitte und füge sie der Reihe nach zum Song hinzu. Probiere A, B, A und tippe dann auf „Song spielen“.';

  @override
  String get trackerTutTracks =>
      'Gib jeder Spur ein Instrument. Tippe auf M, um sie stummzuschalten, oder auf S, um sie allein zu hören. Öffne am Handy „Weitere Aktionen“ (⋮). Unter „Bearbeiten“ kannst du Spuren hinzufügen und unter „Öffnen und Bibliothek“ ein Modul importieren.';

  @override
  String get myMelodyPrompt =>
      'Schreibe deine Melodie — tippe die Linien oder ein Instrument!';

  @override
  String get inputStaff => 'Noten';

  @override
  String get inputPiano => 'Klavier';

  @override
  String get inputGuitar => 'Gitarre';

  @override
  String get inputCello => 'Cello';

  @override
  String get myMelodyFull => 'Deine Melodie ist voll — spiel sie ab!';

  @override
  String get myMelodyPlay => 'Abspielen';

  @override
  String get myMelodyUndo => 'Rückgängig';

  @override
  String get myMelodyClear => 'Löschen';

  @override
  String get myMelodySave => 'Speichern';

  @override
  String get myMelodySaveTitle => 'Benenne deine Melodie';

  @override
  String get myMelodyDefaultName => 'Meine Melodie';

  @override
  String get myMelodySaved => 'Im Liederbuch gespeichert!';

  @override
  String get moduleSongs => 'Liederbuch';

  @override
  String get moduleSongsSubtitle => 'Echte Lieder — lesen, hören, mitsingen';

  @override
  String get gameSongBook => 'Liederbuch';

  @override
  String get gameSongBookSubtitle => 'Ganze Lieder mit Text und Mitlese-Cursor';

  @override
  String get songStop => 'Stopp';

  @override
  String get importTitle => 'Lieder importieren';

  @override
  String get importTitleField => 'Titel (optional)';

  @override
  String get importHint =>
      'Füge hier MusicXML (aus MuseScore & Co.) oder ChordPro (Text mit [C]-Akkorden) ein — oder wähle unten eine einfache MIDI-Datei.';

  @override
  String get importAsMusicXml => 'Als MusicXML importieren';

  @override
  String get importAsAbc => 'Als ABC importieren';

  @override
  String get importAsChordPro => 'Als ChordPro importieren';

  @override
  String get importMidiFile => 'MIDI-Datei wählen…';

  @override
  String get importMusicXmlFile => 'MusicXML-Datei wählen…';

  @override
  String get importMusicFile =>
      'Datei importieren (MusicXML/MXL/ABC/MEI/kern/MIDI)…';

  @override
  String get importJamsFile => 'JAMS-Datei importieren (Akkorde oder Melodie)…';

  @override
  String get importScanPhoto => 'Foto aufnehmen';

  @override
  String get importScanImage => 'Aus einem Bild';

  @override
  String get importScanModelTitle => 'Erkennung laden?';

  @override
  String get importScanModelBody =>
      'Noten aus einem Bild zu lesen braucht einen einmaligen Download (~24 MB). Er wird für das nächste Mal gespeichert.';

  @override
  String get importScanModelDownload => 'Laden';

  @override
  String get importScanCancel => 'Abbrechen';

  @override
  String get importScanFailed =>
      'Die Noten konnten nicht gelesen werden. Bitte ein schärferes, gerades Foto versuchen.';

  @override
  String get songEditCopy => 'Kopie bearbeiten';

  @override
  String songCopyTitle(String title) {
    return 'Kopie von $title';
  }

  @override
  String get songTeachingCatalog => 'Unterrichtsstücke durchsuchen';

  @override
  String get songEdit => 'In der Werkstatt bearbeiten';

  @override
  String get songRescan => 'Erkennung erneut ausführen';

  @override
  String get songRescanDone => 'Aus dem gespeicherten Scan neu erkannt.';

  @override
  String get songRescanNoImage =>
      'Der gespeicherte Scan ist nicht mehr verfügbar.';

  @override
  String get importDone => 'Importiert!';

  @override
  String importFailed(String error) {
    return 'Import fehlgeschlagen: $error';
  }

  @override
  String get importedSongs => 'Meine importierten Lieder';

  @override
  String get chordSheets => 'Akkord-Blätter';

  @override
  String get songbooksTitle => 'Meine Liederbücher';

  @override
  String get songbookNew => 'Neues Liederbuch';

  @override
  String get songbookNameTitle => 'Benenne das Liederbuch';

  @override
  String get songbookDefaultName => 'Mein Liederbuch';

  @override
  String get songbookRename => 'Umbenennen';

  @override
  String get songbookDelete => 'Liederbuch löschen';

  @override
  String get songbookAddSongs => 'Lieder hinzufügen';

  @override
  String get songbookBuiltinSongs => 'Kinderlieder';

  @override
  String get songbookEnsembleSongs => 'Für mehrere Stimmen';

  @override
  String ensembleVoiceCount(int count) {
    return 'Für $count Stimmen';
  }

  @override
  String get songbookEmpty =>
      'Noch keine Lieder — tippe auf „Lieder hinzufügen“.';

  @override
  String get songbookNoImports =>
      'Importiere oder komponiere zuerst ein Lied, dann füge es hier hinzu.';

  @override
  String get songbookRemoveFromBook => 'Aus dem Liederbuch entfernen';

  @override
  String songbookSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lieder',
      one: '1 Lied',
      zero: 'leer',
    );
    return '$_temp0';
  }

  @override
  String get gameTuneQuiz => 'Lieder-Quiz';

  @override
  String get gameTuneQuizSubtitle => 'Erkenne das Lied am Anfang';

  @override
  String get tuneQuizPrompt => 'Hör zu! Welches Lied fängt so an?';

  @override
  String get moduleKeyboard => 'Tasten-Ecke';

  @override
  String get moduleKeyboardSubtitle =>
      'Finde dich auf den Klaviertasten zurecht';

  @override
  String get gameKeyFind => 'Taste finden';

  @override
  String get gameKeyFindBass => 'Taste finden (Bass)';

  @override
  String get gameKeyFindSubtitle => 'Von der Note zur Taste';

  @override
  String get keyFindPrompt => 'Tippe auf die Taste für diese Note!';

  @override
  String get gameKeyName => 'Tasten-Quiz';

  @override
  String get gameKeyNameSubtitle => 'Welche Taste ist markiert?';

  @override
  String get keyNamePrompt => 'Wie heißt die markierte Taste?';

  @override
  String get gameKeyEar => 'Echo-Tasten';

  @override
  String get gameKeyEarSubtitle => 'Spiel nach, was du hörst';

  @override
  String get keyEarPrompt =>
      'Zuerst hörst du C, dann den Rätselton — tippe ihn!';

  @override
  String get gameKeyMelody => 'Melodie spielen';

  @override
  String get gameKeyMelodySubtitle => 'Lies die Noten, spiel die Tasten';

  @override
  String get keyMelodyPrompt => 'Spiele diese Noten der Reihe nach!';

  @override
  String get gameKeyChord => 'Akkord-Griff';

  @override
  String get gameKeyChordSubtitle => 'Greife alle drei Töne des Akkords';

  @override
  String get gameGrandStaffRead => 'Klaviersystem';

  @override
  String get gameGrandStaffReadSubtitle => 'Noten in beiden Schlüsseln lesen';

  @override
  String keyChordPrompt(String name) {
    return 'Spiele den $name-Dur-Akkord — tippe alle drei Tasten!';
  }

  @override
  String celloFingerPrompt(String string) {
    return 'Welcher Finger spielt sie auf der $string-Saite?';
  }

  @override
  String get whatIsThisNote => 'Wie heißt diese Note?';

  @override
  String get hintButton => 'Brauchst du einen Tipp?';

  @override
  String readingHintSame(String name) {
    return 'Das ist $name — eine Merknote!';
  }

  @override
  String readingHintStepUp(String name) {
    return 'Einen Schritt über $name';
  }

  @override
  String readingHintStepDown(String name) {
    return 'Einen Schritt unter $name';
  }

  @override
  String readingHintSkipUp(String name) {
    return 'Einen Sprung über $name';
  }

  @override
  String readingHintSkipDown(String name) {
    return 'Einen Sprung unter $name';
  }

  @override
  String readingHintFarUp(int count, String name) {
    return '$count Schritte über $name';
  }

  @override
  String readingHintFarDown(int count, String name) {
    return '$count Schritte unter $name';
  }

  @override
  String get noteNameC => 'C';

  @override
  String get noteNameD => 'D';

  @override
  String get noteNameE => 'E';

  @override
  String get noteNameF => 'F';

  @override
  String get noteNameG => 'G';

  @override
  String get noteNameA => 'A';

  @override
  String get noteNameB => 'H';

  @override
  String get gamePlaceNoteTreble => 'Setz die Note (Violinschlüssel)';

  @override
  String get gamePlaceNoteBass => 'Setz die Note (Bassschlüssel)';

  @override
  String get gamePlaceNoteSubtitle =>
      'Tippe auf die richtige Linie oder den Zwischenraum';

  @override
  String placeNotePrompt(String name) {
    return 'Setze die Note $name!';
  }

  @override
  String get gameMeasureFill => 'Takt-Füller';

  @override
  String get gameMeasureFillSubtitle => 'Fülle den Takt, bis alles aufgeht';

  @override
  String get measureFillPrompt => 'Welche Note macht den Takt voll?';

  @override
  String get gameScaleDetective => 'Tonleiter-Detektiv';

  @override
  String get gameScaleDetectiveSubtitle => 'Finde den Ton, der nicht passt';

  @override
  String get gameInScale => 'In der Tonleiter?';

  @override
  String get gameInScaleSubtitle =>
      'Gehört der Ton zu C-Dur? Wische oder tippe';

  @override
  String get inScalePrompt => 'Ist dieser Ton in der C-Dur-Tonleiter?';

  @override
  String get inScaleLabel => 'Drin';

  @override
  String get notInScaleLabel => 'Raus';

  @override
  String scaleDetectivePrompt(String name) {
    return 'Tippe auf den falschen Ton in der $name-Dur-Tonleiter!';
  }

  @override
  String scaleDetectivePromptMinor(String name) {
    return 'Tippe auf den falschen Ton in der $name-Moll-Tonleiter!';
  }

  @override
  String get gameChordQuiz => 'Akkord-Quiz';

  @override
  String get gameChordQuizSubtitle => 'Wie heißt der Akkord auf den Linien?';

  @override
  String get chordQuizPrompt => 'Welcher Akkord ist das?';

  @override
  String majorChordName(String name) {
    return '$name-Dur';
  }

  @override
  String get gameRomanNumeral => 'Stufen-Quiz';

  @override
  String get gameRomanNumeralSubtitle =>
      'Welche Akkordstufe ist das? (I, IV, V …)';

  @override
  String romanNumeralPrompt(String key) {
    return 'In $key — welcher Akkord ist das?';
  }

  @override
  String get romanNumeralReplay => 'Akkord nochmal hören';

  @override
  String get gameHarmonyQuiz => 'Funktions-Quiz';

  @override
  String get gameHarmonyQuizSubtitle => 'Tonika, Subdominante oder Dominante?';

  @override
  String get gameSpotParallels => 'Parallelen finden';

  @override
  String get gameSpotParallelsSubtitle =>
      'Saubere Stimmführung oder verbotene Parallelen?';

  @override
  String get spotParallelsPrompt =>
      'Zwischen diesen beiden Akkorden — ist die Stimmführung sauber oder rutscht sie in Parallelen?';

  @override
  String get spotParallelsListen => 'Anhören';

  @override
  String get spotParallelsClean => 'Sauber';

  @override
  String get spotParallelsParallel => 'Parallelen!';

  @override
  String harmonyPrompt(String key) {
    return 'Welche Funktion hat dieser Akkord in $key?';
  }

  @override
  String keyMajorName(String name) {
    return '$name-Dur';
  }

  @override
  String get harmonicTonic => 'Tonika';

  @override
  String get harmonicSubdominant => 'Subdominante';

  @override
  String get harmonicDominant => 'Dominante';

  @override
  String get gameFunctionEar => 'Funktion hören';

  @override
  String get gameFunctionEarSubtitle =>
      'Tonika, Subdominante oder Dominante heraushören';

  @override
  String functionEarPrompt(String key) {
    return 'Höre die Grundakkorde in $key, dann benenne den letzten';
  }

  @override
  String get functionEarReplayHint =>
      'Erst die Tonart, dann den Akkord nochmal hören';

  @override
  String get functionEarTargetAgain => 'Nur der Akkord';

  @override
  String get gameEchoSequence => 'Ton-Echo';

  @override
  String get gameEchoSequenceSubtitle => 'Zusehen, zuhören, dann nachspielen';

  @override
  String get echoWatch => 'Schau und hör zu…';

  @override
  String get echoRepeat => 'Du bist dran — spiel es nach!';

  @override
  String echoLength(int count) {
    return 'Länge: $count';
  }

  @override
  String get gameMajorMinorEar => 'Dur oder Moll?';

  @override
  String get gameMajorMinorEarSubtitle => 'Hör genau hin und entscheide';

  @override
  String get gameModulation => 'Tonartwechsel?';

  @override
  String get gameModulationSubtitle => 'Wechselt die Melodie die Tonart?';

  @override
  String get modulationPrompt => 'Bleibt es in einer Tonart oder wechselt es?';

  @override
  String get modulationSame => 'Gleiche Tonart';

  @override
  String get modulationChanged => 'Tonart gewechselt';

  @override
  String get primerModulationTitle => 'Gleiche Tonart oder eine neue?';

  @override
  String get primerModulationStay =>
      'Eine Melodie hat einen Grundton. Hier steigt sie auf und kehrt beide Male zum selben Grundton zurück — sie bleibt in einer Tonart.';

  @override
  String get primerModulationMove =>
      'Diesmal ist die zweite Hälfte höher und landet auf einem neuen Grundton. Die Musik hat die Tonart gewechselt — das ist eine Modulation.';

  @override
  String get listenMajorMinorPrompt => 'Hör zu! Klingt das nach Dur oder Moll?';

  @override
  String get listenAgain => 'Nochmal anhören';

  @override
  String get majorLabel => 'Dur';

  @override
  String get minorLabel => 'Moll';

  @override
  String get diminishedLabel => 'Vermindert';

  @override
  String get augmentedLabel => 'Übermäßig';

  @override
  String get gameMajorMinorSort => 'Dur oder Moll?';

  @override
  String get gameMajorMinorSortSubtitle =>
      'Lies jeden Dreiklang und sortiere ihn nach Geschlecht';

  @override
  String get majorMinorSortPrompt => 'Ziehe jeden Akkord in seinen Korb';

  @override
  String get listenChordQualityPrompt => 'Hör zu! Welche Akkordart ist das?';

  @override
  String get gameIntervalEar => 'Intervall-Detektiv';

  @override
  String get gameIntervalEarSubtitle =>
      'Wie weit liegen zwei Töne auseinander?';

  @override
  String get listenIntervalPrompt => 'Hör zu! Welches Intervall ist das?';

  @override
  String get intervalSecond => 'Sekunde';

  @override
  String get intervalThird => 'Terz';

  @override
  String get intervalFourth => 'Quarte';

  @override
  String get intervalFifth => 'Quinte';

  @override
  String get intervalSixth => 'Sexte';

  @override
  String get intervalOctave => 'Oktave';

  @override
  String get gameTriadSeventh => 'Dreiklang oder Septakkord?';

  @override
  String get gameTriadSeventhSubtitle =>
      'Höre einen Akkord — drei Töne oder vier mit Septime?';

  @override
  String get triadSeventhPrompt => 'Dreiklang oder Septakkord?';

  @override
  String get triadLabel => 'Dreiklang';

  @override
  String get seventhLabel => 'Septakkord';

  @override
  String get gameSeventhEar => 'Welcher Septakkord?';

  @override
  String get gameSeventhEarSubtitle => 'Benenne die Art des Septakkords';

  @override
  String get seventhEarPrompt => 'Hör hin. Was für ein Septakkord ist das?';

  @override
  String get seventhMajorLabel => 'Großer Sept (maj7)';

  @override
  String get seventhDominantLabel => 'Dominantsept (7)';

  @override
  String get seventhMinorLabel => 'Kleiner Sept (m7)';

  @override
  String get seventhHalfDimLabel => 'Halbvermindert (m7♭5)';

  @override
  String get gameSingInterval => 'Intervall singen';

  @override
  String get gameSingIntervalSubtitle =>
      'Höre ein Intervall und singe den oberen Ton nach';

  @override
  String singIntervalPrompt(String interval) {
    return 'Singe den oberen Ton — eine $interval höher!';
  }

  @override
  String get gameTriadBuilder => 'Dreiklang-Baumeister';

  @override
  String get gameTriadBuilderSubtitle => 'Baue den Akkord auf den Linien';

  @override
  String triadBuilderPrompt(String name) {
    return 'Baue den $name-Dur-Dreiklang!';
  }

  @override
  String get gameScaleBuilder => 'Tonleiter-Baumeister';

  @override
  String get gameScaleBuilderSubtitle =>
      'Baue die Tonleiter Schritt für Schritt';

  @override
  String scaleBuilderPromptMinor(String name) {
    return 'Baue die $name-Moll-Tonleiter — tippe auf den nächsten Ton!';
  }

  @override
  String scaleBuilderPrompt(String name) {
    return 'Baue die $name-Dur-Tonleiter — tippe auf den nächsten Ton!';
  }

  @override
  String get gameCadenceWorkshop => 'Kadenzen-Werkstatt';

  @override
  String get gameCadenceWorkshopSubtitle => 'Baue Kadenzen: T–S–D–T';

  @override
  String cadencePrompt(String function, String key) {
    return 'Tippe auf die $function in $key!';
  }

  @override
  String get gameRhythmTap => 'Rhythmus-Echo';

  @override
  String get gameRhythmTapSubtitle => 'Hör zu und klopfe nach';

  @override
  String get rhythmTapPrompt => 'Klopfe den Rhythmus — halte die langen Noten!';

  @override
  String get tapHere => 'Klopf hier!';

  @override
  String get rhythmTapHold => 'Halten…';

  @override
  String get gameBeatCount => 'Schläge zählen';

  @override
  String get gameBeatCountSubtitle =>
      'Punkte und Bögen zählen mit — wie lang ist das?';

  @override
  String get gameBeatSort => 'Schläge sortieren';

  @override
  String get gameBeatSortSubtitle => 'Ziehe jede Note in ihren Schläge-Korb';

  @override
  String get beatSortPrompt => 'Ziehe jede Note in den richtigen Korb!';

  @override
  String get beatCountPrompt => 'Wie viele Schläge dauert das? (♩ = 1)';

  @override
  String get gameMeterDetective => 'Takt-Detektiv';

  @override
  String get gameMeterDetectiveSubtitle => 'Marsch oder Walzer? Spür den Takt';

  @override
  String get meterDetectivePrompt =>
      'Hör zu! Wie viele Schläge hat jeder Takt?';

  @override
  String get gameMelodyEcho => 'Melodie-Echo';

  @override
  String get gameMelodyEchoSubtitle => 'Finde die Melodie, die du gehört hast';

  @override
  String get melodyEchoPrompt => 'Hör zu! Welche Melodie war das?';

  @override
  String get gameMelodyDictation => 'Melodie-Diktat';

  @override
  String get gameMelodyDictationSubtitle =>
      'Hören, dann ins Notensystem schreiben';

  @override
  String get gameNoteMemory => 'Noten-Memory';

  @override
  String get gameNoteMemorySubtitle => 'Memory: Noten und ihre Namen zuordnen';

  @override
  String get gameNoteOrder => 'Der Reihe nach';

  @override
  String get gameNoteOrderSubtitle => 'Tippe die Noten von tief nach hoch';

  @override
  String get gameValueOrder => 'Von lang nach kurz';

  @override
  String get gameTempoOrder => 'Von langsam nach schnell';

  @override
  String get gameTempoOrderSubtitle =>
      'Bringe die Tempowörter von am langsamsten nach am schnellsten';

  @override
  String get tempoOrderPrompt =>
      'Tippe die Tempowörter von langsam nach schnell!';

  @override
  String get tempoOrderHint =>
      'Largo ist am langsamsten, Presto am schnellsten.';

  @override
  String get gameDynamicsOrder => 'Von leise nach laut';

  @override
  String get gameDynamicsOrderSubtitle =>
      'Bringe die Dynamikzeichen von am leisesten nach am lautesten';

  @override
  String get dynamicsOrderPrompt => 'Tippe die Dynamik von leise nach laut!';

  @override
  String get dynamicsOrderHint => 'pp ist am leisesten, ff am lautesten.';

  @override
  String get gameValueOrderSubtitle => 'Ordne die Notenwerte nach ihrer Länge';

  @override
  String get gameOddOneOut => 'Wer passt nicht?';

  @override
  String get gameOddOneOutSubtitle =>
      'Zwei Noten heißen gleich — tippe die andere';

  @override
  String get oddOneOutPrompt => 'Welche Note passt nicht dazu?';

  @override
  String get oddOneOutHint =>
      'Zwei Noten haben denselben Notennamen. Tippe die andere!';

  @override
  String get gameNoteWhack => 'Noten klopfen';

  @override
  String get gameNoteWhackSubtitle =>
      'Klopfe die Noten mit dem genannten Namen';

  @override
  String get noteWhackPrompt => 'Klopfe:';

  @override
  String get noteWhackHint =>
      'Tippe jede passende Note — ein falscher Schlag kostet ein Herz!';

  @override
  String get gameCharades => 'Schnell oder laut?';

  @override
  String get gameCharadesSubtitle => 'Benenne Tempo oder Dynamik, die du hörst';

  @override
  String get charadesTempoPrompt => 'Wie schnell ist es?';

  @override
  String get charadesDynamicsPrompt => 'Wie laut ist es?';

  @override
  String get gameIntervalLadder => 'Intervall-Leiter';

  @override
  String get gameIntervalLadderSubtitle =>
      'Steige das Intervall von der Basisnote';

  @override
  String get intervalLadderPrompt => 'Tippe die Note, auf die der Pfeil zeigt!';

  @override
  String get intervalLadderHint =>
      '▲ hoch, ▼ runter. Die Zahl ist das Intervall (3 = Terz).';

  @override
  String get gameStaffRunner => 'Noten-Sprint';

  @override
  String get gameStaffRunnerSubtitle => 'Benenne Noten, bevor die Zeit abläuft';

  @override
  String get gameChordGripHero => 'Akkord-Griff-Held';

  @override
  String get gameChordGripHeroSubtitle =>
      'Drücke alle Akkordtasten, bevor er landet';

  @override
  String get chordGripHint => 'Drücke jede leuchtende Taste!';

  @override
  String get gameNoteSnake => 'Noten-Schlange';

  @override
  String get gameNoteSnakeSubtitle => 'Lenke die Schlange zur passenden Note';

  @override
  String get noteSnakePrompt => 'Friss diese Note:';

  @override
  String get recitalTitle => 'Vorspiel';

  @override
  String get recitalTooltip => 'Ein Vorspiel spielen';

  @override
  String get recitalStart => 'Vorspiel starten';

  @override
  String get recitalIntro =>
      'Spiele ein paar Spiele nacheinander als Vorführung und verbeuge dich am Ende.';

  @override
  String recitalProgress(int done, int total) {
    return '$done von $total Stücken gespielt';
  }

  @override
  String get recitalCurtainCall => 'Bravo!';

  @override
  String get recitalDone => 'Verbeugen';

  @override
  String get gameStrumToy => 'Zupf-Spaß';

  @override
  String get gameStrumToySubtitle => 'Wähle einen Akkord und jamme frei';

  @override
  String get strumToyHint =>
      'Wische über die Saiten zum Schrammeln oder tippe eine zum Zupfen.';

  @override
  String get gameNameThatChord => 'Akkord benennen';

  @override
  String get gameNameThatChordSubtitle =>
      'Lies oder höre einen Akkord, wähle sein Symbol';

  @override
  String get nameThatChordPrompt => 'Welcher Akkord ist das?';

  @override
  String get gameChordChart => 'Akkord-Symbole';

  @override
  String get gameChordChartSubtitle => 'Lies das Akkordsymbol, finde die Noten';

  @override
  String get chordChartPrompt => 'Welche Noten gehören zu diesem Akkordsymbol?';

  @override
  String get curriculumTitle => 'Themen nach Stufe';

  @override
  String get curriculumTooltip => 'Themen nach Stufe';

  @override
  String get curSchoolYears => 'Nach Stufe';

  @override
  String get curLevelGrades12 => 'Stufe 1';

  @override
  String get curLevelGrades34 => 'Stufe 2';

  @override
  String get curLevelGrades56 => 'Stufe 3';

  @override
  String get curLevelGrades78 => 'Stufe 4';

  @override
  String get curLevelGrades910 => 'Stufe 5';

  @override
  String get curTopicNoteReading => 'Noten lesen';

  @override
  String get curTopicNoteValues => 'Notenwerte & Rhythmus';

  @override
  String get curTopicMeter => 'Takt & Taktarten';

  @override
  String get curTopicDynamics => 'Dynamik & Tempo';

  @override
  String get curTopicScales => 'Tonleitern & Tonarten';

  @override
  String get curTopicIntervals => 'Intervalle';

  @override
  String get curTopicChords => 'Akkorde';

  @override
  String get curTopicHarmony => 'Harmonik & Kadenzen';

  @override
  String get curTopicTransposition => 'Transposition';

  @override
  String get curTopicEar => 'Gehörbildung';

  @override
  String get curTopicSightReading => 'Blattlesen';

  @override
  String curReadiness(int pct) {
    return '$pct% bereit';
  }

  @override
  String get curPracticeLevel => 'Diese Stufe üben';

  @override
  String get curContinueHere => 'Hier weiter';

  @override
  String get homeContinueTitle => 'Weiter geht’s';

  @override
  String homeContinueSubtitle(String level, String topic) {
    return '$level · als Nächstes: $topic';
  }

  @override
  String get curPractiseWeakest => 'Schwächstes Thema üben';

  @override
  String get curTopicsHeader => 'Themen';

  @override
  String get curGuideNote =>
      'Ein Übungsleitfaden — Themen nach Stufe, zusammengestellt aus öffentlichen Lehrplänen.';

  @override
  String get curNoGames => 'Noch keine Spiele für dieses Thema';

  @override
  String get gameChordBuilder => 'Akkord bauen';

  @override
  String get gameChordBuilderSubtitle => 'Baue den Akkord — jede Lage zählt';

  @override
  String chordBuilderPrompt(String chord) {
    return 'Baue einen $chord-Akkord';
  }

  @override
  String get chordBuilderHint =>
      'Tippe drei Noten auf das System. Jede Oktave oder Umkehrung zählt.';

  @override
  String get chordBuilderClear => 'Löschen';

  @override
  String get chordBuilderCheck => 'Prüfen';

  @override
  String get moduleTranspose => 'Transponieren';

  @override
  String get moduleTransposeSubtitle => 'Notiert vs. klingend';

  @override
  String get gameConcertPitch => 'Klingende Note';

  @override
  String get gameConcertPitchSubtitle =>
      'Benenne die Note, die wirklich klingt';

  @override
  String concertPitchPrompt(String instrument) {
    return 'Eine $instrument liest diese Note. Was klingt?';
  }

  @override
  String get concertPitchHint =>
      'Ein transponierendes Instrument klingt anders als notiert.';

  @override
  String get concertInstrumentBb => 'B-Trompete';

  @override
  String get concertInstrumentEb => 'Es-Altsax';

  @override
  String get concertInstrumentF => 'F-Horn';

  @override
  String get gameTransposeWrite => 'Für das Instrument notieren';

  @override
  String get gameTransposeWriteSubtitle =>
      'Nenne die Note, die das Instrument lesen muss';

  @override
  String transposeWritePrompt(String instrument) {
    return 'Welche Note liest ein $instrument, damit dies klingt?';
  }

  @override
  String get transposeWriteHint =>
      'Ein transponierendes Instrument liest eine andere Note als die, die klingt.';

  @override
  String get gameBowing => 'Bogenstrich';

  @override
  String get gameBowingSubtitle => 'Lies Auf- und Abstrich-Zeichen';

  @override
  String get bowingPrompt => 'Welcher Bogenstrich ist markiert?';

  @override
  String get bowDown => 'Abstrich';

  @override
  String get bowUp => 'Aufstrich';

  @override
  String get gameWhichBeat => 'Welche Zählzeit?';

  @override
  String get gameWhichBeatSubtitle => 'Tippe die Zählzeit der farbigen Note';

  @override
  String get whichBeatPrompt => 'Auf welche Zählzeit fällt die farbige Note?';

  @override
  String get gameStrongBeat => 'Starke Zählzeit?';

  @override
  String get gameStrongBeatSubtitle =>
      'Ist die markierte Zählzeit betont oder unbetont?';

  @override
  String strongBeatPrompt(int beat) {
    return 'Zählzeit $beat: betont oder unbetont?';
  }

  @override
  String get strongBeatStrong => 'Betont';

  @override
  String get strongBeatWeak => 'Unbetont';

  @override
  String get strongBeatReplay => 'Zählzeiten nochmal hören';

  @override
  String get workshopExportAbc => 'ABC exportieren';

  @override
  String get workshopCopy => 'Kopieren';

  @override
  String get workshopCopied => 'ABC in die Zwischenablage kopiert';

  @override
  String get gameTimeSignature => 'Taktarten';

  @override
  String get gameTimeSignatureSubtitle =>
      'Lies die Taktart (auch C und Alla breve)';

  @override
  String get timeSignaturePrompt => 'Wie viele Zählzeiten hat ein Takt?';

  @override
  String get gameDuet => 'Duett';

  @override
  String get gameDuetSubtitle => 'Lies die markierte Stimme im Zweiersystem';

  @override
  String get duetPrompt => 'Benenne die markierte Note';

  @override
  String get gameReadVoice => 'Stimmen lesen';

  @override
  String get gameReadVoiceSubtitle =>
      'Verfolge eine Stimme im Akkord (Sopran bis Bass)';

  @override
  String readVoicePrompt(String voice) {
    return 'Welche Note singt der $voice?';
  }

  @override
  String get readVoiceHear => 'Diese Stimme hören';

  @override
  String get voiceSoprano => 'Sopran';

  @override
  String get voiceAlto => 'Alt';

  @override
  String get voiceTenor => 'Tenor';

  @override
  String get voiceBass => 'Bass';

  @override
  String get gameWhichVoice => 'Welche Stimme?';

  @override
  String get gameWhichVoiceSubtitle =>
      'Die markierte Note — Sopran, Alt, Tenor oder Bass?';

  @override
  String get whichVoicePrompt => 'Welche Stimme singt die markierte Note?';

  @override
  String get gameHearVoice => 'Stimme hören';

  @override
  String get gameHearVoiceSubtitle => 'Hör zu — welche Stimme hörst du allein?';

  @override
  String get hearVoicePrompt =>
      'Der Akkord klingt, dann eine Stimme. Welche war es?';

  @override
  String get gameSpacingRead => 'Eng oder weit?';

  @override
  String get gameSpacingReadSubtitle =>
      'Lies die SATB-Lage — gedrängt oder gespreizt?';

  @override
  String get spacingReadPrompt => 'Stehen die Oberstimmen eng oder weit?';

  @override
  String get spacingClose => 'Eng';

  @override
  String get spacingOpen => 'Weit';

  @override
  String get hearVoiceReplay => 'Nochmal abspielen';

  @override
  String get gamePerformIt => 'Spiel es!';

  @override
  String get gamePerformItSubtitle =>
      'Spiele oder singe die Note, die du siehst';

  @override
  String get performItPrompt => 'Spiele oder singe diese Note!';

  @override
  String get performItOnTarget => 'Getroffen!';

  @override
  String get performItSkip => 'Überspringen';

  @override
  String get gameSingBack => 'Sing nach';

  @override
  String get gameSingBackSubtitle => 'Höre eine Note und singe sie nach';

  @override
  String get singBackPrompt => 'Singe die Note, die du gehört hast!';

  @override
  String get singBackListen => 'Nochmal hören';

  @override
  String get gameCelloPlayIt => 'Spiel es!';

  @override
  String get gameCelloPlayItSubtitle =>
      'Spiele die Note auf deinem echten Cello — das Mikro hört zu';

  @override
  String get celloPlayItPrompt => 'Spiele diese Note auf deinem Cello!';

  @override
  String celloPlayItOpenString(String string) {
    return '$string-Saite — leer';
  }

  @override
  String celloPlayItFingered(String string, int finger) {
    return '$string-Saite — Finger $finger';
  }

  @override
  String get moduleDrums => 'Schlagzeug';

  @override
  String get moduleDrumsSubtitle => 'Rhythmen lesen und spielen';

  @override
  String get gameDrumRead => 'Trommeln lesen';

  @override
  String get gameDrumReadSubtitle =>
      'Lies den Rhythmus und tippe ihn auf der Trommel';

  @override
  String get drumReadHint =>
      'Tippe die Trommel bei jeder Note, im Takt des Klicks.';

  @override
  String get drumReadGo => 'Los!';

  @override
  String beatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge',
      one: '1 Schlag',
    );
    return '$_temp0';
  }

  @override
  String get clefBass => 'Bassschlüssel';

  @override
  String get clefTenor => 'Tenorschlüssel';

  @override
  String get gameLineSpace => 'Linie oder Zwischenraum?';

  @override
  String get gameLineSpaceSubtitle => 'Wische: Linie oder Zwischenraum?';

  @override
  String get gameFallingNotes => 'Notenregen';

  @override
  String get gameFallingNotesSubtitle => 'Benenne die Noten, bevor sie landen!';

  @override
  String get gameConnectLine => 'Noten verbinden';

  @override
  String get gameConnectLineSubtitle =>
      'Ziehe eine Linie von jeder Note zu ihrem Namen';

  @override
  String get connectLinePrompt => 'Verbinde jede Note mit ihrem Namen!';

  @override
  String get gameLedgerLeap => 'Hilfslinien zählen';

  @override
  String get gameLedgerLeapSubtitle =>
      'Zähle die kleinen Hilfslinien über oder unter dem Notensystem';

  @override
  String get ledgerLeapPrompt => 'Wie viele Hilfslinien?';

  @override
  String get gameFallingKeys => 'Fallende Tasten';

  @override
  String get gameFallingKeysSubtitle =>
      'Spiele jede fallende Note auf dem Klavier, bevor sie landet!';

  @override
  String get gameConnectSymbols => 'Symbole verbinden';

  @override
  String get gameConnectSymbolsSubtitle =>
      'Ziehe eine Linie von jedem Notenwert zu seinem Namen';

  @override
  String get connectSymbolsPrompt => 'Verbinde jedes Symbol mit seinem Namen!';

  @override
  String get gameConnectIntervals => 'Schritte verbinden';

  @override
  String get gameConnectIntervalsSubtitle =>
      'Zähle die Notennamen in jedem Intervall und verbinde es mit seiner Zahl';

  @override
  String get connectIntervalsPrompt =>
      'Wie weit? Verbinde jedes Intervall mit seiner Zahl!';

  @override
  String get gameConnectDynamics => 'Dynamik verbinden';

  @override
  String get gameConnectDynamicsSubtitle =>
      'Verbinde jedes Dynamikzeichen mit seiner Lautstärke (pp = sehr leise)';

  @override
  String get connectDynamicsPrompt =>
      'Wie laut? Verbinde jedes Zeichen mit seiner Bedeutung!';

  @override
  String get dynVerySoft => 'sehr leise';

  @override
  String get dynSoft => 'leise';

  @override
  String get dynMediumSoft => 'etwas leise';

  @override
  String get dynMediumLoud => 'etwas laut';

  @override
  String get dynLoud => 'laut';

  @override
  String get dynVeryLoud => 'sehr laut';

  @override
  String get gameConnectRests => 'Pausen verbinden';

  @override
  String get gameConnectRestsSubtitle =>
      'Verbinde jede Pause mit der Note, so lang wie sie dauert';

  @override
  String get connectRestsPrompt =>
      'Wie lang ist die Stille? Verbinde jede Pause mit ihrer Note!';

  @override
  String get gameConnectTempo => 'Tempo-Wörter verbinden';

  @override
  String get gameConnectTempoSubtitle =>
      'Verbinde jedes italienische Tempo-Wort mit seiner Bedeutung (Largo = sehr langsam)';

  @override
  String get connectTempoPrompt =>
      'Wie schnell? Verbinde jedes Tempo-Wort mit seiner Bedeutung!';

  @override
  String get tempoVerySlow => 'sehr langsam';

  @override
  String get tempoSlow => 'langsam';

  @override
  String get tempoWalking => 'Schritttempo';

  @override
  String get tempoModerate => 'mäßig';

  @override
  String get tempoFast => 'schnell';

  @override
  String get tempoLively => 'lebhaft';

  @override
  String get tempoVeryFast => 'sehr schnell';

  @override
  String get explainTitle => 'Gut zu wissen';

  @override
  String get explainNext => 'Weiter';

  @override
  String get explainClose => 'Erklärung schließen';

  @override
  String explainBpm(int bpm) {
    return 'ca. $bpm Schläge pro Minute';
  }

  @override
  String get explainAxisSoft => 'leise';

  @override
  String get explainAxisLoud => 'laut';

  @override
  String get explainAxisSlow => 'langsam';

  @override
  String get explainAxisFast => 'schnell';

  @override
  String get termPpMeaning => 'sehr leise';

  @override
  String get termPpInfo => 'Ganz zart spielen – fast wie ein Flüstern.';

  @override
  String get termPMeaning => 'leise';

  @override
  String get termPInfo => 'Ruhig und leise spielen.';

  @override
  String get termMpMeaning => 'halbleise (mäßig leise)';

  @override
  String get termMpInfo =>
      '„Mezzo“ heißt „halb“: etwas lauter als piano, aber noch leise.';

  @override
  String get termMfMeaning => 'halblaut (mäßig laut)';

  @override
  String get termMfInfo =>
      '„Mezzo“ heißt „halb“: etwas leiser als forte – eine mittlere Lautstärke.';

  @override
  String get termFMeaning => 'laut';

  @override
  String get termFInfo => 'Kräftig und laut spielen.';

  @override
  String get termFfMeaning => 'sehr laut';

  @override
  String get termFfInfo => 'Mit voller Kraft spielen – ganz laut.';

  @override
  String get termCrescMeaning => 'lauter werden';

  @override
  String get termCrescInfo =>
      'Die Musik wird nach und nach lauter. Die Gabel öffnet sich: <';

  @override
  String get termDimMeaning => 'leiser werden';

  @override
  String get termDimInfo =>
      'Die Musik wird nach und nach leiser. Die Gabel schließt sich: > (Decrescendo heißt dasselbe.)';

  @override
  String get termLargoMeaning => 'breit, sehr langsam';

  @override
  String get termLargoInfo =>
      'Langsam und feierlich – jeder Ton bekommt viel Zeit.';

  @override
  String get termAdagioMeaning => 'langsam';

  @override
  String get termAdagioInfo =>
      'Ruhig und gemächlich – „adagio“ heißt etwa „bequem“.';

  @override
  String get termAndanteMeaning => 'gehend';

  @override
  String get termAndanteInfo =>
      'Etwa so schnell, wie man gemütlich spazieren geht.';

  @override
  String get termModeratoMeaning => 'mäßig';

  @override
  String get termModeratoInfo =>
      'Weder langsam noch schnell – ein mittleres Tempo.';

  @override
  String get termAllegroMeaning => 'schnell, munter';

  @override
  String get termAllegroInfo =>
      'Flott und fröhlich – „allegro“ heißt eigentlich „heiter“.';

  @override
  String get termVivaceMeaning => 'lebhaft';

  @override
  String get termVivaceInfo =>
      'Lebendig und schwungvoll, meist noch etwas schneller als Allegro.';

  @override
  String get termPrestoMeaning => 'sehr schnell';

  @override
  String get termPrestoInfo => 'Sehr schnell und flink.';

  @override
  String get termAccelMeaning => 'schneller werden';

  @override
  String get termAccelInfo =>
      'Das Tempo zieht nach und nach an – die Schläge rücken zusammen.';

  @override
  String get termRitMeaning => 'langsamer werden';

  @override
  String get termRitInfo =>
      'Das Tempo wird nach und nach langsamer – oft am Ende eines Stücks.';

  @override
  String get termStaccatoMeaning => 'kurz, abgestoßen';

  @override
  String get termStaccatoInfo =>
      'Ein Punkt an der Note: kurz spielen, mit einer kleinen Lücke danach.';

  @override
  String get termLegatoMeaning => 'gebunden';

  @override
  String get termLegatoInfo =>
      'Die Töne fließen ohne Lücke ineinander – oft zeigt das ein Bogen.';

  @override
  String get termTenutoMeaning => 'gehalten';

  @override
  String get termTenutoInfo =>
      'Ein kleiner Strich: den Ton seine ganze Länge aushalten.';

  @override
  String get termAccentMeaning => 'betont';

  @override
  String get termAccentInfo =>
      'Ein Keil >: diesen Ton stärker spielen als die anderen.';

  @override
  String get termMarcatoMeaning => 'stark betont';

  @override
  String get termMarcatoInfo =>
      'Ein kleines Dach ^: noch kräftiger betont als ein Akzent.';

  @override
  String get gameConnectBeats => 'Schläge verbinden';

  @override
  String get gameConnectBeatsSubtitle =>
      'Verbinde jede Note damit, wie viele Schläge sie im 4/4-Takt dauert';

  @override
  String get connectBeatsPrompt =>
      'Wie viele Schläge? Verbinde jede Note mit ihrer Zahl (im 4/4-Takt)!';

  @override
  String get gameConnectDegrees => 'Tonstufen verbinden';

  @override
  String get gameConnectDegreesSubtitle =>
      'Ordne jeder Stufennummer ihren Namen zu (1 = Tonika, 5 = Dominante)';

  @override
  String get connectDegreesPrompt =>
      'Ordne jede Tonstufen-Nummer ihrem Namen zu — tippe zum Hören!';

  @override
  String get degreeTonic => 'Tonika';

  @override
  String get degreeSupertonic => 'Supertonika';

  @override
  String get degreeMediant => 'Mediante';

  @override
  String get degreeSubdominant => 'Subdominante';

  @override
  String get degreeDominant => 'Dominante';

  @override
  String get degreeSubmediant => 'Submediante';

  @override
  String get degreeLeadingTone => 'Leitton';

  @override
  String get gameConnectTime => 'Taktarten verbinden';

  @override
  String get gameConnectTimeSubtitle =>
      'Ordne jeder Taktart zu, was ihre Zahlen bedeuten';

  @override
  String get connectTimePrompt =>
      'Was bedeuten die Zahlen? Verbinde jede Taktart mit ihren Schlägen!';

  @override
  String get timeSigMeaning44 => 'Vier Viertel-Schläge';

  @override
  String get timeSigMeaning34 => 'Drei Viertel-Schläge';

  @override
  String get timeSigMeaning24 => 'Zwei Viertel-Schläge';

  @override
  String get timeSigMeaning68 => 'Sechs Achtel-Schläge';

  @override
  String get timeSigMeaning22 => 'Zwei Halbe-Schläge';

  @override
  String get timeSigMeaning98 => 'Neun Achtel-Schläge';

  @override
  String get timeSigMeaning128 => 'Zwölf Achtel-Schläge';

  @override
  String get timeSigMeaning54 => 'Fünf Viertel-Schläge';

  @override
  String get gameConnectKeysig => 'Vorzeichen verbinden';

  @override
  String get gameConnectKeysigSubtitle =>
      'Ordne jeder Tonart zu, wie viele Kreuze oder Be sie hat';

  @override
  String get connectKeysigPrompt =>
      'Wie viele Kreuze oder Be? Verbinde jede Tonart mit ihrer Anzahl!';

  @override
  String get keySigNone => 'Keine Vorzeichen';

  @override
  String keySigSharps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kreuze',
      one: '1 Kreuz',
    );
    return '$_temp0';
  }

  @override
  String keySigFlats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ♭',
      one: '1 ♭',
    );
    return '$_temp0';
  }

  @override
  String get gameConnectRoadmap => 'Wegweiser verbinden';

  @override
  String get gameConnectRoadmapSubtitle =>
      'Ordne jedem Navigationszeichen zu, was es dir sagt';

  @override
  String get connectRoadmapPrompt =>
      'Lies die Landkarte! Verbinde jeden Wegweiser mit seiner Bedeutung.';

  @override
  String get roadmapDaCapo => 'Zurück zum Anfang';

  @override
  String get roadmapDalSegno => 'Zurück zum Segno-Zeichen';

  @override
  String get roadmapFine => 'Das Ende — hier aufhören';

  @override
  String get roadmapCoda => 'Zum Schlussteil springen';

  @override
  String get roadmapSegno => 'Das Zeichen, zu dem du zurückspringst';

  @override
  String get roadmapAlFine => '…weiter bis Fine';

  @override
  String get roadmapAlCoda => '…dann zur Coda springen';

  @override
  String get beatCount4 => '4 Schläge';

  @override
  String get beatCount2 => '2 Schläge';

  @override
  String get beatCount1 => '1 Schlag';

  @override
  String get beatCountHalf => '½ Schlag';

  @override
  String get beatCountQuarter => '¼ Schlag';

  @override
  String get gameCommandCaller => 'Der Dirigent';

  @override
  String get gameCommandCallerSubtitle =>
      'Mach die Bewegung, die der Dirigent ansagt!';

  @override
  String get commandCallerHint =>
      'Tippen, halten oder wischen — bevor der Balken leer ist!';

  @override
  String get conductorPrompt => 'Folge dem Takt des Dirigenten!';

  @override
  String get commandTap => 'Tippen!';

  @override
  String get commandHold => 'Halten!';

  @override
  String get commandSwipeLeft => 'Nach links wischen!';

  @override
  String get commandSwipeRight => 'Nach rechts wischen!';

  @override
  String get commandSwipeUp => 'Nach oben wischen!';

  @override
  String get commandSwipeDown => 'Nach unten wischen!';

  @override
  String get gameKeySignature => 'Tonart-Detektiv';

  @override
  String get gameKeySignatureSubtitle => 'Lies die Vorzeichen — welche Tonart?';

  @override
  String get keySignaturePrompt => 'Welche Dur-Tonart ist das?';

  @override
  String keyMajorLabel(String name) {
    return '$name-Dur';
  }

  @override
  String get gameBeatRunner => 'Im Takt';

  @override
  String get gameBeatRunnerSubtitle =>
      'Tippe im Takt, wenn die Schläge die Linie erreichen!';

  @override
  String get beatRunnerHint => 'Tippe auf den Schlag!';

  @override
  String get beatPerfect => 'Perfekt!';

  @override
  String get beatGood => 'Gut!';

  @override
  String get beatMiss => 'Daneben';

  @override
  String get fallingSpeedUp => 'Schneller!';

  @override
  String fallingMultiplier(int mult) {
    return '×$mult';
  }

  @override
  String get lineSpacePrompt => 'Wische ← Linie   oder   Zwischenraum →';

  @override
  String get lineLabel => 'Linie';

  @override
  String get spaceLabel => 'Zwischenr.';

  @override
  String get noteOrderPrompt => 'Tippe die Noten von tief nach hoch!';

  @override
  String get noteOrderHint => 'Jede Note klingt, wenn du sie antippst.';

  @override
  String get valueOrderPrompt => 'Tippe die Noten von lang nach kurz!';

  @override
  String get valueOrderHint =>
      'Jeder Wert klingt in seiner Länge, wenn du ihn antippst.';

  @override
  String get noteMemoryPrompt => 'Finde die Paare: eine Note und ihr Name!';

  @override
  String noteMemoryMoves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Züge',
      one: '1 Zug',
    );
    return '$_temp0';
  }

  @override
  String get melodyDictationPrompt =>
      'Die erste Note ist da — ergänze die, die du hörst';

  @override
  String get dictationUndo => 'Zurück';

  @override
  String get whatIsThisSymbol => 'Wie heißt dieses Zeichen?';

  @override
  String get hearLength => 'Länge anhören';

  @override
  String get countAlong => 'Mitzählen';

  @override
  String get halfBeat => '½ Schlag';

  @override
  String get quarterBeat => '¼ Schlag';

  @override
  String symbolLength(String name, String length) {
    return '$name dauert $length';
  }

  @override
  String symbolLengthRest(String name, String length) {
    return '$name: $length Pause';
  }

  @override
  String roundOf(int current, int total) {
    return 'Runde $current von $total';
  }

  @override
  String get feedbackCorrect => 'Richtig!';

  @override
  String get feedbackTryAgain => 'Ups — versuch es nochmal!';

  @override
  String resultScore(int score) {
    return 'Punkte: $score';
  }

  @override
  String resultTime(String time) {
    return 'Deine Zeit: $time';
  }

  @override
  String resultBest(String time) {
    return 'Bestzeit: $time';
  }

  @override
  String get resultNewBest => 'Neue Bestzeit! 🎉';

  @override
  String get learnersTitle => 'Wer lernt hier?';

  @override
  String get learnerDefaultName => 'Spieler 1';

  @override
  String get learnerAdd => 'Profil hinzufügen';

  @override
  String get learnerNameHint => 'Name';

  @override
  String get learnerRename => 'Umbenennen';

  @override
  String get learnerDelete => 'Löschen';

  @override
  String learnerDeleteConfirm(String name) {
    return '$name mit dem gesamten Fortschritt, den Liedern und gespeicherten Projekten löschen? Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get learnerBackup => 'Fortschritt sichern';

  @override
  String learnerBackupSubtitle(String name) {
    return 'Sterne, Wiederholungsdaten, Lieder und Projekte von $name in einer Datei speichern';
  }

  @override
  String get learnerRestore => 'Aus Sicherung wiederherstellen';

  @override
  String get learnerRestoreSubtitle =>
      'Fügt die Sicherung als neues Profil hinzu — nichts wird überschrieben';

  @override
  String learnerRestored(String name) {
    return '$name wiederhergestellt';
  }

  @override
  String get learnerRestoreFailed =>
      'Diese Datei ist keine CometBeat-Fortschrittssicherung';

  @override
  String get learnerStorageFailed =>
      'Kein Zugriff auf die Lerndaten. Prüfe den Speicher und versuche es erneut.';

  @override
  String get learnerBackupSaved => 'Sicherung gespeichert';

  @override
  String get learnerSwitchTitle => 'Wer spielt?';

  @override
  String a11yPianoKey(int n) {
    return 'Klaviertaste $n';
  }

  @override
  String a11yFretCell(int string, int fret) {
    return 'Saite $string, Bund $fret';
  }

  @override
  String get dawTrackFx => 'Spur-FX';

  @override
  String get dawCopyChainToSelectedTracks =>
      'Kette auf ausgewählte Spuren kopieren';

  @override
  String get dawCopyChainToAllTracks => 'Kette auf alle Spuren kopieren';

  @override
  String get dawApplyPresetToSelectedTracks =>
      'Preset auf ausgewählte Spuren anwenden';

  @override
  String get dawAddEffectToSelectedTracks =>
      'Effekt zu ausgewählten Spuren hinzufügen';

  @override
  String get dawApplyPreset => 'Preset anwenden';

  @override
  String get dawAddEffect => 'Effekt hinzufügen';

  @override
  String get dawNoTrackEffects => 'Keine Spur-Effekte';

  @override
  String get dawSavedChains => 'Gespeicherte Ketten';

  @override
  String get dawCopyChain => 'Kette kopieren';

  @override
  String get dawPasteChain => 'Kette einfügen';

  @override
  String get dawStretchQuality => 'Stretch-Qualität';

  @override
  String get dawClipTempoQuestion => 'In welchem Tempo ist dieser Clip?';

  @override
  String get dawMasterFx => 'Master-FX';

  @override
  String get dawOutputBus => 'Ausgangsbus';

  @override
  String get dawNoMasterEffects => 'Keine Master-Effekte';

  @override
  String get dawBuses => 'Busse';

  @override
  String get dawAddBus => 'Bus hinzufügen';

  @override
  String get dawRouteSelectedToMaster => 'Auswahl zum Master leiten';

  @override
  String get dawNoBuses => 'Keine Busse';

  @override
  String get dawMaster => 'Master';

  @override
  String get dawRenameBus => 'Bus umbenennen';

  @override
  String get dawBusName => 'Busname';

  @override
  String get dawRouteSelectedToBus => 'Ausgewählte Spuren zu diesem Bus leiten';

  @override
  String get dawRemoveBus => 'Bus entfernen';

  @override
  String get dawNoBusEffects => 'Keine Bus-Effekte';

  @override
  String get dawRangeGain => 'Bereichspegel';

  @override
  String get dawTrackAutomation => 'Spur-Automation';

  @override
  String get dawMoveUp => 'Nach oben';

  @override
  String get dawMoveDown => 'Nach unten';

  @override
  String get dawRemoveEffect => 'Effekt entfernen';

  @override
  String get dawTakes => 'Takes';

  @override
  String get dawStackAsTake => 'Als weiteren Take stapeln';

  @override
  String get dawStackAsTakeHint => 'Verschiebt ihn hinein — rückgängig machbar';

  @override
  String get dawClipGainLabel => 'Clip-Pegel';

  @override
  String get dawRemovePoint => 'Punkt entfernen';

  @override
  String get dawCurve => 'Kurve';

  @override
  String get dawAuto => 'Auto';

  @override
  String get dawEdit => 'Bearbeiten';

  @override
  String get dawExportMix => 'Mix';

  @override
  String get dawExportStems => 'Stems';

  @override
  String get dawExportNotes => 'Noten (MusicXML, MIDI, PDF …)';

  @override
  String get dawExportProjectFile => 'Projektdatei';

  @override
  String get dawExportMixTitle => 'Mix exportieren';

  @override
  String get dawWholeLength => 'Ganze Länge';

  @override
  String get dawMarkedRange => 'Markierter Bereich';

  @override
  String get dawNormalizePeak => 'Spitzenpegel normalisieren';

  @override
  String get dawChooseFormat => 'Format wählen';

  @override
  String get dawClipFx => 'Clip-FX';

  @override
  String get dawCopyFxToSelectedClips => 'FX auf ausgewählte Clips kopieren';

  @override
  String get dawApplyPresetToSelectedClips =>
      'Preset auf ausgewählte Clips anwenden';

  @override
  String get dawAddEffectToSelectedClips =>
      'Effekt zu ausgewählten Clips hinzufügen';

  @override
  String get dawClipEnvelope => 'Clip-Hüllkurve';

  @override
  String get dawCrossfadeNext => 'Überblenden zum nächsten';

  @override
  String get dawTranscribeToNotation => 'Transkribieren → Noten';

  @override
  String get dawTranscribing => 'Audio wird transkribiert …';

  @override
  String get dawTranscribedClipAdded =>
      'Ein aus dem Audio transkribierter Noten-Clip wurde hinzugefügt.';

  @override
  String get dawLoudness => 'Lautheit';

  @override
  String get dawMarkIn => 'Anfang markieren';

  @override
  String get dawMarkOut => 'Ende markieren';

  @override
  String get dawPreset => 'Preset';

  @override
  String get dawTrackAuto => 'Spur-Auto';

  @override
  String get dawRangeFade => 'Bereichs-Blende';

  @override
  String get dawUnmute => 'Stumm aus';

  @override
  String get dawRangeMute => 'Bereich stumm';

  @override
  String get dawRippleDelete => 'Löschen und aufrücken';

  @override
  String get dawRippleInsert => 'Einfügen und verschieben';

  @override
  String get dawConversionLossy => 'Bei dieser Umwandlung geht etwas verloren';

  @override
  String get instrEdTitle => 'Instrument bearbeiten';

  @override
  String get instrEdAdditiveVoice => 'Additive Stimme';

  @override
  String get instrEdMidiKey => 'MIDI-Taste';

  @override
  String get instrEdNoZones => 'Keine zugeordneten Zonen';

  @override
  String get instrEdMappedNote => 'Zugeordnete Note';

  @override
  String get instrEdAddMapping => 'Tastenzuordnung hinzufügen';

  @override
  String get instrEdRemap => 'Gewählte Taste neu zuordnen';

  @override
  String get instrEdRemoveMapping => 'Tastenzuordnung entfernen';

  @override
  String get instrEdLoopEditor => 'Schleifen-Editor';

  @override
  String get instrEdPingPongLoop => 'Ping-Pong-Schleife';

  @override
  String get instrEdPingPongLoopHint => 'Läuft vor und zurück';

  @override
  String get instrEdSustainLoopEditor => 'Sustain-Schleifen-Editor';

  @override
  String get instrEdPingPongSustain => 'Ping-Pong-Sustain';

  @override
  String get instrEdPingPongSustainHint =>
      'Läuft vor und zurück, solange die Note gehalten wird';

  @override
  String get instrEdBaseNote => 'Grundton (Stimmung)';

  @override
  String get instrEdSampleVolume => 'Sample-Lautstärke';

  @override
  String get instrEdVolumeEnvelope => 'Native Lautstärke-Hüllkurve';

  @override
  String get instrEdEditVolumeEnvelope =>
      'Native Lautstärke-Hüllkurve bearbeiten';

  @override
  String get instrEdPanEnvelope => 'Native Panorama-Hüllkurve';

  @override
  String get instrEdEditPanEnvelope => 'Native Panorama-Hüllkurve bearbeiten';

  @override
  String get instrEdPitchEnvelope => 'Native Tonhöhen-Hüllkurve';

  @override
  String get instrEdEditPitchEnvelope => 'Native Tonhöhen-Hüllkurve bearbeiten';

  @override
  String get instrEdNewNoteAction => 'Aktion bei neuer Note';

  @override
  String get instrEdActionCut => 'Abschneiden';

  @override
  String get instrEdActionContinue => 'Weiterklingen';

  @override
  String get instrEdActionNoteOff => 'Note aus';

  @override
  String get instrEdActionFade => 'Ausblenden';

  @override
  String get instrEdDuplicateCheck => 'Duplikat-Prüfung';

  @override
  String get instrEdNone => 'Keine';

  @override
  String get instrEdDupNote => 'Note';

  @override
  String get instrEdDupSample => 'Sample';

  @override
  String get instrEdDuplicateAction => 'Aktion bei Duplikat';

  @override
  String get instrEdFadeout => 'Ausklingzeit';

  @override
  String get instrEdSustainPoint => 'Sustain-Punkt';

  @override
  String get instrEdLoopStart => 'Schleifenanfang';

  @override
  String get instrEdLoopEnd => 'Schleifenende';

  @override
  String get instrEdMacros => 'Instrument-Makros';

  @override
  String get instrEdAddMacro => 'Makro hinzufügen';

  @override
  String get instrEdNoMacros =>
      'Keine Makros — füge eines hinzu, um die Note pro Tick zu modulieren.';

  @override
  String get instrEdEditMacro => 'Makro bearbeiten';

  @override
  String get instrEdRemoveMacro => 'Makro entfernen';

  @override
  String get instrEdSteps => 'Schritte';

  @override
  String get instrEdTo => 'bis';

  @override
  String get instrEdReleaseAt => 'Release bei';

  @override
  String get dawExportMixDetail => 'Alles in einer Datei';

  @override
  String get dawExportStemsDetail => 'Eine Datei pro Spur';

  @override
  String get dawExportProjectDetail => 'Wieder öffnen und weiterbearbeiten';

  @override
  String get tabArticulateTechniques => 'Spieltechniken hörbar machen';

  @override
  String get tabLoopBar => 'Takt wiederholen';

  @override
  String get tabSpeedTrainer => 'Tempo-Trainer';

  @override
  String get tabNoStaff => 'Ohne Notenzeile';

  @override
  String get tabGrandStaff => 'Klaviersystem';

  @override
  String get tabInstrumentDefault => 'Standard';

  @override
  String get tabMeter => 'Taktart';

  @override
  String get tabTriplet => 'Triole';

  @override
  String get tabBuildChord => 'Akkord bauen';

  @override
  String get trackerBeatsAndBars => 'Schläge und Takte';

  @override
  String get trackerFollowPattern => 'Dem Pattern folgen';

  @override
  String get trackerPianoRollHint =>
      'Höhere Töne rechts; die Zeit läuft nach unten.';

  @override
  String get trackerOverviewHint =>
      'Tippe, um dorthin zu springen. Halte und ziehe einen Block, um ihn zu verschieben.';

  @override
  String get exportSoundFile => 'Klangdatei';

  @override
  String get exportSongRenderedDetail => 'Das ganze Stück als Audio';

  @override
  String get exportTrackerModule => 'Tracker-Modul';

  @override
  String get exportTrackerModuleDetail =>
      '.mod · .xm · .it · .s3m — was andere Tracker lesen';

  @override
  String get exportForNotationPrograms => 'Für Notationsprogramme';

  @override
  String get trackerSongOverview => 'Stück-Übersicht';

  @override
  String get trackerPianoRoll => 'Pianorolle';

  @override
  String get audioExportFormat => 'Format';

  @override
  String get audioExportSampleRate => 'Abtastrate';

  @override
  String get audioExportConversion => 'Umrechnung';

  @override
  String get audioExportBitDepth => 'Bittiefe';

  @override
  String get audioExportDither => 'Dither';

  @override
  String get audioExportDitherHint =>
      'Weichere Ausblendungen (fügt ein leises Grundrauschen hinzu)';

  @override
  String get audioExportBitrate => 'Bitrate';

  @override
  String get audioExportMp3Encoder => 'MP3-Encoder';

  @override
  String audioExportAction(String format) {
    return '$format exportieren';
  }

  @override
  String get audioExportQualityFast => 'Schnell';

  @override
  String get audioExportQualityGood => 'Gut';

  @override
  String get audioExportQualityBest => 'Beste';

  @override
  String get audioExportEncoderBuiltIn => 'Eingebaut';

  @override
  String get audioExportEncoderNative => 'System (schneller)';

  @override
  String get exportLoopRenderedDetail => 'Die Schleife als Audio';

  @override
  String get exportShareCodeDetail =>
      'Ein kurzer Code, den jemand anderes einfügen kann';

  @override
  String get errorLogTitle => 'Fehlerprotokoll';

  @override
  String errorLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler aufgezeichnet',
      one: '1 Fehler aufgezeichnet',
      zero: 'Nichts aufgezeichnet',
    );
    return '$_temp0';
  }

  @override
  String get errorLogEmpty =>
      'Auf diesem Gerät wurden keine Fehler aufgezeichnet.';

  @override
  String get errorLogCopy => 'Alles kopieren';

  @override
  String get errorLogCopied => 'Fehlerprotokoll kopiert';

  @override
  String get errorLogClear => 'Protokoll leeren';

  @override
  String get soundfontDownloadGm => 'General MIDI herunterladen';

  @override
  String get soundfontLoad => 'SoundFont laden';

  @override
  String get soundfontWebHint =>
      'Zum Herunterladen von General-MIDI-SoundFonts brauchst du die installierte App. Wähle im Browser eine lokale .sf2- oder .sf3-Datei.';

  @override
  String get soundfontOpenHint =>
      'Öffne eine .sf2- oder .sf3-SoundFont, um ihre Instrumente zu durchsuchen.';

  @override
  String get soundfontChooseFile => 'SoundFont-Datei wählen …';

  @override
  String get soundfontDownloadGmEllipsis => 'General MIDI herunterladen …';

  @override
  String get soundfontSearch => 'Instrumente suchen';

  @override
  String get soundfontChangeFile => 'Datei wechseln';

  @override
  String get soundfontUse => 'Diesen Klang verwenden';

  @override
  String get fxRackEmpty =>
      'Keine Effekte — der Klang läuft unverändert durch.';

  @override
  String get fxRackMoveEarlier => 'Nach vorn';

  @override
  String get fxRackMoveLater => 'Nach hinten';

  @override
  String get keymapEmpty =>
      'Auf diesem Bildschirm gibt es noch keine Tastenkürzel.';

  @override
  String get trackerNoNotesOnChannel => 'Noch keine Noten auf diesem Kanal.';

  @override
  String get exportNothingYet => 'Noch nichts zu exportieren.';

  @override
  String dawPartN(int n) {
    return 'Stimme $n';
  }

  @override
  String dawSummaryWhole(String summary) {
    return 'Ganze Länge: $summary';
  }

  @override
  String dawSummaryTrack(String summary) {
    return 'Diese Spur: $summary';
  }

  @override
  String dawSummaryRange(String summary) {
    return 'Markierter Bereich: $summary';
  }

  @override
  String dawDurationValue(String value) {
    return 'Dauer $value';
  }

  @override
  String dawPeakValue(String value) {
    return 'Spitze $value';
  }

  @override
  String dawExportPeakValue(String value) {
    return 'Export-Spitze $value';
  }

  @override
  String dawWidthPercent(int percent) {
    return '$percent % Breite';
  }

  @override
  String dawNSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String dawTranscribeFailed(String error) {
    return 'Transkription fehlgeschlagen: $error';
  }

  @override
  String dawFadeInCurve(String curve) {
    return 'Einblenden $curve';
  }

  @override
  String dawFadeOutCurve(String curve) {
    return 'Ausblenden $curve';
  }

  @override
  String dawRoutedToBusN(int n) {
    return 'Zu Bus $n geleitet';
  }

  @override
  String dawRoutedTo(String bus) {
    return 'Zu $bus geleitet';
  }

  @override
  String dawBusSends(int count) {
    return '$count Bus-Sends';
  }

  @override
  String dawBusN(int n) {
    return 'Bus $n';
  }

  @override
  String dawTrackCount(int count) {
    return '$count Spuren';
  }

  @override
  String dawStartPercent(int percent) {
    return 'Anfang $percent %';
  }

  @override
  String dawEndPercent(int percent) {
    return 'Ende $percent %';
  }

  @override
  String dawTakeN(int n) {
    return 'Take $n';
  }

  @override
  String dawEditAutomation(String label) {
    return '$label-Automation bearbeiten';
  }

  @override
  String dawPointCount(int count) {
    return '$count Punkte';
  }

  @override
  String dawPointN(int n) {
    return 'Punkt $n';
  }

  @override
  String dawAutomate(String label) {
    return '$label automatisieren';
  }

  @override
  String get instrEdDisabled => 'Aus';

  @override
  String instrEdRemovePointN(int n) {
    return 'Punkt $n entfernen';
  }

  @override
  String instrEdStepCount(int count) {
    return '$count Schritte';
  }

  @override
  String instrEdMacroTitle(String target) {
    return '$target-Makro';
  }

  @override
  String instrEdMacroRangeHint(int lo, int hi) {
    return 'Bereich $lo…$hi · ziehe einen Balken, um seinen Wert zu setzen';
  }

  @override
  String a11yStepCell(String row, int step) {
    return '$row, Schritt $step';
  }

  @override
  String get studioModeLabel => 'Studio-Werkzeuge';

  @override
  String get studioModeSubtitle =>
      'Zeigt Notenwerkstatt, Tracker, Tab-Editor, Loop-Studio, Audio-Editor und Projekte auf der Startseite. Für Ältere und Erwachsene.';

  @override
  String get showTimerLabel => 'Zeit anzeigen';

  @override
  String get answerExplanationsLabel => 'Antworten erklären';

  @override
  String get answerExplanationsSubtitle =>
      'Nach einer Antwort eine kurze „Gut zu wissen“-Karte zeigen (z. B. mezzoforte = halblaut). Aus: Die Runden gehen schneller weiter.';

  @override
  String get soundOnLabel => 'Ton';

  @override
  String get soundOnSubtitle =>
      'Noten, Akkorde und Klangeffekte (das Mikrofon bleibt an)';

  @override
  String get narrationOnLabel => 'Vorlesen';

  @override
  String get narrationOnSubtitle => 'Lektions- und Hilfetexte laut vorlesen';

  @override
  String get muteTooltip => 'Ton aus';

  @override
  String get unmuteTooltip => 'Ton an';

  @override
  String get howToPlayTooltip => 'Spielhilfe';

  @override
  String get tutorialNext => 'Weiter';

  @override
  String get tutorialGotIt => 'Verstanden!';

  @override
  String get tutorialListen => 'Anhören';

  @override
  String get tutorialTryCorrect => 'Richtig! 🎉';

  @override
  String get tutorialTryAgain => 'Fast — versuch es nochmal!';

  @override
  String get tutorialTryHint => 'Hier ist sie — tipp auf die grüne!';

  @override
  String get primerReadingTitle => 'Noten lesen';

  @override
  String get primerReadingStaff =>
      'Musik steht auf fünf Linien, dem Notensystem. Noten sitzen auf den Linien und in den Zwischenräumen.';

  @override
  String get primerReadingHigher =>
      'Je höher eine Note im System sitzt, desto höher klingt sie. Tippe auf Anhören und hör, wie sie nach oben steigt!';

  @override
  String get primerReadingNames =>
      'Jede Note hat einen Buchstabennamen: A H C D E F G. Diese hier ist E — tippe auf Anhören.';

  @override
  String get primerReadingTry =>
      'Jetzt du: Welchen Buchstabennamen hat diese Note?';

  @override
  String get primerValuesTitle => 'Wie lang ist eine Note?';

  @override
  String get primerValuesWhole =>
      'Die Form einer Note zeigt, wie LANG du sie hältst. Dieser offene Kopf ohne Hals ist eine ganze Note — ein langer Klang (4 Schläge).';

  @override
  String get primerValuesQuarter =>
      'Eine ausgefüllte Note mit Hals ist eine Viertelnote — ein kurzer Schlag. Vier Viertel dauern so lang wie eine ganze Note.';

  @override
  String get primerValuesRest =>
      'Eine Pause ist ein Schlag STILLE. Zähl sie mit, aber spiel nicht. Tippe auf Anhören und hör eine Pause.';

  @override
  String get primerValuesTry =>
      'Jetzt du: Wie viele Schläge dauert diese ganze Note?';

  @override
  String get primerMeasuresTitle => 'Einen Takt füllen';

  @override
  String get primerMeasuresBars =>
      'Musik wird durch Taktstriche in Takte geteilt. Eine Taktangabe wie 4/4 heißt: jeder Takt hat 4 Schläge.';

  @override
  String get primerMeasuresFill =>
      'Füll jeden Takt, bis die Schläge aufgehen. Vier Viertelnoten ergeben 4 Schläge — ein voller 4/4-Takt.';

  @override
  String get primerMeasuresHalf =>
      'Eine halbe Note dauert 2 Schläge, also füllen auch zwei Halbe einen 4/4-Takt.';

  @override
  String get primerMeasuresTry =>
      'Jetzt du: Wie viele Schläge füllen diesen 4/4-Takt?';

  @override
  String get primerScalesTitle => 'Was ist eine Tonleiter?';

  @override
  String get primerScalesLadder =>
      'Eine Tonleiter ist eine Leiter aus Tönen, Stufe für Stufe nach oben. Das ist C-Dur: C D E F G A H C.';

  @override
  String get primerScalesMajor =>
      'Eine Dur-Tonleiter klingt hell und fröhlich. Hör, wie C-Dur nach oben steigt.';

  @override
  String get primerScalesMinor =>
      'Eine Moll-Tonleiter klingt dunkler, etwas traurig. Hör a-Moll.';

  @override
  String get primerScalesTry =>
      'Jetzt du: Wie viele verschiedene Töne hat eine Dur-Tonleiter, bevor sie sich wiederholt?';

  @override
  String get primerIntervalsTry =>
      'Jetzt du: Zähl die Schritte von C bis E (C-D-E). Welche Zahl ist das?';

  @override
  String get primerChordsTitle => 'Einen Akkord bauen';

  @override
  String get primerChordsStack =>
      'Ein Akkord sind Töne, die GLEICHZEITIG klingen. Stapel drei Töne im Abstand und du hast einen Dreiklang — hier C E G.';

  @override
  String get primerChordsColour =>
      'Ein Dur-Dreiklang klingt hell, ein Moll-Dreiklang weicher und trauriger. Hör dir beide an.';

  @override
  String get primerChordsArpeggio =>
      'Du kannst einen Akkord auch Ton für Ton von unten nach oben spielen — das ist ein Arpeggio.';

  @override
  String get primerChordsTry =>
      'Jetzt du: Aus wie vielen Tönen besteht ein Dreiklang?';

  @override
  String get primerHarmonyTitle => 'Akkorde haben Aufgaben';

  @override
  String get primerHarmonyHome =>
      'Ein Akkord fühlt sich wie ZUHAUSE an — ruhig und fertig. Wir nennen ihn Tonika. Hör hin: Das ist C-Dur, das Zuhause.';

  @override
  String get primerHarmonyPull =>
      'Andere Akkorde ziehen WEG und wollen zurück nach Hause. Die Dominante zieht am stärksten — hör, wie sie gleich zum Zuhause zurücklehnt.';

  @override
  String get primerHarmonyCadence =>
      'Wenn Akkorde nach Hause → weg → nach Hause wandern, heißt diese kleine Reise zum Ruhepunkt eine Kadenz. Hör dir die ganze Reise an.';

  @override
  String get primerCompositionTitle => 'Eine Melodie erfinden';

  @override
  String get primerCompositionJourney =>
      'Eine Melodie ist eine kleine Reise aus Tönen — mal geht es aufwärts, mal wieder herunter. Summ mit, wenn sie steigt und fällt!';

  @override
  String get primerCompositionQuestion =>
      'Eine Melodie kann eine FRAGE stellen — sie bleibt oben in der Luft stehen, klingt noch nicht fertig, wie wartend.';

  @override
  String get primerCompositionAnswer =>
      '…dann gibt sie eine ANTWORT und kommt zum Zuhause herunter, zur Ruhe. Frage und Antwort ergeben einen Satz.';

  @override
  String get primerCelloTitle => 'Deine vier Saiten';

  @override
  String get primerCelloStrings =>
      'Das Cello hat vier Saiten. Von tief nach hoch heißen sie C, G, D, A — die tiefste Saite ist die dickste.';

  @override
  String get primerCelloBass =>
      'Cello-Töne stehen im Bassschlüssel, dem System für tiefe Klänge. Dieser tiefe Ton ist C, deine dickste Saite.';

  @override
  String get primerCelloFinger =>
      'Drück einen Finger auf eine Saite, um sie zu verkürzen, dann wird der Ton höher. Das Stimmgerät hört zu und zeigt, ob du genau triffst.';

  @override
  String get primerGuitarTitle => 'Sechs Saiten und Tabulatur';

  @override
  String get primerGuitarStrings =>
      'Eine Gitarre hat sechs Saiten. Von tief (dick) nach hoch (dünn): E, A, D, G, H, E — ja, an beiden Enden ein E!';

  @override
  String get primerGuitarTab =>
      'Gitarre kann man als Tabulatur (Tab) schreiben: sechs Linien, eine pro Saite. Eine Zahl ist der Bund zum Greifen; 0 heißt leere Saite.';

  @override
  String get primerGuitarPlay =>
      'Spiel den gezeigten Ton oder schrumme mit. Je dünner die Saite, desto höher klingt sie — vom tiefen E bis zum hohen E.';

  @override
  String get primerSongsTitle => 'Der Melodie folgen';

  @override
  String get primerSongsPick =>
      'Wähl ein Lied, das du kennst. Der Bildschirm zeigt seine Melodie als Notenreihe, von links nach rechts zu lesen.';

  @override
  String get primerSongsMarker =>
      'Eine Marke gleitet über die Melodie. Sing oder spiel jeden Ton, wenn er die Linie erreicht — wie einem hüpfenden Ball folgen.';

  @override
  String get primerKeyboardTitle => 'Die Klaviertasten';

  @override
  String get primerKeyboardWhite =>
      'Die weißen Tasten heißen A H C D E F G und wiederholen sich das ganze Klavier hinauf. Die schwarzen Tasten stehen in kleinen Gruppen aus zwei und drei.';

  @override
  String get primerKeyboardFindC =>
      'Finde das C: die weiße Taste direkt LINKS von jeder ZWEIER-Gruppe schwarzer Tasten. Von C aus hinauf: C D E F G A H C.';

  @override
  String get primerKeyboardHands =>
      'Klaviernoten nutzen zwei Systeme zugleich: das obere für die rechte Hand, das untere für die linke. Hör dir beide zusammen an.';

  @override
  String get primerTransposeTitle => 'Einen Ton lesen, einen anderen hören';

  @override
  String get primerTransposeSame =>
      'Die meisten Instrumente klingen so, wie sie notiert sind. Lies ein C, hör ein C — ganz einfach.';

  @override
  String get primerTransposeShift =>
      'Manche aber sind „transponierend“: eine Trompete in B liest ein C, doch heraus kommt ein B — etwas tiefer. Dieses Spiel rechnet das für dich um.';

  @override
  String get primerDrumsTitle => 'Schlagzeug lesen';

  @override
  String get primerDrumsWhat =>
      'Trommeln spielen keine hohen und tiefen Melodien — eine Trommel macht einfach BUMM oder TSS. Drum-Noten zeigen also WELCHE Trommel und WANN, keine Tonhöhe.';

  @override
  String get primerDrumsLines =>
      'Jede Linie und jeder Zwischenraum ist eine andere Trommel: ganz unten die große Trommel (Fußtritt), oben Snare und Becken. Von links nach rechts lesen und den Beat spielen.';

  @override
  String get primerBassTitle => 'Der Bassschlüssel';

  @override
  String get primerBassClef =>
      'Dieses tiefe System ist der Bassschlüssel (der F-Schlüssel). Ein Cello oder die linke Hand liest hier. Seine Linien und Zwischenräume bedeuten andere Töne als der Violinschlüssel.';

  @override
  String get primerBassMiddleC =>
      'Das eingestrichene C — das C in der Mitte des Klaviers — sitzt knapp über dem Bass-System, auf einer eigenen kleinen Hilfslinie.';

  @override
  String get primerLedgerTitle => 'Hilfslinien';

  @override
  String get primerLedgerMiddleC =>
      'Passt eine Note nicht auf die fünf Linien, malen wir eine kleine Extra-Linie nur für sie — eine Hilfslinie. Das eingestrichene C hängt an einer, direkt unter dem Violinsystem.';

  @override
  String get primerLedgerHigh =>
      'Je höher eine Note über das System steigt, desto mehr Hilfslinien braucht sie. Zähl sie wie die Sprossen einer Leiter.';

  @override
  String get primerAccidentalsTitle => 'Kreuz und B';

  @override
  String get primerAccidentalsSharp =>
      'Ein Kreuz ♯ vor einer Note hebt sie um den kleinsten Schritt, einen Halbton. Cis liegt einen Hauch höher als C.';

  @override
  String get primerAccidentalsFlat =>
      'Ein B ♭ senkt eine Note um einen Halbton. Des ist genau dieselbe Taste wie Cis — es lehnt sich nur von D herunter.';

  @override
  String get primerAccidentalsTry =>
      'Jetzt du: Welches Zeichen ERHÖHT eine Note?';

  @override
  String get primerSpacingTitle => 'Eng und weit';

  @override
  String get primerSpacingClose =>
      'In der ENGEN Lage stehen die oberen drei Stimmen dicht beieinander — die höchste Stimme und der Tenor liegen innerhalb einer Oktave.';

  @override
  String get primerSpacingOpen =>
      'In der WEITEN Lage sind die Oberstimmen gespreizt — die höchste Note liegt mehr als eine Oktave über dem Tenor.';

  @override
  String get primerSpacingTry =>
      'Jetzt du: Sind diese Oberstimmen eng oder weit?';

  @override
  String get primerStepSkipTitle => 'Schritt und Sprung';

  @override
  String get primerStepSkipStep =>
      'Ein SCHRITT geht zur Nachbar-Note — von einer Linie zum berührenden Zwischenraum, einen Buchstaben weiter: C zu D.';

  @override
  String get primerStepSkipSkip =>
      'Ein SPRUNG überspringt eine — von einer Linie gleich zur nächsten Linie: C zu E. Sprünge klingen hüpfender als Schritte.';

  @override
  String get primerStepSkipTry =>
      'Jetzt du: Ist das ein Schritt oder ein Sprung?';

  @override
  String get primerIntervalsTitle => 'Wie weit auseinander?';

  @override
  String get primerIntervalsCount =>
      'Der Abstand zwischen zwei Tönen ist ein Intervall. Zähl die Buchstaben mit beiden Enden: C bis E ist C-D-E — eine Terz (3).';

  @override
  String get primerIntervalsWide =>
      'Je größer der Abstand, desto größer die Zahl. C hinauf bis G ist eine Quinte (5): C-D-E-F-G.';

  @override
  String get primerIntervalsEar =>
      'Enge Intervalle klingen nah und sanft, weite offen und kräftig. Hör einen kleinen Abstand, dann einen großen.';

  @override
  String get primerIntervalsSong =>
      'Intervalle kennst du schon aus Liedern! Der Ruf des Kuckucks — „Kuck-uck“ — ist eine fallende kleine Terz. „Alle meine Entchen“ beginnt mit einer großen Sekunde aufwärts.';

  @override
  String get primerKeySigTitle => 'Vorzeichen (Tonart)';

  @override
  String get primerKeySigWhat =>
      'Statt jedes Kreuz einzeln zu schreiben, setzen wir sie einmal ganz an den Anfang — die Vorzeichen der Tonart. Sie gelten fürs ganze Stück. Das hier ist G-Dur: ein Kreuz, Fis.';

  @override
  String get primerKeySigCompare =>
      'C-Dur hat gar keine Vorzeichen. Hör dir C-Dur an — lauter weiße Tasten.';

  @override
  String get primerKeySigTry => 'Jetzt du: Wie viele Kreuze hat C-Dur?';

  @override
  String get primerTimeSigTitle => 'Taktarten';

  @override
  String get primerTimeSigFour =>
      'Die zwei Zahlen am Anfang sind die Taktart. Die obere Zahl sagt, wie viele Schläge in einen Takt passen — 4 heißt ein gleichmäßiger Vierer.';

  @override
  String get primerTimeSigThree =>
      'Setz oben eine 3 und jeder Takt hat drei Schläge — der sanfte Schwung eines Walzers. Zähl 1-2-3, 1-2-3.';

  @override
  String get primerTimeSigTry =>
      'Jetzt du: Wie viele Schläge hat ein 3/4-Takt?';

  @override
  String get primerChartTitle => 'Akkordsymbole';

  @override
  String get primerChartMajor =>
      'Über einer Melodie stehen oft Akkordsymbole. Ein einfacher Buchstabe meint einen Dur-Akkord: „C“ sagt dir, spiel einen C-Dur-Akkord.';

  @override
  String get primerChartMinor =>
      'Ein kleines „m“ hinter dem Buchstaben heißt Moll: „Am“ ist a-Moll — dieselbe Familie, aber weicher und trauriger.';

  @override
  String get primerUpbeatTitle => 'Mit dem Auftakt beginnen';

  @override
  String get primerUpbeatDownbeat =>
      'Die meisten Stücke beginnen auf Zählzeit 1 — dem betonten Taktanfang. Zähl „1-2-3-4“ und fang auf der 1 an.';

  @override
  String get primerUpbeatUpbeat =>
      'Ein Auftakt beginnt mit einer oder zwei Noten VOR dem ersten Taktstrich, die zur 1 hinführen. Hör hin — die Melodie holt Schwung.';

  @override
  String get primerEnharmonicTitle => 'Derselbe Ton, zwei Namen';

  @override
  String get primerEnharmonicSame =>
      'Diese Klaviertaste kann Fis oder Ges heißen — genau derselbe Klang, zwei Schreibweisen. Das sind „enharmonische“ Zwillinge.';

  @override
  String get primerEnharmonicTwins =>
      'Fis und Ges klingen also gleich. Weitere Zwillinge: Cis=Des, Dis=Es, Gis=As, Ais=B.';

  @override
  String get primerEnharmonicTry =>
      'Jetzt du: Klingen Fis und Ges gleich oder verschieden?';

  @override
  String get primerExpressionTitle => 'Schnell oder langsam, laut oder leise';

  @override
  String get primerExpressionTempo =>
      'Ausdruck ist das WIE des Spielens. Ein Teil ist das Tempo: hör diese Phrase erst langsam, dann schnell.';

  @override
  String get primerExpressionDynamics =>
      'Der andere Teil ist die Lautstärke (Dynamik): dieselbe Phrase leise (p), dann laut (f). Bei Charade nennst du, was du gehört hast.';

  @override
  String get primerRoadmapTitle => 'Musikalische Wegweiser';

  @override
  String get primerRoadmapDaCapo =>
      'Manche Zeichen sagen dir, wohin. Da Capo (D.C.) heißt „von vorn“ — spring zurück zum Anfang und spiel noch einmal.';

  @override
  String get primerRoadmapCoda =>
      'Fine ist das Ende. Dal Segno (D.S.) springt zurück zum Zeichen, und eine Coda ist ein besonderer Schlussteil, zu dem du springst. Ordne jedem Zeichen seine Bedeutung zu!';

  @override
  String get primerTempoTitle => 'Wie schnell? Tempo-Wörter';

  @override
  String get primerTempoSlow =>
      'Über einem Stück steht ein italienisches Wort für das Tempo. Largo ist sehr langsam, Adagio langsam. Hör hin — diese vier Noten sind Adagio.';

  @override
  String get primerTempoFast =>
      'Allegro ist schnell, Presto sehr schnell. Dieselben vier Noten, nur schneller — hör den Unterschied.';

  @override
  String get primerDynamicsTitle => 'Wie laut? p und f';

  @override
  String get primerDynamicsSoft =>
      'Die Dynamik sagt dir, wie laut du spielst. p (piano) heißt leise — und pp (pianissimo) sehr leise. Hör hin: das ist piano.';

  @override
  String get primerDynamicsLoud =>
      'f (forte) heißt laut, ff (fortissimo) sehr laut. Dieselben Noten noch einmal — jetzt forte.';

  @override
  String get primerDottedTitle => 'Der Punkt, der die Hälfte dazugibt';

  @override
  String get primerDottedPlain =>
      'Eine halbe Note dauert 2 Schläge. Zähl „1-2“, solange sie klingt.';

  @override
  String get primerDottedDotted =>
      'Ein Punkt hinter der Note gibt die HÄLFTE ihres Wertes dazu: 2 Schläge + 1 = eine punktierte Halbe mit 3 Schlägen. Zähl „1-2-3“.';

  @override
  String get primerRestsTitle => 'Auch Stille hat eine Länge';

  @override
  String get primerRestsSilence =>
      'Eine Pause ist Stille — und sie wird mitgezählt wie eine Note. Hier heißt es: spielen, Pause, spielen, Pause — je ein Schlag.';

  @override
  String get primerRestsMatch =>
      'Zu jedem Notenwert gibt es eine passende Pause. Eine halbe Note klingt 2 Schläge; eine halbe Pause ist 2 Schläge Stille.';

  @override
  String get primerCurveTitle => 'Haltebogen und Bindebogen';

  @override
  String get primerCurveTie =>
      'Ein HALTEBOGEN verbindet zwei Noten mit DERSELBEN Tonhöhe. Spiel die zweite nicht neu an — halte die erste durch beide hindurch. C mit C verbunden ist ein langes C.';

  @override
  String get primerCurveSlur =>
      'Ein BINDEBOGEN spannt sich über VERSCHIEDENE Tonhöhen. Spiel sie weich und ohne Lücke verbunden — das heißt legato.';

  @override
  String get primerCurveTry =>
      'Jetzt du: gleiche Tonhöhe unter einem Bogen — Halte- oder Bindebogen?';

  @override
  String get primerArticulationTitle => 'Wie du die Note spielst';

  @override
  String get primerArticulationStaccato =>
      'Ein Punkt über oder unter dem Notenkopf ist Staccato: kurz und abgesetzt spielen, mit Luft danach. (Achtung — ein Punkt NEBEN der Note macht sie stattdessen länger!)';

  @override
  String get primerArticulationAccent =>
      'Ein Keil > ist ein Akzent: gib dieser Note einen extra Schubs, damit sie hervorsticht.';

  @override
  String get primerBeamTitle => 'Fähnchen und Balken';

  @override
  String get primerBeamFlag =>
      'Eine einzelne Achtelnote trägt ein Fähnchen am Hals. Hier trennt je eine Pause die Achtel, darum behält jede ihr eigenes Fähnchen.';

  @override
  String get primerBeamBeam =>
      'Liegen Achtel auf demselben Schlag, verbindet sie ein BALKEN statt der Fähnchen — derselbe Klang, nur übersichtlicher zu lesen.';

  @override
  String get primerBeamTry => 'Jetzt du: Zwei Achtel auf einem Schlag sind…?';

  @override
  String get primerToneTitle => 'Halbtöne und Ganztöne';

  @override
  String get primerToneHalf =>
      'Ein Halbton ist der kleinste Schritt auf der Klaviatur — direkte Nachbarn, nichts dazwischen. E zu F ist ein Halbton: keine schwarze Taste dazwischen.';

  @override
  String get primerToneWhole =>
      'Ein Ganzton sind zwei Halbtöne. C zu D ist ein Ganzton — dazwischen LIEGT eine schwarze Taste.';

  @override
  String get primerToneTry => 'Jetzt du: E zu F — Ganzton oder Halbton?';

  @override
  String get primerClefTitle => 'Welcher Schlüssel?';

  @override
  String get primerClefTreble =>
      'Der Violinschlüssel (G-Schlüssel) windet sich um die Linie, die G bedeutet. Er steht für hohe Töne — rechte Hand, Flöte, Geige.';

  @override
  String get primerClefBass =>
      'Der Bassschlüssel (F-Schlüssel) setzt zwei Punkte um die Linie, die F bedeutet. Er steht für tiefe Töne — linke Hand, Cello, Bass.';

  @override
  String get primerVoicesTitle => 'Vier Stimmen gleichzeitig';

  @override
  String get primerVoicesChord =>
      'Ein Chor singt vier Linien zusammen: Sopran (am höchsten), Alt, Tenor, Bass (am tiefsten). Gleichzeitig erklingen sie als Akkord.';

  @override
  String get primerVoicesFollow =>
      'Um eine Stimme zu lesen, folge nur ihrer Linie: der Sopran ist die oberste Note, der Bass die unterste. Hör hin — erst oben, dann unten.';

  @override
  String get primerDirectionTitle => 'Aufwärts oder abwärts?';

  @override
  String get primerDirectionUp =>
      'Wenn eine Melodie steigt, ist jede Note höher als die davor — im Notenbild wandern die Noten nach oben, und der Klang geht hinauf.';

  @override
  String get primerDirectionDown =>
      'Wenn sie fällt, ist jede Note tiefer als die davor — die Noten wandern nach unten, und der Klang sinkt.';

  @override
  String get primerDirectionTry =>
      'Jetzt du: In welche Richtung geht dieses Paar?';

  @override
  String get primerSameDiffTitle => 'Gleich oder verschieden?';

  @override
  String get primerSameDiffSame =>
      'Zwei Noten mit DERSELBEN Tonhöhe klingen genau gleich — wie ein Echo. Im Notenbild stehen sie an genau derselben Stelle.';

  @override
  String get primerSameDiffDifferent =>
      'Ist die zweite Note auch nur einen Schritt höher oder tiefer, ist sie verschieden — und steht woanders. Hör hin: C, dann D.';

  @override
  String get primerSameDiffTry =>
      'Jetzt hör hin: Sind diese zwei Töne gleich oder verschieden?';

  @override
  String get primerCountTitle => 'Wie viele Noten?';

  @override
  String get primerCountThree =>
      'Hör hin und zähl, wie viele einzelne Noten vorbeikommen. Hier sind es drei — zähl bei jedem neuen Klang eins weiter.';

  @override
  String get primerCountFour =>
      'Jetzt vier. Sie kommen schnell, also zähl jede sofort mit, wenn sie erklingt.';

  @override
  String get primerCountTry => 'Jetzt hör hin: Wie viele Töne hörst du?';

  @override
  String get primerAccentTitle => 'Betonte und unbetonte Schläge';

  @override
  String get primerAccentCount =>
      'Im 4/4-Takt zählst du immer 1-2-3-4. Die 1 ist der BETONTE Schlag — der, den du am stärksten klopfst. Die 2, 3 und 4 sind leichter.';

  @override
  String get primerAccentThree =>
      'Die Taktart bestimmt, welcher Schlag betont ist. Im 3/4-Takt zählst du 1-2-3, und wieder ist die 1 betont — der Schwung eines Walzers.';

  @override
  String get primerAccentTry =>
      'Jetzt du: Welcher Schlag ist im 4/4-Takt am stärksten?';

  @override
  String get primerSeventhTitle => 'Die Septime dazu';

  @override
  String get primerSeventhTriad =>
      'Ein Dreiklang sind drei Töne — nimm einen, überspring einen, nimm den nächsten: C, E, G. Das ist C-Dur und klingt in sich ruhend.';

  @override
  String get primerSeventhAdd =>
      'Nimm auf dieselbe Weise NOCH einen Ton dazu (überspring einen, nimm den nächsten): C E G B. Das ist ein Septakkord — er klingt unruhig, als wollte er weiter.';

  @override
  String get primerSeventhTry =>
      'Jetzt du: Aus wie vielen Tönen besteht ein Septakkord?';

  @override
  String get primerRomanTitle => 'Akkorde nummerieren';

  @override
  String get primerRomanDegree =>
      'Nummeriere die Töne der Tonleiter von 1 bis 7. Auf jeder Stufe baust du einen Akkord und benennst ihn mit einer römischen Ziffer. Auf Stufe 1 von C-Dur steht C E G — Akkord I.';

  @override
  String get primerRomanCase =>
      'GROSSBUCHSTABEN meinen einen Dur-Akkord (I, IV, V); kleine Ziffern meinen Moll (ii, iii, vi). Auf Stufe 2 von C-Dur steht D F A — Akkord ii, d-Moll.';

  @override
  String get primerCadenceTitle => 'Wie eine Phrase endet';

  @override
  String get primerCadenceFull =>
      'Eine Kadenz ist, wie eine Phrase endet — wie das Ende eines Satzes. Auf dem HEIMAT-Akkord zu enden klingt fertig, wie ein Punkt. Hör hin: weg, dann heim.';

  @override
  String get primerCadenceHalf =>
      'Endest du auf einem anderen Akkord, hängt es in der Luft — wie ein Fragezeichen. Dein Ohr erwartet, dass mehr kommt. Hör hin: heim, dann weg.';

  @override
  String get primerPhraseTitle => 'Frage und Antwort';

  @override
  String get primerPhraseQuestion =>
      'Musik kommt in Phrasen, wie Sätze. Diese hier steigt weg und bleibt in der Luft stehen — sie klingt wie eine FRAGE.';

  @override
  String get primerPhraseAnswer =>
      'Die antwortende Phrase kehrt zu dem Ton zurück, mit dem die Melodie begann — ihrem Heimatton. Darum klingt sie abgeschlossen.';

  @override
  String get primerBowTitle => 'Wohin der Bogen geht';

  @override
  String get primerBowDown =>
      '⊓ heißt ABSTRICH: Zieh den Bogen vom Frosch (deiner Hand) zur Spitze. Das ist die schwerere Richtung — sie passt zu betonten Schlägen.';

  @override
  String get primerBowUp =>
      '∨ heißt AUFSTRICH: Schieb von der Spitze zurück zum Frosch. Der ist leichter — gut für Auftakte und Anläufe.';

  @override
  String get primerTenorTitle => 'Der Tenorschlüssel';

  @override
  String get primerTenorC =>
      'Der Tenorschlüssel ist ein C-Schlüssel: die Mitte des Zeichens zeigt genau auf das eingestrichene C. Auf welcher Linie das Zeichen sitzt, DIESE Linie ist das c′.';

  @override
  String get primerTenorWhy =>
      'Celli und Posaunen nutzen ihn für ihre hohen Töne — so bleiben sie im Notensystem, statt über dem Bassschlüssel Hilfslinien zu stapeln.';

  @override
  String get primerGrandTitle => 'Zwei Systeme, zwei Hände';

  @override
  String get primerGrandTop =>
      'Klavier schreibt man im SYSTEM aus zwei Notenzeilen, verbunden durch eine Klammer. Die obere ist der Violinschlüssel — meist deine rechte Hand.';

  @override
  String get primerGrandBottom =>
      'Die untere ist der Bassschlüssel — meist deine linke Hand. Das eingestrichene C liegt in der Lücke dazwischen, auf einer eigenen kleinen Hilfslinie.';

  @override
  String get colorScaffoldLabel => 'Farbhilfe für Anfänger';

  @override
  String get colorScaffoldSubtitle =>
      'Noten nach ihrem Buchstaben einfärben — später einfach ausschalten';

  @override
  String get notationFontLabel => 'Notenschriftart';

  @override
  String get notationFontSubtitle =>
      'Die Schrift, mit der Noten und Symbole gezeichnet werden.';

  @override
  String get scoreFontBravura => 'Bravura';

  @override
  String get scoreFontPetaluma => 'Petaluma (handgeschrieben)';

  @override
  String get scoreFontLeland => 'Leland';

  @override
  String get scoreFontLeipzig => 'Leipzig';

  @override
  String get showNoteNamesLabel => 'Notennamen unter dem System';

  @override
  String get showNoteNamesSubtitle =>
      'Den Buchstaben jeder Note als Lesehilfe anzeigen — versteckt in Spielen, in denen das Benennen die Aufgabe ist';

  @override
  String get smartTabFingeringLabel => 'Smarte Tab-Fingersätze';

  @override
  String get smartTabFingeringSubtitle =>
      'Ein kleines KI-Modell auf dem Gerät setzt Fingersätze menschlicher (einmaliger Download). Aus = nur die eingebaute Heuristik, kein Modell';

  @override
  String get authenticSlidesLabel => 'Originalgetreue Amiga-Tonhöhengleiter';

  @override
  String get authenticSlidesSubtitle =>
      'Importierte MOD- und S3M-Module klingen wie auf der Hardware — ein Gleiter wird nach oben hin schneller. Aus klingt sanfter und gleichmäßiger. Betrifft nur diese beiden Formate; XM, IT und selbst erstellte Songs bleiben unverändert';

  @override
  String get debugModeEnabled => 'Debug-Einstellungen freigeschaltet!';

  @override
  String get debugSectionTitle => 'Debug';

  @override
  String get debugUnlockLabel => 'Alle Spiele freischalten';

  @override
  String get playAgain => 'Nochmal spielen';

  @override
  String get backButton => 'Zurück';

  @override
  String get wholeNote => 'Ganze Note';

  @override
  String get halfNote => 'Halbe Note';

  @override
  String get quarterNote => 'Viertelnote';

  @override
  String get eighthNote => 'Achtelnote';

  @override
  String get sixteenthNote => 'Sechzehntelnote';

  @override
  String get wholeRest => 'Ganze Pause';

  @override
  String get halfRest => 'Halbe Pause';

  @override
  String get quarterRest => 'Viertelpause';

  @override
  String get eighthRest => 'Achtelpause';

  @override
  String get sixteenthRest => 'Sechzehntelpause';

  @override
  String get gameTuner => 'Stimmgerät';

  @override
  String get gameTunerSubtitle =>
      'Live-Intonation – spiele oder singe einen Ton';

  @override
  String get gamePlayAlong => 'Mitspielen';

  @override
  String get gamePlayAlongSubtitle =>
      'Folge der laufenden Partitur in der ersten Lage';

  @override
  String get gamePlayAlongGuitarSubtitle =>
      'Folge der laufenden Partitur auf der Gitarre';

  @override
  String get gamePlayAlongKeyboardSubtitle =>
      'Spiele die laufende Partitur auf den Tasten';

  @override
  String get gameSingAlong => 'Mitsingen';

  @override
  String get gameSingAlongSubtitle =>
      'Triff die laufende Partitur mit deiner Stimme';

  @override
  String get gameMidiPlayAlong => 'MIDI-Datei spielen';

  @override
  String get gameMidiPlayAlongSubtitle =>
      'Wähle eine .mid und spiel oder sing dazu';

  @override
  String get midiPlayAlongHint =>
      'Wähle eine MIDI-Datei und spiel oder sing zu ihrer Melodie auf einer laufenden Partitur.';

  @override
  String get midiPlayAlongChoose => 'MIDI-Datei wählen';

  @override
  String get midiPlayAlongFailed =>
      'Diese MIDI-Datei konnte nicht gelesen werden.';

  @override
  String get gameOdeToJoy => 'An die Freude';

  @override
  String get gameMaryLamb => 'Marys Lämmchen';

  @override
  String get gameSightReading => 'Vom-Blatt-Singen';

  @override
  String get gameSightReadingSubtitle => 'Lies eine neue Melodie und sing sie';

  @override
  String get gameFreeSing => 'Frei singen';

  @override
  String get gameFreeSingSubtitle => 'Sing eine Melodie und hör sie zurück';

  @override
  String get freeSingPrompt => 'Sing eine Melodie…';

  @override
  String get freeSingRecord => 'Aufnehmen';

  @override
  String freeSingCaptured(int count) {
    return '$count Noten aufgenommen';
  }

  @override
  String get gameChordListener => 'Akkord-Erkennung';

  @override
  String get gameChordListenerSubtitle => 'Erkenne den Akkord, den du spielst';

  @override
  String get gameChordProgression => 'Akkorde mitspielen';

  @override
  String get gameChordProgressionSubtitle =>
      'Spiele die Akkordfolge, während sie vorbeizieht';

  @override
  String get micStart => 'Zuhören starten';

  @override
  String get micStop => 'Stopp';

  @override
  String get micInput => 'Mikrofon';

  @override
  String get micInputHint =>
      'Gilt für Stimmgerät und Mitspielen, bis du die App schließt.';

  @override
  String get micInputDefaultOnly => 'Nur der Systemstandard ist verfügbar.';

  @override
  String get micInputListFailed =>
      'Mikrofone konnten nicht aufgelistet werden. Versuche es erneut oder wähle den Systemstandard.';

  @override
  String get micInputUnavailable =>
      'Das gewählte Mikrofon ist nicht verfügbar. Schließe es wieder an oder wähle einen anderen Eingang.';

  @override
  String get micInterrupted =>
      'Die Mikrofonverbindung wurde unterbrochen. Prüfe den Eingang und starte erneut.';

  @override
  String get micPermissionDenied =>
      'Mikrofonzugriff verweigert. Aktiviere ihn in den Systemeinstellungen.';

  @override
  String get micUnsupported =>
      'PCM-Aufnahme wird auf diesem Gerät nicht unterstützt.';

  @override
  String micStartFailed(String detail) {
    return 'Mikrofon konnte nicht gestartet werden: $detail';
  }

  @override
  String get tunerPrompt => 'Spiele oder singe einen Ton';

  @override
  String tunerCents(String cents) {
    return '$cents Cent';
  }

  @override
  String get tunerHistory => 'Tonhöhenverlauf · 5 s';

  @override
  String get tunerInTuneShare => 'Sauber';

  @override
  String get tunerTone => 'Ton spielen';

  @override
  String get tunerOpenStrings => 'Leersaiten (Kapodaster abnehmen)';

  @override
  String get tunerOutOfRange =>
      'Deaktivierte Saiten liegen außerhalb des Messbereichs.';

  @override
  String get tunerPlaybackFailed =>
      'Der Referenzton konnte nicht abgespielt werden.';

  @override
  String get tunerTolerance => 'Stimmtoleranz';

  @override
  String get tunerMandolin => 'Mandoline';

  @override
  String get tunerReference => 'Referenzton';

  @override
  String get tunerInstrument => 'Instrument';

  @override
  String get tunerInstrumentChromatic => 'Chromatisch';

  @override
  String get tunerInstrumentCello => 'Cello';

  @override
  String get tunerInstrumentGuitar => 'Gitarre';

  @override
  String get tunerInstrumentViolin => 'Geige';

  @override
  String get tunerPickString => 'Tippe eine Saite zum Stimmen an';

  @override
  String tunerTuneString(String string) {
    return 'Stimme die $string-Saite';
  }

  @override
  String get tunerStringInTune => 'Sauber gestimmt!';

  @override
  String get takeReport => 'Tonhöhenbericht';

  @override
  String get takeCsv => 'CSV exportieren';

  @override
  String get takeUnmeasured => 'Zielton nicht erkannt';

  @override
  String get takeAbsolute => 'Mittlerer Fehler';

  @override
  String get takeMeasured => 'Erfasst';

  @override
  String get takeCurrent => 'Jetzt';

  @override
  String get takePrevious => 'Zuvor';

  @override
  String get takeLegend =>
      '+ bedeutet zu hoch, − zu tief. Der mittlere Fehler zählt beide Richtungen gleich. Erfasst zeigt, wie oft die Tonhöhe dem Zielton zugeordnet werden konnte.';

  @override
  String get takeRepeatHint =>
      'Spiele mit demselben Tempo und Schwierigkeitsgrad erneut, um die Töne zu vergleichen.';

  @override
  String get playAlongScore => 'Punkte';

  @override
  String get playAlongNow => 'Jetzt';

  @override
  String get playAlongYou => 'Du';

  @override
  String get playAlongCountIn => 'Einzähler';

  @override
  String get playAlongPreview => 'Vorhören';

  @override
  String get playAlongReference => 'Startton';

  @override
  String get playAlongViewLabel => 'Ansicht';

  @override
  String get playAlongViewHighway => 'Notenband';

  @override
  String get playAlongViewNotation => 'Noten';

  @override
  String get playAlongViewFalling => 'Fallend';

  @override
  String get playAlongViewCoach => 'Coach';

  @override
  String get playAlongNext => 'als Nächstes';

  @override
  String get playAlongLoopHint =>
      'Tippe zwei Noten an, um den Abschnitt zu wiederholen';

  @override
  String get playAlongLoopEnd => 'Tippe jetzt die letzte Note der Schleife an';

  @override
  String get playAlongLooping =>
      'Abschnitt läuft in Schleife — tippe eine Note zum Beenden';

  @override
  String get playAlongMarkFlat => 'zu tief';

  @override
  String get playAlongMarkSharp => 'zu hoch';

  @override
  String get playAlongMarkMiss => 'verpasst';

  @override
  String get playAlongBacking => 'Begleitung (Kopfhörer nutzen)';

  @override
  String get playAlongFingerings => 'Fingersatz anzeigen';

  @override
  String get playAlongTempo => 'Tempo';

  @override
  String get playAlongDifficulty => 'Schwierigkeit';

  @override
  String get playAlongDifficultyEasy => 'Leicht';

  @override
  String get playAlongDifficultyMedium => 'Mittel';

  @override
  String get playAlongDifficultyHard => 'Schwer';

  @override
  String get chordListenerPrompt => 'Spiele oder zupfe einen Akkord';

  @override
  String chordListenerMatch(int percent) {
    return '$percent% Übereinstimmung';
  }

  @override
  String get chordListenerHeard => 'Gehörte Tonklassen';

  @override
  String get aboutTitle => 'Über';

  @override
  String get aboutSubtitle => 'Version, Lizenzen und Danksagungen';

  @override
  String get appLegalese => '© 2026 Christian Ströbele';

  @override
  String get aboutTagline =>
      'Notenschrift & Harmonielehre – ab der Grundschule';

  @override
  String aboutVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get aboutProvider => 'Anbieter';

  @override
  String get aboutContact => 'Kontakt';

  @override
  String get aboutPrivacy => 'Datenschutz';

  @override
  String get aboutPrivacyText =>
      'CometBeat läuft vollständig auf deinem Gerät. Mikrofon-Audio (für Stimmgerät und Mitspielen) wird lokal in Echtzeit analysiert – niemals aufgezeichnet, gespeichert oder übertragen. Es gibt keine Konten, keine Werbung und kein Tracking.';

  @override
  String get aboutDisclaimer => 'Haftungsausschluss';

  @override
  String get aboutDisclaimerText =>
      'CometBeat ist eine Lernhilfe und wird ohne Gewähr bereitgestellt. Die Lehrplan-Stufen sind allgemeine Orientierung, kein offizieller Lehrplan.';

  @override
  String get aboutCredits => 'Danksagungen';

  @override
  String get aboutCreditsText =>
      'Der Notensatz verwendet die Schriftart Bravura (SIL Open Font License).';

  @override
  String get aboutOpenSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get gameSyncRead => 'Auf dem Schlag oder daneben?';

  @override
  String get gameSyncReadSubtitle => 'Gerader Rhythmus oder synkopiert?';

  @override
  String get syncReadPrompt =>
      'Ist dieser Rhythmus auf dem Schlag oder synkopiert?';

  @override
  String get syncReadStraight => 'Auf dem Schlag';

  @override
  String get syncReadSyncopated => 'Synkopiert';

  @override
  String get gameTripletRead => 'Gerade oder Triole?';

  @override
  String get gameTripletReadSubtitle =>
      'Wird der Schlag in zwei oder in drei geteilt?';

  @override
  String get tripletReadPrompt => 'Wie wird der Schlag geteilt?';

  @override
  String get tripletReadEven => 'Gerade (2)';

  @override
  String get tripletReadTriplet => 'Triole (3)';

  @override
  String get gameOrnamentRead => 'Welche Verzierung?';

  @override
  String get gameOrnamentReadSubtitle =>
      'Lies Triller, Mordent oder Doppelschlag';

  @override
  String get ornamentReadPrompt => 'Welche Verzierung steht über der Note?';

  @override
  String get ornamentTrill => 'Triller';

  @override
  String get ornamentMordent => 'Mordent';

  @override
  String get ornamentTurn => 'Doppelschlag';

  @override
  String get primerSyncTitle => 'Auf dem Schlag oder daneben?';

  @override
  String get primerSyncStraight =>
      'Meist landen die Noten genau AUF den Schlägen — zähl 1-2-3-4, und jede Note fällt auf eine Zahl. Ruhig und gerade.';

  @override
  String get primerSyncOff =>
      'Die Synkope schiebt Noten NEBEN den Schlag, auf das „und“ dazwischen. Die Betonung kommt, wo dein Ohr sie nicht erwartet — das ist der Groove in Pop und Jazz.';

  @override
  String get primerTripletTitle => 'Zwei oder drei im Schlag';

  @override
  String get primerTripletEven =>
      'Normalerweise teilt sich ein Schlag in ZWEI gleiche Hälften: „1-und“. Zwei Achtelnoten.';

  @override
  String get primerTripletThree =>
      'Eine Triole quetscht DREI gleiche Noten in denselben Schlag: „tri-o-le“. Darüber steht eine kleine 3.';

  @override
  String get primerOrnamentTitle => 'Eine Note verzieren';

  @override
  String get primerOrnamentTrill =>
      'Verzierungen sind kleine Zeichen, die eine Note schmücken. Ein Triller (tr) wechselt schnell zwischen der Note und der direkt darüber.';

  @override
  String get primerOrnamentTurn =>
      'Ein Doppelschlag (ein liegendes S) windet sich UM die Note: die Note darüber, die Note, die darunter, dann zurück. Ein Mordent ist nur ein kurzer Schlenker hinauf und zurück.';

  @override
  String get gameFormRead => 'Die Form benennen';

  @override
  String get gameFormReadSubtitle => 'Hör die Teile; benenne die Form (ABA …)';

  @override
  String get formReadPrompt =>
      'Welche Form ist das? (gleiche Farbe = gleiche Melodie)';

  @override
  String get formReadListen => 'Anhören';

  @override
  String get primerFormTitle => 'Die Form eines Stücks';

  @override
  String get primerFormSection =>
      'Musik besteht aus Teilen. Hier ist eine kleine Melodie — nenn sie Teil A. Immer wenn sie wiederkommt, ist es wieder A.';

  @override
  String get primerFormAba =>
      'Eine andere Melodie ist ein neuer Buchstabe — Teil B. Melodie, andere Melodie, dann wieder die erste ergibt die Form A-B-A. Ganz viele Lieder sind so gebaut!';

  @override
  String get gameMode => 'Welcher Modus?';

  @override
  String get gameModeSubtitle => 'Dur, Moll oder Dorisch?';

  @override
  String get modePrompt => 'Hör hin! Welcher Modus ist das?';

  @override
  String get modeMajor => 'Dur';

  @override
  String get modeMinor => 'Moll';

  @override
  String get modeDorian => 'Dorisch';

  @override
  String get primerModeTitle => 'Drei Farben einer Tonleiter';

  @override
  String get primerModeMajor =>
      'Eine Dur-Tonleiter klingt hell und fröhlich. Hör, wie sie nach oben steigt.';

  @override
  String get primerModeMinor =>
      'Eine Moll-Tonleiter klingt dunkler — ihre 3., 6. und 7. Stufe liegen etwas tiefer.';

  @override
  String get primerModeDorian =>
      'Dorisch ist wie Moll, aber die 6. Stufe ist erhöht — es klingt nach Moll mit einem helleren Schimmer. Diese eine Note ist das ganze Geheimnis!';

  @override
  String get textbookTitle => 'Lehrbuch';

  @override
  String get textbookTabRead => 'Lesen';

  @override
  String get textbookIntro =>
      'Arbeite dich von ganz vorne durch die Musik. Zu jedem Thema gibt es eine kurze Lektion (sehen, hören) und Spiele zum Üben.';

  @override
  String get textbookComingSoon => 'Lektion folgt bald';

  @override
  String get textbookReadLesson => 'Lektion lesen';

  @override
  String get textbookPractise => 'Üben';

  @override
  String get formAnalysisTitle => 'Die Form sehen';

  @override
  String get formAnalysisPlayWhole => 'Ganzes Stück abspielen';

  @override
  String get formAnalysisHint =>
      'Tippe einen Block an, um diesen Teil zu hören.';

  @override
  String get harmonyAnalysisTitle => 'Die Harmonie sehen';

  @override
  String get harmonyAnalysisHint => 'Tippe einen Akkord an, um ihn zu hören.';

  @override
  String get funcTonic => 'Zuhause (Tonika)';

  @override
  String get funcSubdominant => 'Weg (Subdominante)';

  @override
  String get funcDominant => 'Spannung (Dominante)';

  @override
  String get funcTonicKid => 'Zuhause';

  @override
  String get funcSubdominantKid => 'Weg';

  @override
  String get funcDominantKid => 'Spannung';

  @override
  String get analysisHarmonyHeading => 'Harmonie';

  @override
  String get analyzeAction => 'Harmonie analysieren';

  @override
  String get inspectMode => 'Untersuchen (Note antippen)';

  @override
  String get analysisFormLabel => 'Form';

  @override
  String get analysisCircleOfFifths => 'Quintenzirkel';

  @override
  String get analysisTension => 'Spannung';

  @override
  String get analysisVoiceLeading => 'Stimmführung';

  @override
  String get analysisVoiceLeadingClean => 'Keine Quint-/Oktavparallelen ✓';

  @override
  String get analysisParallelFifths => 'Quintparallelen';

  @override
  String get analysisParallelOctaves => 'Oktavparallelen';

  @override
  String get analysisNonChordTones => 'Akkordfremde Töne';

  @override
  String get cadenceAuthentic => 'authentische Kadenz';

  @override
  String get cadenceHalf => 'Halbkadenz';

  @override
  String get cadencePlagal => 'plagale Kadenz';

  @override
  String get cadenceDeceptive => 'Trugschluss';

  @override
  String get analysisDepthKids => 'Kinder';

  @override
  String get analysisDepthLearner => 'Lernend';

  @override
  String get analysisDepthExpert => 'Profi';

  @override
  String get harmonyExampleAuthentic =>
      'Zuhause → weg → Spannung → zuhause (I–IV–V–I)';

  @override
  String get harmonyExampleAuthenticCaption =>
      'Die Geschichte hinter fast jeder Musik: die Tonika (I) ist zuhause, die Subdominante (IV) tritt weg, die Dominante (V) baut Spannung auf, und I bringt dich wieder nach Hause.';

  @override
  String get harmonyExampleTwoFive => 'ii – V – I';

  @override
  String get harmonyExampleTwoFiveCaption =>
      'Der häufigste Weg nach Hause: eine Subdominante (ii) bereitet die Dominante (V) vor, die stark in die Tonika (I) zieht.';

  @override
  String get harmonyExamplePerfect => 'Authentische Kadenz (… V → I)';

  @override
  String get harmonyExamplePerfectCaption =>
      'Auf der Tonika nach der Dominante zu enden klingt fertig und beruhigt — ein Punkt. Hör, wie der letzte Akkord zur Ruhe kommt.';

  @override
  String get harmonyExampleHalf => 'Halbkadenz (… → V)';

  @override
  String get harmonyExampleHalfCaption =>
      'Stattdessen auf der Dominante zu halten klingt unfertig, wie eine offene Frage — die Musik will noch nach Hause.';

  @override
  String get cadenceMarkPerfect => 'kommt zur Ruhe';

  @override
  String get cadenceMarkHalf => 'bleibt offen';

  @override
  String get gameAnalysisView => 'Die Musik sehen';

  @override
  String get gameAnalysisViewSubtitle =>
      'Form und Harmonie eines Stücks betrachten';

  @override
  String get analysisHubTitle => 'Die Musik sehen';

  @override
  String get analysisHubIntro =>
      'Musik hat Formen, die man sehen kann. Betrachte die Form eines Stücks als farbige Teile und eine Akkordfolge nach ihrer Aufgabe eingefärbt — tippe dann, um jeden Teil zu hören.';

  @override
  String get analysisHubForm => 'Form';

  @override
  String get analysisHubHarmony => 'Harmonie & Funktion';

  @override
  String get analysisHubComputed => 'Aus den Noten gelesen (Auto-Analyse)';

  @override
  String get formExampleTernary => 'Dreiteilige Form (A–B–A)';

  @override
  String get formExampleTernaryCaption =>
      'Eine Melodie, eine andere in der Mitte, dann wieder die erste. Zwei der drei Teile sind gleich — darum haben A und A dieselbe Farbe.';

  @override
  String get formExampleRondo => 'Rondo (A–B–A–C–A)';

  @override
  String get formExampleRondoCaption =>
      'Eine Melodie kehrt immer wieder (A), dazwischen jedes Mal eine neue (B, dann C). Wie ein Refrain, zu dem man immer wieder zurückkommt.';

  @override
  String get formExampleVerseChorus => 'Strophe und Refrain (A–B–A–B)';

  @override
  String get formExampleVerseChorusCaption =>
      'A ist die Strophe (der Text ändert sich), B ist der Refrain (er bleibt gleich). Die meisten Popsongs wechseln zwischen beiden.';

  @override
  String get formExampleAaba => 'Liedform (A–A–B–A)';

  @override
  String get formExampleAabaCaption =>
      'Die Hauptmelodie zweimal (A, A), dann ein anderer Mittelteil (B, die „Bridge“), dann noch einmal die Hauptmelodie. Eine sehr häufige Liedform.';

  @override
  String get proseIntervals =>
      'Ein Intervall ist der Abstand zwischen zwei Tönen — wie groß der Sprung ist. Kleine Sprünge (eine Sekunde, eine Terz) klingen eng und weich; große Sprünge (eine Sexte, eine Oktave) klingen weit und offen. Jedes erkennst du am Anfang eines bekannten Lieds: eine fallende kleine Terz ist der „Kuck-uck“-Ruf.';

  @override
  String get proseTriads =>
      'Ein Dreiklang ist ein Akkord aus drei Tönen, gebaut aus zwei übereinandergestapelten Terzen — ein Grundton, der Ton zwei Schritte höher und noch zwei Schritte höher. Dur-Dreiklänge klingen hell und fröhlich, Moll-Dreiklänge weicher und trauriger. Fast alle Akkorde beginnen als Dreiklang.';

  @override
  String get proseKeySignatures =>
      'Die Kreuze oder Bs ganz am Anfang einer Zeile sind die Vorzeichen: Sie sagen dir, welche Töne im ganzen Stück erhöht oder erniedrigt bleiben, damit du nicht jedes Mal ein Vorzeichen schreiben musst. Zähle sie, um die Tonart zu bestimmen.';

  @override
  String get proseEnharmonics =>
      'Ein Klang kann zwei Namen haben. Fis und Ges sind genau dieselbe Taste am Klavier, nur je nach Tonart anders geschrieben. Solche Töne nennt man enharmonisch — gleiche Tonhöhe, zwei Schreibweisen.';

  @override
  String get proseCircleOfFifths =>
      'Gehe jedes Mal eine Quinte hinauf — C, G, D, A … — und du wanderst um einen Kreis, der durch alle Tonarten führt und wieder nach Hause kommt. Jeder Schritt fügt ein Kreuz hinzu (in die eine Richtung) oder ein B (in die andere) — darum ist er die Landkarte der Vorzeichen.';

  @override
  String get proseMinorScales =>
      'Moll-Tonleitern klingen dunkler als Dur. Natürliches Moll benutzt die einfachen Töne seiner Tonart; harmonisches Moll erhöht die 7. Stufe, damit sich die Tonleiter stark zum Grundton zurückzieht. Dieser eine erhöhte Ton gibt harmonischem Moll seinen besonderen, ziehenden Klang.';

  @override
  String get proseSeventhChords =>
      'Setze noch eine Terz oben auf einen Dreiklang und du bekommst einen Septakkord — vier Töne statt drei. Der zusätzliche Ton klingt unruhig und will weiter, darum zieht ein Dominantseptakkord (V7) so stark zum Grundakkord zurück.';

  @override
  String get proseCadences =>
      'Eine Kadenz ist, wie eine musikalische Phrase endet — ihr Satzzeichen. Eine authentische Kadenz (V→I) klingt wie ein Punkt, fertig und zur Ruhe gekommen. Eine Halbkadenz endet auf der Dominante und klingt wie eine Frage, die noch offen bleibt.';

  @override
  String get proseHarmonicFunction =>
      'Akkorde haben Aufgaben. Die Tonika (I) ist Zuhause — ruhig und entspannt. Die Dominante (V) ist Spannung, die nach Hause zieht. Die Subdominante (IV) ist der Schritt weg von zu Hause, bevor die Dominante zurückzieht. Zuhause → weg → Spannung → Zuhause ist die Geschichte hinter fast jeder Musik.';

  @override
  String get proseRomanNumerals =>
      'Römische Zahlen benennen einen Akkord nach seiner Stufe in der Tonleiter, nicht nach seinem Buchstaben — so gelten dieselben Zahlen in jeder Tonart. GROSSBUCHSTABEN bedeuten Dur (I, IV, V), kleine Buchstaben Moll (ii, iii, vi). So beschreibt „V–I“ einen Schluss in jeder Tonart auf einmal.';

  @override
  String get proseModulation =>
      'Modulation ist, wenn ein Stück mittendrin die Tonart wechselt — es hebt sich zu einem neuen Grundton und bleibt eine Weile dort. Oft macht das die Musik heller oder frischer, wie ein Fenster in einen neuen Raum, bevor sie vielleicht wieder zurückfindet.';

  @override
  String get proseModes =>
      'Modi sind Tonleitern, die auf verschiedenen Stufen beginnen, jede mit eigener Farbe. Dur (Ionisch) ist hell, natürliches Moll (Äolisch) ist dunkel, und Dorisch ist Moll mit erhöhter 6. Stufe — Moll, aber mit einem hoffnungsvollen Dreh. Ändere einen Ton und die ganze Farbe ändert sich.';

  @override
  String get proseSyncopation =>
      'Normalerweise liegen die betonten Schläge auf der Zählzeit — 1, 2, 3, 4. Synkopen setzen die Betonung stattdessen neben den Schlag, in die Lücken dazwischen. Dieses Ziehen und Schieben lässt Musik tanzen oder swingen, statt zu marschieren.';

  @override
  String get proseTriplets =>
      'Eine Triole quetscht drei gleiche Noten in den Platz, wo du sonst zwei spielst. Statt „ta-ta“ zählst du „ta-ta-ta“ in derselben Zeit. Ein Dreier-Gefühl mitten in einem Zweier-Schlag — ein sanftes Wiegen.';

  @override
  String get proseSongForm =>
      'Lieder bestehen aus Teilen, die sich wiederholen und abwechseln. Eine Strophe erzählt die Geschichte mit wechselndem Text; ein Refrain kommt jedes Mal gleich wieder als einprägsamer Ohrwurm. Die Teile mit Buchstaben (A, B …) zu benennen zeigt die Form auf einen Blick.';

  @override
  String get proseMusicalForm =>
      'Die Form ist der Bauplan eines Stücks — wie seine Teile angeordnet sind. Kehrt eine Melodie wieder, behält sie ihren Buchstaben; eine neue Melodie bekommt einen neuen. A–B–A (dreiteilig) und A–B–A–C–A (Rondo) sind zwei der ältesten, klarsten Formen. Die Buchstaben machen ein langes Stück leicht verständlich.';

  @override
  String get proseTransposingInstruments =>
      'Manche Instrumente klingen anders als der Ton, den sie lesen. Eine B-Klarinette klingt ein B, wenn sie ein geschriebenes C spielt. Darum wird dieselbe Melodie für verschiedene Instrumente unterschiedlich notiert, damit sie in der richtigen Tonhöhe klingt — das ist Transposition.';

  @override
  String get prosePulse =>
      'Jedes Stück hat einen Herzschlag — einen gleichmäßigen Puls, zu dem du klatschen oder marschieren kannst. Er wird nicht schneller oder langsamer; er ist die tickende Uhr, über der die übrige Musik tanzt.';

  @override
  String get proseHighLow =>
      'Manche Klänge sind hoch und hell wie ein Vogel, andere tief wie eine große Trommel. Zu hören, was höher ist, ist der allererste Schritt zum Notenlesen — hohe Töne stehen oben im System, tiefe unten.';

  @override
  String get proseMelodyDirection =>
      'Eine Melodie kann steigen, fallen oder gleich bleiben — diese Linie ist ihr Verlauf. Zu verfolgen, ob die Melodie aufwärts oder abwärts geht, spürt dein Ohr die Melodie nach, lange bevor du die Töne benennen kannst.';

  @override
  String get proseSameDifferent =>
      'Zwei Klänge können genau gleich sein oder verschieden. „Das ist wieder derselbe Ton“ oder „der hat sich geändert“ zu bemerken übt das genaue Hören, auf dem alle anderen musikalischen Fähigkeiten aufbauen.';

  @override
  String get proseLoudSoft =>
      'Musik kann flüstern oder rufen. Laut und leise (italienisch forte und piano) gehören zu den stärksten Werkzeugen — dieselbe Melodie wirkt leise sanft und laut aufregend.';

  @override
  String get proseFastSlow =>
      'Wie schnell die Schläge kommen, ist das Tempo. Ein langsames Tempo wirkt ruhig oder traurig, ein schnelles geschäftig oder fröhlich. Gleiche Töne, anderes Tempo, ganz andere Stimmung.';

  @override
  String get proseLongShort =>
      'Manche Töne werden lang gehalten, andere huschen kurz vorbei. Diese Notenlängen (Dauern) sind der Rohstoff des Rhythmus — Muster aus langen und kurzen Klängen.';

  @override
  String get proseCountSounds =>
      'Genau genug hinzuhören, um zu zählen, wie viele Töne du gehört hast — zwei, drei, vier — schärft deine musikalische Aufmerksamkeit. Wenn du sie zählen kannst, kannst du sie dir merken und wiederholen.';

  @override
  String get proseAuralMemory =>
      'Musik lebt in deinem Gedächtnis. Ein kurzes Muster zu hören und zurückzugeben — klatschen oder singen — baut das Gehörgedächtnis auf, das jeder Musiker beim Lernen nach Gehör benutzt.';

  @override
  String get proseLearnSongs =>
      'Der schönste Weg in die Musik sind echte Lieder zum Mitsingen. Bekannte Melodien zu lernen und wiederzuerkennen gibt jeder abstrakten Idee — Puls, Tonhöhe, Form — eine Melodie, die du schon kennst.';

  @override
  String get proseTrebleStaff =>
      'Das Violinsystem hat fünf Linien und vier Zwischenräume, in denen die höheren Töne wohnen. Jede Linie und jeder Zwischenraum ist ein Buchstabe, und wenn du sie kennst, kannst du die Melodie der meisten Lieder lesen.';

  @override
  String get proseLedgerMiddleC =>
      'Ist ein Ton zu hoch oder zu tief für das System, bekommt er seine eigene kleine Hilfslinie. Das eingestrichene C sitzt auf einer knapp unter dem Violinsystem — die Tür zwischen den hohen und tiefen Noten.';

  @override
  String get proseNoteValues =>
      'Die Form einer Note sagt, wie lang du sie hältst: die ganze Note am längsten, dann halbe, Viertel- und Achtelnoten, jede halb so lang wie die davor. So wird Rhythmus aufgeschrieben.';

  @override
  String get proseRests =>
      'Auch Stille gehört zur Musik. Eine Pause ist ein geschriebenes Schweigen — zu jeder Notenlänge gibt es eine gleich lange Pause, damit die Musik atmet und die Lücken so genau sind wie die Töne.';

  @override
  String get proseDottedNotes =>
      'Ein kleiner Punkt hinter einer Note macht sie länger — er fügt die Hälfte ihres Wertes hinzu. Eine punktierte halbe Note dauert drei Schläge statt zwei, denn die Hälfte von zwei ist eins, und zwei plus eins ist drei.';

  @override
  String get proseBeatsPerBar =>
      'Musik wird in gleiche Kästchen gepackt, die Takte heißen. Die Schläge in jedem Takt ergeben immer dieselbe Summe, damit der Puls geordnet und leicht zu zählen bleibt.';

  @override
  String get proseTimeSignature =>
      'Die zwei Zahlen am Anfang sagen, wie der Takt gezählt wird: die obere, wie viele Schläge pro Takt, die untere, welche Note einen Schlag bekommt. 4/4 heißt vier Viertelschläge in jedem Takt.';

  @override
  String get proseStrongWeakBeat =>
      'In jedem Takt fühlen sich manche Schläge stärker an als andere — der erste ist der stärkste. Dieses Muster aus starken und schwachen Schlägen lässt einen Walzer anders klingen als einen Marsch.';

  @override
  String get proseDynamicsMarks =>
      'Komponisten schreiben mit Buchstaben, wie laut zu spielen ist: p für piano (leise), f für forte (laut) und sanftere Stufen dazwischen (mp, mf). Diese Dynamik formt das Gefühl der Musik.';

  @override
  String get proseTempoTerms =>
      'Das Tempo hat Namen, meist italienische: Largo sehr langsam, Adagio langsam, Andante Schritttempo, Allegro schnell, Presto sehr schnell. Ein Wort ganz oben setzt die ganze Stimmung.';

  @override
  String get proseRhythmEcho =>
      'Höre einen Rhythmus und klatsche ihn gleich zurück. Dieses Ruf-und-Antwort bringt den Rhythmus in deinen Körper — du spürst das Muster aus lang und kurz, bevor du es liest.';

  @override
  String get proseStepsSkips =>
      'Von einem Ton zum nächsten kannst du schreiten (zum nächsten Buchstaben) oder springen (über einen oder mehr hinweg). Melodien sind meist sanfte Schritte mit gelegentlichen Sprüngen zur Überraschung.';

  @override
  String get proseCMajorScale =>
      'Die C-Dur-Tonleiter sind die weißen Tasten von C bis C — die einfachste, hellste Tonleiter, ohne Kreuze und Bs. Sie ist die Heimat, von der aus jede andere Tonleiter gemessen wird.';

  @override
  String get proseMajorMinorEar =>
      'Dieselben Töne können fröhlich oder traurig wirken, je nachdem, welche wenigen erniedrigt sind. Dur klingt hell und heiter, Moll dunkler und ernster — dein Ohr lernt schnell, sie zu unterscheiden.';

  @override
  String get proseReadingFluency =>
      'Noten lesen wird wie Wörterlesen mit Übung schneller, bis du nicht mehr jede Note ausrechnen musst. Flüssiges Lesen in beiden Schlüsseln lässt dich ein neues Stück fast vom Blatt spielen.';

  @override
  String get proseSingWhatYouHear =>
      'Einen Ton oder eine kurze Melodie zurückzusingen verbindet dein Ohr mit deiner Stimme. Wenn du singen kannst, was du hörst, hast du die Tonhöhe wirklich verstanden — das Herz der Gehörbildung.';

  @override
  String get prosePlayKeyboard =>
      'Auf der Tastatur laufen die Töne von links (tief) nach rechts (hoch), die schwarzen Tasten in Zweier- und Dreiergruppen als Wegweiser. Die richtigen Tasten zu finden macht aus den Noten auf dem Papier Klang unter deinen Fingern.';

  @override
  String get prosePlayCello =>
      'Das Cello spielt man mit dem Bogen über vier Saiten, die linke Hand drückt, um die Tonhöhe zu ändern. Seine Saiten, Fingerplätze und Bogenstriche (Abstrich und Aufstrich) zu lernen führt zu einem warmen, singenden Ton.';

  @override
  String get prosePlayGuitar =>
      'Die Gitarre hat sechs Saiten, die du hinter Bünden drückst und zupfst oder anschlägst. Ihre Saiten und einfache Tabulatur zu lesen und im Takt zu schlagen bringt dich erstaunlich schnell zum Spielen.';

  @override
  String get prosePlayPercussion =>
      'Schlagwerk ist Rhythmus zum Schlagen. Ein Trommelmuster zu lesen und zu spielen — zu wissen, welcher Klang auf welchen Schlag fällt — ist purer Rhythmus, das Rückgrat, das eine ganze Band zusammenhält.';

  @override
  String get proseCompose =>
      'Eine eigene Melodie zu erfinden ist, wo alle Regeln zum Spiel werden. Ein paar Töne zu wählen, sie zu einer Form zu ordnen, die dir gefällt, und sie zu hören ist Komponieren — der schönste Weg zu verstehen, wie Musik funktioniert.';

  @override
  String get proseBassClef =>
      'Der Bassschlüssel liest die tieferen Töne — die linke Hand am Klavier, das Cello, den Bass. Seine Linien und Zwischenräume ergeben andere Buchstaben als der Violinschlüssel, also öffnet er die ganze tiefe Hälfte der Musik.';

  @override
  String get proseGrandStaff =>
      'Verbinde Violin- und Bassschlüssel mit einer Klammer und du bekommst das große System — zwei Systeme auf einmal, eins pro Hand. Das eingestrichene C sitzt in der Lücke dazwischen, beiden gemeinsam.';

  @override
  String get proseClefSigns =>
      'Ein Schlüssel ist das Zeichen am Anfang, das festlegt, welche Linien welche Töne bedeuten. Der Violinschlüssel (G) umkringelt die G-Linie, die zwei Punkte des Bassschlüssels (F) umschließen die F-Linie. Gleiches System, anderer Schlüssel, andere Töne.';

  @override
  String get proseAccidentals =>
      'Ein Kreuz (♯) erhöht einen Ton um einen Halbton, ein B (♭) erniedrigt ihn, ein Auflösungszeichen (♮) hebt beides auf. Mit diesen Vorzeichen erreichen wir die schwarzen Tasten und die Töne zwischen den Buchstaben.';

  @override
  String get proseWholeHalfStep =>
      'Der kleinste Schritt auf der Tastatur ist ein Halbton (zur direkt nächsten Taste). Zwei davon ergeben einen Ganzton. Tonleitern sind nur bestimmte Leitern aus Ganz- und Halbtönen — das Muster macht ihren Klang aus.';

  @override
  String get proseMajorScales =>
      'Jede Dur-Tonleiter folgt demselben Rezept aus Ganz- und Halbtönen, von jedem beliebigen Ton aus. Stimmt das Muster, klingen C-Dur, G-Dur und alle anderen gleich hell und vertraut.';

  @override
  String get proseTiesSlurs =>
      'Ein Bogen kann zweierlei bedeuten. Ein Haltebogen verbindet zwei GLEICHE Töne zu einem längeren Klang; ein Bindebogen über VERSCHIEDENEN Tönen heißt, sie weich verbunden zu spielen. Gleicher Bogen, gegensätzliche Aufgaben.';

  @override
  String get proseArticulation =>
      'Artikulation ist, wie eine Note gespielt wird — kurz und abgesetzt (staccato, ein Punkt über der Note) oder betont (ein Akzent). Es ist der Unterschied, jedes Wort knapp oder weich zu sprechen.';

  @override
  String get proseBeams =>
      'Kurze Noten tragen einzelne Fähnchen oder werden durch einen dicken Balken verbunden. Balken gruppieren die Noten innerhalb eines Schlags, sodass ein Takt schneller Noten viel leichter zu lesen ist als eine Reihe loser Fähnchen.';

  @override
  String get proseAnacrusis =>
      'Nicht jede Melodie beginnt auf Schlag eins. Ein Auftakt ist ein Ton oder zwei vor dem ersten vollen Takt — denk an das „Hap-“ vor „Happy Birthday“. Die Musik lehnt sich hinein, bevor sie landet.';

  @override
  String get proseCompoundMeter =>
      'Im zusammengesetzten Takt wie 6/8 teilt sich der Schlag in Dreier statt Zweier und bekommt ein rollendes, wiegendes Gefühl. Man zählt in zwei großen Dreierschlägen — eins-und-a, zwei-und-a — wie ein Boot auf sanften Wellen.';

  @override
  String get proseArrangeLoops =>
      'Du musst nicht jede Note schreiben, um Musik zu machen. Fertige Loops zu schichten und anzuordnen — ein Schlagzeug-Groove, eine Basslinie, ein Akkordteppich — lehrt, wie Teile zu einem vollen, ausgewogenen Track zusammenpassen.';

  @override
  String get proseChordQualities =>
      'Neben Dur und Moll gibt es zwei weitere Dreiklang-Arten: vermindert (beide Terzen klein, gespannt und unruhig) und übermäßig (beide Terzen weit, seltsam und traumhaft). Die Art bestimmt sich durch die genauen Größen der gestapelten Terzen.';

  @override
  String get proseChordSymbols =>
      'Leadsheets benennen Akkorde mit kurzen Symbolen über der Melodie — C, Am, G7, Dm. Lernst du sie zu lesen, kannst du die Harmonie eines ganzen Lieds aus einer einzigen Akkordzeile spielen, so wie eine Band.';

  @override
  String get proseMelodicDictation =>
      'Eine kurze Melodie zu hören und aufzuschreiben ist Diktat — die härteste Prüfung fürs Ohr. Es verbindet Tonhöhe, Rhythmus und Gedächtnis: Du entschlüsselst die Melodie, wie du ein eben gehörtes Wort schreibst.';

  @override
  String get prosePhrasingQa =>
      'Melodien kommen oft paarweise, wie ein Gespräch. Die erste Phrase stellt eine Frage und bleibt offen, die zweite antwortet und kommt zur Ruhe. Diese Frage-und-Antwort-Form zu hören zeigt dir, wohin eine Melodie will.';

  @override
  String get proseInversions =>
      'Die Töne eines Akkords können in verschiedener Reihenfolge gestapelt werden. Sitzt ein anderer Ton als der Grundton unten, ist der Akkord umgekehrt (Umkehrung) — gleicher Akkord, andere Farbe und ein weicherer Weg von Akkord zu Akkord.';

  @override
  String get proseTenorClef =>
      'Der Tenorschlüssel ist ein C-Schlüssel, der weiter oben im System auf das eingestrichene C zeigt. Er dient für die höheren Töne von Instrumenten wie Cello und Fagott, damit sie keinen Wald aus Hilfslinien über dem Bass brauchen.';

  @override
  String get proseSatbVoices =>
      'Chormusik steht in vier Stimmen — Sopran, Alt, Tenor und Bass, von hoch nach tief. Alle vier zugleich zu lesen, jede mit eigener Linie, ist die Art, einem Choral zu folgen.';

  @override
  String get proseScoreReading =>
      'Eine Partitur stapelt jede Instrumentenstimme zugleich auf der Seite. Ihr zu folgen — über mehrere Systeme hinweg die Stelle zu halten, während die Musik läuft — ist die Fähigkeit, mit der ein Dirigent das ganze Ensemble vom Papier hört.';

  @override
  String get proseOrnaments =>
      'Verzierungen sind kleine Ausschmückungen an einer Note — ein Triller (schnelles Wechseln mit dem Ton darüber), ein Mordent (ein rascher Schlenker) oder ein Doppelschlag (eine Kringel um die Note). Sie geben Glanz, ohne die Melodie darunter zu ändern.';

  @override
  String get proseInstrumentFamilies =>
      'Das Orchester ordnet seine Instrumente nach der Art, wie sie Klang erzeugen, in Familien: Streicher (gestrichen oder gezupft), Holzbläser, Blechbläser, Schlagwerk und Tasten. Die Familien zu kennen hilft dir, beim Hören herauszufinden, wer was spielt.';

  @override
  String get proseVoiceLeading =>
      'Stimmführung beschreibt, wie jeder Ton eines Akkords zum nächsten weiterschreitet — möglichst glatt, wobei jede Stimme so wenig wie möglich springt, damit die Teile wie eigenständige singende Linien klingen. Die klassische Regel lautet, Parallelen in Quinten und Oktaven zu vermeiden: Bewegen sich zwei Stimmen im gleichen Abstand in dieselbe Richtung, verlieren sie ihre Eigenständigkeit und verschmelzen zu einer. Solche Stellen zu erkennen und zu glätten macht vier Stimmen erst lebendig.';

  @override
  String get gameInstrumentFamily => 'Welche Familie?';

  @override
  String get gameInstrumentFamilySubtitle =>
      'Ordne ein Instrument seiner Familie zu: Streicher, Holzbläser, Blechbläser, Schlagwerk oder Tasten.';

  @override
  String get instrumentFamilyPrompt => 'Zu welcher Familie gehört es?';

  @override
  String get familyStrings => 'Streicher';

  @override
  String get familyWoodwind => 'Holzbläser';

  @override
  String get familyBrass => 'Blechbläser';

  @override
  String get familyPercussion => 'Schlagwerk';

  @override
  String get familyKeyboard => 'Tasten';

  @override
  String get instrViolin => 'Geige';

  @override
  String get instrCello => 'Cello';

  @override
  String get instrGuitar => 'Gitarre';

  @override
  String get instrHarp => 'Harfe';

  @override
  String get instrFlute => 'Flöte';

  @override
  String get instrClarinet => 'Klarinette';

  @override
  String get instrOboe => 'Oboe';

  @override
  String get instrSaxophone => 'Saxofon';

  @override
  String get instrRecorder => 'Blockflöte';

  @override
  String get instrTrumpet => 'Trompete';

  @override
  String get instrTrombone => 'Posaune';

  @override
  String get instrHorn => 'Horn';

  @override
  String get instrTuba => 'Tuba';

  @override
  String get instrDrums => 'Schlagzeug';

  @override
  String get instrXylophone => 'Xylophon';

  @override
  String get instrTimpani => 'Pauke';

  @override
  String get instrTriangle => 'Triangel';

  @override
  String get instrPiano => 'Klavier';

  @override
  String get instrOrgan => 'Orgel';

  @override
  String get primerFamilyTitle => 'Instrumentenfamilien';

  @override
  String get primerFamilyStrings =>
      'Streicher klingen, wenn man sie streicht oder zupft: Geige, Cello, Gitarre und Harfe.';

  @override
  String get primerFamilyWinds =>
      'Bläser brauchen deinen Atem. Holzbläser wie Flöte, Klarinette und Saxofon; Blechbläser wie Trompete, Posaune und Tuba.';

  @override
  String get primerFamilyPercKeys =>
      'Schlagwerk wird geschlagen — Trommeln, Xylophon und Triangel. Tasteninstrumente wie Klavier und Orgel spielen viele Töne zugleich.';

  @override
  String get conceptPulse => 'Ein gleichmäßiger Puls (Grundschlag)';

  @override
  String get conceptHighLow => 'Höher und tiefer';

  @override
  String get conceptMelodyDirection => 'Eine Melodie steigt oder fällt';

  @override
  String get conceptSameDifferent => 'Gleich oder verschieden';

  @override
  String get conceptLoudSoft => 'Laut und leise';

  @override
  String get conceptFastSlow => 'Schnell und langsam';

  @override
  String get conceptLongShort => 'Lange und kurze Noten';

  @override
  String get conceptCountSounds => 'Zähle die Töne, die du hörst';

  @override
  String get conceptTrebleStaff => 'Noten im Violinschlüssel';

  @override
  String get conceptLedgerMiddleC => 'Hilfslinien und das eingestrichene C';

  @override
  String get conceptNoteValues => 'Ganze, halbe, Viertel- und Achtelnoten';

  @override
  String get conceptRests => 'Pausen sind Stille';

  @override
  String get conceptDottedNotes => 'Der Punkt gibt die Hälfte dazu';

  @override
  String get conceptBeatsPerBar => 'Schläge füllen einen Takt';

  @override
  String get conceptTimeSignature => 'Die Taktangabe lesen';

  @override
  String get conceptStrongWeakBeat => 'Betonte und unbetonte Schläge';

  @override
  String get conceptDynamicsMarks => 'p und f (piano/forte)';

  @override
  String get conceptTempoTerms => 'Italienische Tempo-Wörter';

  @override
  String get conceptRhythmEcho => 'Einen gehörten Rhythmus nachklatschen';

  @override
  String get conceptStepsSkips => 'Schritte und Sprünge';

  @override
  String get conceptCMajorScale => 'Die C-Dur-Tonleiter';

  @override
  String get conceptMajorMinorEar => 'Dur klingt hell, Moll dunkler';

  @override
  String get conceptSongForm => 'Strophe und Refrain; Wiederholungen';

  @override
  String get conceptBassClef => 'Noten im Bassschlüssel';

  @override
  String get conceptGrandStaff => 'Zwei Systeme, zwei Hände';

  @override
  String get conceptClefSigns => 'Violin- oder Bassschlüssel';

  @override
  String get conceptAccidentals => 'Kreuze und Be (Vorzeichen)';

  @override
  String get conceptEnharmonics => 'Eine Taste, zwei Namen (Fis = Ges)';

  @override
  String get conceptWholeHalfStep => 'Ganztöne und Halbtöne';

  @override
  String get conceptKeySignatures => 'Vorzeichen am Anfang (Tonarten)';

  @override
  String get conceptMajorScales => 'Dur-Tonleitern bauen';

  @override
  String get conceptIntervals => 'Intervalle: der Abstand zwischen Tönen';

  @override
  String get conceptTriads => 'Dur- und Moll-Dreiklänge';

  @override
  String get conceptTiesSlurs => 'Halte- und Bindebögen';

  @override
  String get conceptArticulation => 'Staccato und Akzente';

  @override
  String get conceptBeams => 'Balken und Fähnchen';

  @override
  String get conceptAnacrusis => 'Der Auftakt';

  @override
  String get conceptCompoundMeter => 'Zusammengesetzter Takt (6/8)';

  @override
  String get conceptSyncopation => 'Betonungen neben dem Schlag (Synkope)';

  @override
  String get conceptTriplets => 'Triolen und andere Tuolen';

  @override
  String get conceptCircleOfFifths => 'Der Quintenzirkel';

  @override
  String get conceptMinorScales => 'Natürliches und harmonisches Moll';

  @override
  String get conceptChordQualities => 'Vermindert und übermäßig';

  @override
  String get conceptSeventhChords => 'Septakkorde';

  @override
  String get conceptChordSymbols => 'Akkordsymbole (Leadsheet)';

  @override
  String get conceptCadences => 'Wie Phrasen enden (Kadenzen)';

  @override
  String get conceptHarmonicFunction => 'Tonika, Subdominante, Dominante';

  @override
  String get conceptRomanNumerals => 'Römische Stufen (Ziffern)';

  @override
  String get conceptMelodicDictation => 'Eine gehörte Melodie aufschreiben';

  @override
  String get conceptPhrasingQa => 'Frage-und-Antwort-Phrasen';

  @override
  String get conceptMusicalForm => 'Form: ABA, Rondo, Thema mit Variationen';

  @override
  String get conceptModulation => 'Die Tonart wechseln (Modulation)';

  @override
  String get conceptInversions => 'Akkord-Umkehrungen';

  @override
  String get conceptTransposingInstruments => 'Transponierende Instrumente';

  @override
  String get conceptTenorClef => 'Der Tenorschlüssel';

  @override
  String get conceptSatbVoices => 'Vierstimmig (SATB) lesen';

  @override
  String get conceptScoreReading => 'Eine mehrsystemige Partitur lesen';

  @override
  String get conceptOrnaments =>
      'Verzierungen (Triller, Mordent, Doppelschlag)';

  @override
  String get conceptModes => 'Kirchentonarten (Dorisch usw.)';

  @override
  String get conceptInstrumentFamilies =>
      'Instrumentenfamilien / das Orchester';

  @override
  String get conceptReadingFluency => 'Noten flüssig lesen (beide Schlüssel)';

  @override
  String get conceptAuralMemory => 'Höre und merke dir, was erklingt';

  @override
  String get conceptSingWhatYouHear =>
      'Einen Ton oder ein Intervall nachsingen';

  @override
  String get conceptPlayKeyboard => 'Tasten finden und spielen';

  @override
  String get conceptPlayCello => 'Cello spielen: Saiten, Finger, Bogen';

  @override
  String get conceptPlayGuitar =>
      'Gitarre spielen: Saiten, Tabulatur, Anschlag';

  @override
  String get conceptPlayPercussion => 'Einen Trommelrhythmus lesen und spielen';

  @override
  String get conceptCompose => 'Eine eigene Melodie erfinden';

  @override
  String get conceptArrangeLoops => 'Loops schichten und arrangieren';

  @override
  String get conceptLearnSongs => 'Echte Lieder lernen und erkennen';

  @override
  String get areaPulse => 'Puls';

  @override
  String get areaReading => 'Notenlesen';

  @override
  String get areaDuration => 'Notenwerte';

  @override
  String get areaMeter => 'Takt';

  @override
  String get areaDynamics => 'Dynamik';

  @override
  String get areaTempo => 'Tempo';

  @override
  String get areaPitch => 'Tonhöhe';

  @override
  String get areaScales => 'Tonleitern';

  @override
  String get areaIntervals => 'Intervalle';

  @override
  String get areaChords => 'Akkorde';

  @override
  String get areaHarmony => 'Harmonik';

  @override
  String get areaArticulation => 'Artikulation';

  @override
  String get areaTranspose => 'Transposition';

  @override
  String get areaForm => 'Form';

  @override
  String get areaTimbre => 'Klangfarbe';

  @override
  String get areaTechnique => 'Musizieren';

  @override
  String get areaAural => 'Gehörbildung';

  @override
  String get areaCreating => 'Gestalten';

  @override
  String get areaRepertoire => 'Repertoire';

  @override
  String get textbookBandG12 =>
      'Musik beginnt mit deinem Körper: den gleichmäßigen Puls spüren, hoch und tief, laut und leise, schnell und langsam hören. Noten liest du noch nicht — du hörst und bewegst dich.';

  @override
  String get textbookBandG34 =>
      'Jetzt bekommen Noten Namen und Plätze im System. Du lernst, wie lange jede dauert, wie sie einen Takt füllen und wie man eine einfache Melodie in C-Dur liest.';

  @override
  String get textbookBandG56 =>
      'Beide Hände, beide Schlüssel. Kreuze und Be geben den Noten neue Farben; du misst den Abstand zwischen Tönen (Intervalle) und stapelst sie zu deinen ersten Akkorden.';

  @override
  String get textbookBandG78 =>
      'Die Musik wird reicher: Moll-Tonarten, der Quintenzirkel, Akkorde mit einer besonderen Septime und wie Phrasen zur Ruhe kommen (Kadenzen). Du beginnst zu hören, WARUM sich Akkorde bewegen.';

  @override
  String get textbookBandG910 =>
      'Das fortgeschrittene Werkzeug: Akkord-Umkehrungen, transponierende Instrumente, das Lesen einer ganzen Partitur und die Formen und Farben (Form, Kirchentonarten), mit denen Komponisten ganze Stücke bauen.';

  @override
  String get textbookGradesG12 => 'Stufe 1';

  @override
  String get textbookGradesG34 => 'Stufe 2';

  @override
  String get textbookGradesG56 => 'Stufe 3';

  @override
  String get textbookGradesG78 => 'Stufe 4';

  @override
  String get textbookGradesG910 => 'Stufe 5';

  @override
  String get tutorialReadAloud => 'Vorlesen';

  @override
  String get tutorialAutoRead => 'Jeden Schritt vorlesen';

  @override
  String get ttsVoicePickerTitle => 'Vorlesestimme';

  @override
  String get ttsVoicePickerSubtitle => 'Installierte Gerätestimme wählen';

  @override
  String get ttsVoicePickerDefault => 'Standard';

  @override
  String get voiceModelsTitle => 'Sprachmodelle';

  @override
  String get voiceModelsSubtitle => 'HD-Stimmen laden und verwalten';

  @override
  String get voiceModelsCachedLabel => 'Gespeichert';

  @override
  String get voiceModelsDownloaded => 'Heruntergeladen';

  @override
  String get voiceModelsNotDownloaded => 'Nicht heruntergeladen';

  @override
  String get voiceModelsDownload => 'Herunterladen';

  @override
  String get voiceModelsRemove => 'Entfernen';

  @override
  String get ttsVoiceTitle => 'Vorlesestimme';

  @override
  String get ttsVoiceLessonTitle => 'Stimme für Lektionen';

  @override
  String get ttsVoiceAuto => 'Automatisch';

  @override
  String get ttsVoiceAutoSubtitle =>
      'Die beste geladene natürliche Stimme, sonst die Gerätestimme';

  @override
  String get ttsVoiceDevice => 'Gerätestimme';

  @override
  String get ttsVoiceDeviceSubtitle => 'Im Gerät eingebaut · kein Download';

  @override
  String get ttsVoiceFollowSettings => 'Wie in den Einstellungen';

  @override
  String ttsVoiceFollowSettingsSubtitle(String voice) {
    return 'Zurzeit: $voice';
  }

  @override
  String get ttsVoiceNaturalHeader =>
      'Natürliche Stimmen – einmal laden, dann auch offline';

  @override
  String get ttsVoiceSyntheticNote =>
      'Natürliche Stimmen sind computererzeugte (KI-)Stimmen.';

  @override
  String get ttsVoiceLangDe => 'Deutsch';

  @override
  String get ttsVoiceLangEn => 'Englisch';

  @override
  String get ttsVoiceLarge => 'groß';

  @override
  String ttsVoiceDownloadFailed(String reason) {
    return 'Download fehlgeschlagen: $reason';
  }

  @override
  String ttsVoiceUnavailable(String reason) {
    return 'Natürliche Stimmen laufen auf diesem Gerät nicht: $reason';
  }

  @override
  String get ttsVoicePreview => 'Anhören';

  @override
  String get ttsVoicePreviewText => 'Hallo! Ich lese dir die Lektionen vor.';

  @override
  String get ttsVoiceChange => 'Stimme ändern';

  @override
  String ttsFallbackNotDownloaded(String voice) {
    return 'Gerätestimme verwendet: $voice ist noch nicht geladen.';
  }

  @override
  String ttsFallbackUnavailable(String voice) {
    return 'Gerätestimme verwendet: $voice läuft auf diesem Gerät nicht.';
  }

  @override
  String ttsFallbackFailed(String voice) {
    return 'Gerätestimme verwendet: $voice konnte nicht sprechen.';
  }

  @override
  String get libraryCreditsVoices => 'Vorlesestimmen';

  @override
  String get transcriptionEngineTitle => 'Notierungs-Engine';

  @override
  String get transcriptionEngineIntro =>
      'Wie aus einer Aufnahme Noten werden. Neuronale Engines sind genauer, laden aber ein Modell und laufen in der App (nicht in der Web-Version). Rhythmus, Schlagzeug und die geschriebenen Noten laufen immer auf dem Gerät.';

  @override
  String get transcriptionQualityLabel => 'Modellqualität';

  @override
  String get transcriptionQualityFast => 'Schnell';

  @override
  String get transcriptionQualityBalanced => 'Ausgewogen';

  @override
  String get transcriptionQualityAccurate => 'Genau';

  @override
  String get transcriptionAdvancedLabel => 'Erweitert – Engine pro Schritt';

  @override
  String get transcriptionStepF0 => 'Melodie-Tonhöhe';

  @override
  String get transcriptionStepPoly => 'Akkorde & Klavier';

  @override
  String get transcriptionStepSep => 'Song aufteilen';

  @override
  String get transcriptionStepChords => 'Akkorde';

  @override
  String get transcriptionStepTab => 'Aufnahme → Gitarren-Tab';

  @override
  String get transcriptionBackendAuto => 'Auto';

  @override
  String get transcriptionBackendDart => 'Auf dem Gerät';

  @override
  String get transcriptionBackendNeural => 'Neuronal';

  @override
  String get transcriptionBackendOnnx => 'ONNX';

  @override
  String get transcriptionBackendOnnxFfi => 'ONNX (nativ)';

  @override
  String get transcriptionBackendCrispasr => 'GGUF (nativ)';

  @override
  String get transcriptionF0ViterbiLabel => 'Tonhöhe glätten';

  @override
  String get transcriptionF0ViterbiSubtitle =>
      'Ruhigere Töne, keine Oktavsprünge – etwas langsamer (nur neuronale Tonhöhe)';

  @override
  String get transcriptionNoteModelLabel => 'Notenmodell (GGUF nativ)';

  @override
  String get transcriptionNoteModelSubtitle =>
      'Wird verwendet, wenn „Akkorde & Klavier“ auf GGUF (nativ) läuft. Wird beim ersten Auswählen dieser Engine heruntergeladen.';

  @override
  String get transcriptionNoteModelAuto => 'Auto (Klavier, 77 MB)';

  @override
  String get transcriptionNoteModelBasicPitch => 'Basic Pitch (110 KB)';

  @override
  String get transcriptionNoteModelPiano => 'Klavier-Spezialist (77 MB)';

  @override
  String get transcriptionNoteModelMt3 => 'MT3 – viele Instrumente (96 MB)';

  @override
  String get trackerNativeCommand => 'Roher nativer Befehl';

  @override
  String get trackerNativeCommandHint =>
      'Der ursprüngliche Formatbefehl, erhalten für den Export im selben Format';

  @override
  String get trackerNativeEffect => 'Effekt';

  @override
  String get trackerNativeParam => 'Param';

  @override
  String get trackerModuleHeader => 'Modul-Header';

  @override
  String get trackerGlobalVolume => 'Gesamtlautstärke';

  @override
  String get trackerInitialSpeed => 'Anfangstempo (Speed)';

  @override
  String openInCannotTitle(String mode) {
    return 'Kann nicht in $mode geöffnet werden';
  }

  @override
  String get openInAudioNotNotes =>
      'Audio ist noch keine Noten – zuerst „Transkribieren“ verwenden.';

  @override
  String openInLossTitle(String mode) {
    return 'In $mode öffnen?';
  }

  @override
  String get openInLossLost => 'Das geht dabei verloren:';

  @override
  String get openInLossChanged => 'Das ändert sich:';

  @override
  String get openInCancel => 'Abbrechen';

  @override
  String get openInConfirm => 'Trotzdem öffnen';

  @override
  String get openInOk => 'OK';

  @override
  String get appModeTracker => 'Tracker';

  @override
  String get appModeLoop => 'Loop Studio';

  @override
  String get appModeScore => 'Partitur';

  @override
  String get appModeTab => 'Tabulatur';

  @override
  String get appModeAudio => 'Audio';

  @override
  String get openInTooltip => 'Öffnen in …';

  @override
  String get openInCopyTooltip => 'Kopie öffnen in …';

  @override
  String get openInReplaceTooltip => 'Öffnen & ersetzen über …';

  @override
  String get openInEdgeAlreadyHere => 'Schon hier.';

  @override
  String get openInEdgeToAudio =>
      'Wird zu Audio – Noten sind dann nicht mehr editierbar.';

  @override
  String get openInEdgeFromAudio => 'Braucht Transkription.';

  @override
  String get openInEdgeTabTracker =>
      'Behält Saite und Bund – ein Kanal pro Saite.';

  @override
  String get openInEdgeTrackerTab =>
      'Liest jeden Kanal als Saite. Für Techniken den Side-Car mitnehmen.';

  @override
  String get openInEdgeTabScore =>
      'Behält Tonhöhen UND Saite/Bund (im Side-Car).';

  @override
  String get openInEdgeScoreTab =>
      'Wählt einen spielbaren Fingersatz für dich.';

  @override
  String get openInEdgeToLoopGrid =>
      'Rastet auf das Achtelnoten-Loop-Raster ein.';

  @override
  String get openInEdgeLoopTab =>
      'Wählt einen spielbaren Fingersatz; verwirft die Velocity.';

  @override
  String get openInEdgeLoopScore =>
      'Setzt den Loop in Noten; verwirft die Velocity.';

  @override
  String get openInEdgeLoopTracker =>
      'Ein Kanal pro Akkordstimme; behält die Velocity.';

  @override
  String get openInEdgeTrackerScore => 'Verwirft Effektbefehle.';

  @override
  String get openInEdgeScoreTracker => 'Quantisiert auf das Pattern-Raster.';

  @override
  String get openInEdgeTrackerLoop =>
      'Nimmt den vollsten Kanal auf das Achtelnoten-Raster.';

  @override
  String get reasonEffectColumns =>
      'Effektspalten-Befehle und Instrumente je Zelle';

  @override
  String get reasonNoChannels => 'dieses Lied hat keine Kanäle';

  @override
  String get reasonQuantizedPatternGrid =>
      'Noten auf das Pattern-Raster quantisiert';

  @override
  String get reasonPartsBeyondFirst =>
      'Stimmen nach der ersten (eine Tabulatur hat nur eine)';

  @override
  String get reasonSnappedLoopGrid =>
      'Noten auf das Achtelnoten-Loop-Raster gerastet';

  @override
  String get reasonVelocityScore =>
      'Velocity je Note (eine Partitur trägt Dynamikzeichen, keine Werte)';

  @override
  String get reasonFingeringChosen =>
      'Fingersatz für dich gewählt — eine Partitur sagt nicht, welche Saite';

  @override
  String get reasonLengthsRounded =>
      'Notenlängen auf den nächsten Notenwert gerundet';

  @override
  String get reasonStringFretLoop =>
      'Saite und Bund (ein Loop-Track trägt Tonhöhen)';

  @override
  String get reasonTabNotWholeBars =>
      'die Tabulatur füllt keine ganzen Takte — der Loop wird keine saubere Länge haben';

  @override
  String get reasonTuningAssumed => 'Stimmung angenommen — das Lied trug keine';

  @override
  String reasonClampedToNut(int string) {
    return 'eine Note unter der leeren Saite $string wurde zum Sattel geklemmt';
  }

  @override
  String reasonOtherChannels(int count) {
    return 'die anderen $count Kanäle — ein Loop-Track ist einstimmig';
  }

  @override
  String reasonChordsSpread(int count) {
    return 'Akkorde auf $count Kanäle verteilt — ein Kanal spielt eine Note zur Zeit';
  }

  @override
  String reasonFingeringChosenN(int count) {
    return 'Fingersatz für die $count Noten ohne gespeicherte Griffweise gewählt';
  }

  @override
  String reasonPitchedChannels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count melodische Kanäle (ein Beat trägt nur Schlagzeug)',
      one: 'ein melodischer Kanal (ein Beat trägt nur Schlagzeug)',
    );
    return '$_temp0';
  }

  @override
  String reasonChannelMismatch(int count, int strings) {
    return 'Kanalzahl ($count) passt nicht zur $strings-saitigen Stimmung';
  }

  @override
  String get transportPlay => 'Abspielen';

  @override
  String get transportPause => 'Pause';

  @override
  String get transportStop => 'Stopp';

  @override
  String get transportRecord => 'Aufnehmen';

  @override
  String get transportLoop => 'Schleife';

  @override
  String get transportUndo => 'Rückgängig';

  @override
  String get transportRedo => 'Wiederholen';

  @override
  String get transportMetronome => 'Metronom';

  @override
  String get transportCountIn => 'Einzähler';

  @override
  String get transportCountingIn => 'Zählt ein …';

  @override
  String get transportTempo => 'Tempo (BPM)';

  @override
  String get transportPosition => 'Takt und Zählzeit';

  @override
  String get openInLiveTrack => 'Änderungen gehen zurück in die Projektspur';

  @override
  String get openInMakesCopy => 'Öffnet eine Kopie — Änderungen bleiben dort';

  @override
  String get mixerConsoleTitle => 'Mischpult';

  @override
  String get mixerConsoleEmpty =>
      'Noch keine Spuren. Füge im Tracker oder im Tab-Editor eine mit „Zum Projekt hinzufügen“ hinzu — dann erscheint sie hier.';

  @override
  String get mixerLevel => 'Pegel';

  @override
  String get mixerPan => 'Panorama';

  @override
  String get mixerFx => 'Effekte';

  @override
  String mixerFxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Effekte',
      one: '1 Effekt',
      zero: 'Effekte',
    );
    return '$_temp0';
  }

  @override
  String mixerFxTitle(String track) {
    return 'Effekte auf $track';
  }

  @override
  String get mixerAddBus => 'Effekt-Bus hinzufügen';

  @override
  String get mixerBus => 'Effekt-Bus';

  @override
  String get mixerRemoveBus => 'Bus entfernen';

  @override
  String get mixerSend => 'Send';

  @override
  String mixerBusName(int n) {
    return 'Bus $n';
  }

  @override
  String mixerSendTo(String bus) {
    return 'An $bus';
  }

  @override
  String get mixerMute => 'Stumm';

  @override
  String get mixerSolo => 'Solo';

  @override
  String get mixerPlay => 'Mix abspielen';

  @override
  String get mixerStop => 'Stopp';

  @override
  String get mixerSkippedOne => '1 Spur klingt noch nicht';

  @override
  String mixerSkippedMany(int count) {
    return '$count Spuren klingen noch nicht';
  }

  @override
  String get mixerNothingToPlay =>
      'Nichts abzuspielen — alle Spuren sind stumm oder leer.';

  @override
  String get gameNoteHighway => 'Notenbahn';

  @override
  String get gameNoteHighwaySubtitle =>
      'Noten fallen auf die Tasten — spiel mit';

  @override
  String get gameNoteHighwayGuitar => 'Saitenbahn';

  @override
  String get gameNoteHighwayGuitarSubtitle =>
      'Eine Spur pro Saite, Bundzahlen auf den Blöcken';

  @override
  String get gameNoteHighwayCello => 'Bogenbahn';

  @override
  String get gameNoteHighwayCelloSubtitle =>
      'Cellosaiten als Spuren, mit Fingersätzen';

  @override
  String get highwayStart => 'Los';

  @override
  String get highwayStop => 'Stopp';

  @override
  String get highwayOptions => 'Einstellungen';

  @override
  String get highwayInstrument => 'Instrument';

  @override
  String get highwayInstrumentPiano => 'Klavier';

  @override
  String get highwayInstrumentGuitar => 'Gitarre';

  @override
  String get highwayInstrumentBass => 'Bass';

  @override
  String get highwayInstrumentUkulele => 'Ukulele';

  @override
  String get highwayInstrumentCello => 'Cello';

  @override
  String get highwayInstrumentPads => 'Pads';

  @override
  String get highwayPiece => 'Stück';

  @override
  String get highwayNoPieces =>
      'Für dieses Instrument gibt es noch kein eingebautes Stück — öffne eins aus dem Liederbuch.';

  @override
  String get highwayMode => 'Modus';

  @override
  String get highwayModeWatch => 'Zuschauen';

  @override
  String get highwayModePlay => 'Mitspielen';

  @override
  String get highwayDifficulty => 'Schwierigkeit';

  @override
  String get highwayDifficultyRelaxed => 'Ganz ruhig';

  @override
  String get highwayDifficultyEasy => 'Leicht';

  @override
  String get highwayDifficultyMedium => 'Mittel';

  @override
  String get highwayDifficultyHard => 'Schwer';

  @override
  String get highwayDifficultyExpert => 'Profi';

  @override
  String get highwaySkin => 'Farben';

  @override
  String get highwaySkinMidnight => 'Mitternacht';

  @override
  String get highwaySkinNeon => 'Neon';

  @override
  String get highwaySkinSunrise => 'Sonnenaufgang';

  @override
  String get highwaySkinInk => 'Tinte';

  @override
  String get highwayLook => 'Ansicht';

  @override
  String get highwayLookFlat => 'Flach';

  @override
  String get highwayLookArcade => 'Arcade';

  @override
  String get highwayHands => 'Wer spielt was';

  @override
  String get highwayHandsBoth => 'Alles';

  @override
  String get highwayHandsFirst => 'Nur die erste Stimme';

  @override
  String get highwayHandsSecond => 'Nur die zweite Stimme';

  @override
  String get highwayTempo => 'Tempo';

  @override
  String get highwayShowStrip => 'Lesestreifen';

  @override
  String get highwayShowStripTab =>
      'Tabulatur über der Bahn — Saiten und Bundzahlen';

  @override
  String get highwayShowStripNames => 'Notennamen über der Bahn';

  @override
  String get highwayBacking => 'Begleitung';

  @override
  String get highwayBackingHint =>
      'Das Stück spielt mit. Deine Treffer werden still gewertet.';

  @override
  String get highwayBackingWaits =>
      'Nicht möglich, solange die Bahn auf dich wartet.';

  @override
  String get highwayCountIn => 'Gleich geht’s los…';

  @override
  String get highwayWaiting => 'Wartet auf dich…';

  @override
  String get highwayHits => 'Treffer';

  @override
  String get highwayStreak => 'Serie';

  @override
  String get projectAddTrack => 'Zum Projekt hinzufügen';

  @override
  String get projectAdded => 'Zum Projekt hinzugefügt';

  @override
  String get highwayLoop => 'Einen Abschnitt üben';

  @override
  String get highwayLoopWhole => 'Ganzes Stück';

  @override
  String highwayLoopBars(int from, int to) {
    return 'Takte $from–$to';
  }

  @override
  String get highwayLoopHint =>
      'Der Abschnitt wiederholt sich, bis du stoppst. Üben zählt nicht für Sterne — acht Takte zwanzigmal sind nicht das Stück.';

  @override
  String get highwayInstrumentDrums => 'Schlagzeug';

  @override
  String get gameBeatHighway => 'Beat-Bahn';

  @override
  String get gameBeatHighwaySubtitle =>
      'Schläge fallen auf das Set — spiel den Groove';

  @override
  String get highwayInput => 'Wie du spielst';

  @override
  String get highwayInputTouch => 'Tasten antippen';

  @override
  String get highwayInputMic => 'Dein Instrument';

  @override
  String get highwayInputMicHint =>
      'Spiel dein echtes Instrument — die App hört zu. Sie hört einen Ton auf einmal, ein Akkord zählt also für den Ton, den sie erwischt.';

  @override
  String get workshopPartFx => 'Effekte';

  @override
  String get workshopPartFxHint =>
      'Effekte nur für diese Stimme — eine gedämpfte Trompete neben einem klaren Klavier. Wird mit der Stimme gespeichert und reist mit der Partitur mit.';

  @override
  String get primerHighwayTitle => 'So funktioniert die Notenbahn';

  @override
  String get primerHighwayFall =>
      'Die Blöcke fallen auf das Instrument unten. Ein Block landet genau auf der Taste, Saite oder dem Pad, das du spielen musst — das ist die ganze Anweisung.';

  @override
  String get primerHighwayHit =>
      'Spiel ihn, wenn er die helle Linie erreicht. Ein bisschen zu früh oder zu spät zählt auch; die höheren Stufen verlangen nur mehr Genauigkeit.';

  @override
  String get primerHighwayWait =>
      'Auf der leichtesten Stufe WARTET die Musik auf dich. Lass dir Zeit, den Ton zu finden — das Stück geht erst weiter, wenn du spielst.';

  @override
  String get primerHighwayHands =>
      'In einem zweihändigen Stück hat jede Hand ihre eigene Farbe. Du kannst eine Hand übernehmen und die andere sich selbst spielen lassen.';

  @override
  String get primerHighwayStrip =>
      'Der Streifen oben zeigt dieselbe Musik als Noten oder Tabulatur. Schau auf die Blöcke, blick auf den Streifen — irgendwann liest du den Streifen.';

  @override
  String get primerBeatHighwayTitle => 'So funktioniert die Beat-Bahn';

  @override
  String get primerBeatHighwayLanes =>
      'Eine Spur pro Trommel: Bass, Snare, Tom, Hi-Hat, Becken — von links nach rechts. Das Pad unten leuchtet in derselben Farbe wie die Schläge, die darauf zufallen.';

  @override
  String get primerBeatHighwayKeys =>
      'Du kannst die Pads antippen oder die Zahlentasten 1 bis 5 benutzen — die Zahl steht auf jedem Pad.';

  @override
  String get primerBeatHighwayLadder =>
      'Fang oben in der Liste an: nur Bass und Snare, langsam. Hi-Hats kommen erst, wenn die beiden sitzen, und jeden Groove kannst du noch langsamer stellen.';

  @override
  String get trackerPads => 'Pads';

  @override
  String get trackerMidiInput => 'MIDI-Eingang';

  @override
  String get trackerMidiUnavailable =>
      'Kein MIDI-Zugriff. Prüfe dein Gerät oder die Browserberechtigungen.';

  @override
  String get trackerMidiEmpty =>
      'Schließe einen MIDI-Controller an und aktualisiere die Liste.';

  @override
  String get trackerMidiWaiting => 'Warte auf den ausgewählten Controller.';

  @override
  String get trackerMidiDisconnect => 'Trennen';

  @override
  String get trackerMidiRefresh => 'Aktualisieren';

  @override
  String get trackerPadsHint =>
      'Spiele Noten mit den Fingern. Bei eingeschalteter Live-Aufnahme landen sie am Abspielkopf — ein Akkord verteilt sich auf die nächsten Kanäle.';

  @override
  String get highwayPractiseThese => 'Zum Üben';

  @override
  String highwayMissedTimes(String name, int count) {
    return '$name ($count×)';
  }

  @override
  String get highwayNothingMissed => 'Du hast keinen einzigen verpasst.';

  @override
  String get highwayInputReview => 'Aufnehmen und anhören';

  @override
  String get highwayInputReviewHint =>
      'Spiel das ganze Stück auf deinem Instrument. Während des Spielens wird nichts bewertet — die Aufnahme wird danach angehört, so zählen auch Akkorde.';

  @override
  String get highwayReviewListening => 'Deine Aufnahme wird angehört…';

  @override
  String get trackerDropLossyTitle => 'Beim Ablegen geht etwas verloren';

  @override
  String get trackerDropAnyway => 'Trotzdem ablegen';

  @override
  String get fxPresetCopied => 'Effektkette kopiert';

  @override
  String get fxPresetInvalid => 'Diese Kette konnte nicht gelesen werden.';

  @override
  String get browserChannelHint =>
      'Ziehe einen Klang oder eine Kette auf einen Kanalkopf, um das Instrument oder die Effekte zu ersetzen.';

  @override
  String get browserLaneHint =>
      'Ziehe eine Kette auf eine Spur, um ihre Effekte zu ersetzen.';

  @override
  String get fxPresetsTitle => 'Gespeicherte Effekte';

  @override
  String get fxPresetsHint =>
      'Von dir gespeicherte Ketten — von überall. Tippe eine an, um sie hier zu verwenden.';

  @override
  String get fxPresetsEmpty =>
      'Noch nichts gespeichert. Baue eine Kette und sichere sie hier.';

  @override
  String get fxPresetSaveCurrent => 'Diese Kette sichern';

  @override
  String get fxPresetSaveTitle => 'Name für diese Kette';

  @override
  String get fxPresetNameHint => 'z. B. Warme Begleitung';

  @override
  String get fxPresetSave => 'Sichern';

  @override
  String get fxPresetAutomationDropped =>
      'Automation lässt sich nicht in einem Preset sichern — die Effekte bleiben, die bewegten Regler nicht.';

  @override
  String get trayPutSong => 'Song auf die Ablage legen';

  @override
  String get trayPutTab => 'Tabulatur auf die Ablage legen';

  @override
  String get gameChart => 'Akkord-Chart';

  @override
  String get gameChartSubtitle =>
      'Ein Akkord-Chart schreiben und mit der Band mitspielen';

  @override
  String get chartPlay => 'Abspielen';

  @override
  String get chartStop => 'Stopp';

  @override
  String get chartBpm => 'BPM';

  @override
  String get chartEditAsText => 'Als Text bearbeiten';

  @override
  String get chartTextHelp =>
      'Ein Takt zwischen jedem |. Zwei Akkorde teilen den Takt. % oder ein leerer Takt hält den Akkord. [A] beginnt einen Abschnitt, [A] x2 wiederholt ihn.';

  @override
  String chartUnreadableChords(int count, String chords) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Akkorde waren nicht lesbar: $chords',
      one: 'Ein Akkord war nicht lesbar: $chords',
    );
    return '$_temp0';
  }

  @override
  String get chartCancel => 'Abbrechen';

  @override
  String get chartOk => 'Übernehmen';

  @override
  String get chartKeypadClearBar => 'Takt leeren';

  @override
  String get chartKeypadSet => 'Setzen';

  @override
  String get chartKeypadMore => 'Mehr Optionen';

  @override
  String get chartKeypadFewer => 'Weniger Optionen';

  @override
  String get chartKeypadExtension => 'Erweiterung';

  @override
  String get chartKeypadAlterations => 'Alterationen';

  @override
  String get chartKeypadBass => 'Basston (Slash-Akkord)';

  @override
  String get chartKeypadNone => 'keiner';

  @override
  String get conceptChordCharts => 'Akkord-Charts lesen und schreiben';

  @override
  String get proseChordCharts =>
      'Ein Akkord-Chart schreibt ein Lied als Takte mit Akkordsymbolen statt mit Noten — nur die Harmonie, also genau das, was eine Rhythmusgruppe wirklich liest. Jeder Takt sagt, welchen Akkord du wie lange spielst, so passt ein ganzes Lied auf eine Seite und jedes Instrument kann mitspielen.';

  @override
  String get chartSaveAs => 'Name des Charts';

  @override
  String get chartSave => 'Sichern';

  @override
  String chartSaved(String name) {
    return '„$name“ gesichert';
  }

  @override
  String get chartNoneSaved =>
      'Noch keine gesicherten Charts. Gib diesem einen Namen und sichere ihn.';

  @override
  String get chartLibrary => 'Gesicherte Charts';

  @override
  String get chartDelete => 'Löschen';

  @override
  String chartBarCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Takte',
      one: '1 Takt',
    );
    return '$_temp0';
  }

  @override
  String get chartUnreadableSaved =>
      'Dieses Chart wurde mit einer neueren Version gesichert und lässt sich nicht öffnen.';

  @override
  String get chartBandMix => 'Band-Mix';

  @override
  String get chartIntensity => 'Intensität';

  @override
  String get chartSwing => 'Swing';

  @override
  String get chartLoopSection => 'Diesen Teil wiederholen';

  @override
  String get chartLoopStop => 'Wiederholung beenden';

  @override
  String get chartLoopForever => 'Endlos wiederholen';

  @override
  String chartLoopRepeats(int n) {
    return 'Noch $n Mal wiederholen';
  }

  @override
  String get chartCountIn => 'Einzähltakte';

  @override
  String get chartCountInClick => 'Einzählen mit Klick';

  @override
  String get chartClick => 'Klick';

  @override
  String get chartClickOff => 'Aus';

  @override
  String get chartClickEveryBeat => 'Jeder Schlag';

  @override
  String get chartClickDownbeat => 'Nur die Eins';

  @override
  String get chartPractice => 'Üben';

  @override
  String get chartPracticeHelp =>
      'Das Stück läuft in Schleife; jede Runde ändert sich wie unten eingestellt.';

  @override
  String get chartPracticeTempoStep => 'Tempo pro Runde (BPM)';

  @override
  String get chartPracticeKeys => 'Tonarten';

  @override
  String get chartPracticeKeysChromatic => 'Aufwärts';

  @override
  String get chartPracticeKeysFourths => 'Quarten';

  @override
  String get chartPracticeKeysRandom => 'Zufällig';

  @override
  String get chartPracticeFade => 'Harmonie ausblenden';

  @override
  String get chartPracticeFadeHelp =>
      'Erst fallen die Akkorde weg, dann der Bass, dann alles außer einem Klick.';

  @override
  String get chartPracticeTaper => 'Band ausdünnen';

  @override
  String chartPracticeDropOut(int percent) {
    return 'Stille Takte: $percent %';
  }

  @override
  String chartPracticePass(int n) {
    return 'Runde $n';
  }

  @override
  String get chartRecent => 'Zuletzt gespielt';

  @override
  String get chartTags => 'Schlagwörter';

  @override
  String get chartTagsHelp => 'Schlagwörter mit Kommas trennen';

  @override
  String chartTagsFor(String name) {
    return 'Schlagwörter für $name';
  }

  @override
  String get chartOpenInLoopStudio => 'Im Loop-Studio öffnen';

  @override
  String get chartLoopNothing =>
      'Keiner dieser Akkorde passt zur Band im Loop-Studio – sie spielt nur die sechs Hauptakkorde einer Tonart.';

  @override
  String chartLoopReduced(int used, int total, int skipped, int simplified) {
    return 'Das Loop-Studio spielt die Takte 1–$used von $total: $skipped Akkorde weggelassen, $simplified vereinfacht.';
  }

  @override
  String get chartStyle => 'Stil';

  @override
  String get chartChoruses => 'Durchgänge';

  @override
  String get chartTranspose => 'Transponieren';

  @override
  String get chartTransposeSounding => 'Das Stück versetzen';

  @override
  String get chartTransposeSoundingHelp =>
      'Ändert die Tonart. Die Band spielt sie ebenfalls.';

  @override
  String get chartTransposeReading => 'Was du liest';

  @override
  String get chartTransposeReadingHelp =>
      'Ändert nur die gedruckten Akkorde — die Band bleibt unberührt.';

  @override
  String get chartTransposeCapo => 'Kapodaster';

  @override
  String get chartTransposeReset => 'Zurücksetzen';

  @override
  String get chartAnalysis => 'Erklären';

  @override
  String chartAnalysisKey(String key) {
    return 'Tonart $key';
  }

  @override
  String get chartAnalysisPhrases => 'Phrasen';

  @override
  String chartAnalysisBar(int bar) {
    return 'Takt $bar';
  }

  @override
  String chartAnalysisBars(int from, int to) {
    return 'Takte $from–$to';
  }

  @override
  String get chartAnalysisEmpty =>
      'Füge Akkorde hinzu, dann werden sie hier erklärt.';

  @override
  String get chartShare => 'Teilen';

  @override
  String get chartShareCopy => 'Teilen-Code kopieren';

  @override
  String get chartShareCopyHint =>
      'Ein kurzer Code, den jemand anders einfügen kann';

  @override
  String get chartShareCopied => 'Teilen-Code kopiert';

  @override
  String get chartSharePaste => 'Ein Stück einfügen';

  @override
  String get chartSharePasteHint =>
      'Code, Akkordraster, ChordPro, Zahlen oder JAMS';

  @override
  String get chartShareOpened => 'Chart geöffnet';

  @override
  String get chartSharePasteFailed => 'In der Zwischenablage war kein Stück.';

  @override
  String get chartReharm => 'Du könntest auch spielen';

  @override
  String chartImportOpenedAs(String format) {
    return 'Geöffnet: $format';
  }

  @override
  String get chartImportFormatToken => 'ein Freigabe-Code';

  @override
  String get chartImportFormatTextGrid => 'ein Akkordraster';

  @override
  String get chartImportFormatChordPro => 'eine ChordPro-Datei';

  @override
  String get chartImportFormatNashville => 'Nashville-Zahlen';

  @override
  String get chartImportFormatJams => 'eine JAMS-Datei';

  @override
  String get chartImportBarsInferred =>
      'Taktlängen wurden geraten — bitte prüfen';

  @override
  String get chartLevelLabel => 'Detailgrad für Akkordblätter';

  @override
  String get chartLevelSubtitle => 'Wie viele Akkorde das Tastenfeld anbietet';

  @override
  String get chartLevelBeginner => 'Einfach';

  @override
  String get chartLevelLearner => 'Standard';

  @override
  String get chartLevelExpert => 'Vollständig';

  @override
  String get chartLevelNote =>
      'Ändert nur, was du BEARBEITEN kannst — jedes Stück öffnet und spielt vollständig.';

  @override
  String get songbookPlayWithBand => 'Mit Band spielen';

  @override
  String get songbookNoChordsFound =>
      'Aus diesem Stück ließen sich keine Akkorde lesen.';

  @override
  String get setlistTitle => 'Setlisten';

  @override
  String get setlistNew => 'Neue Setliste';

  @override
  String get setlistNamePrompt => 'Name der Setliste';

  @override
  String get setlistEmpty =>
      'Noch keine Setlisten. Leg eine für den nächsten Auftritt an.';

  @override
  String get setlistNoSongs => 'Noch keine Stücke — tippe auf Hinzufügen.';

  @override
  String get setlistAdd => 'Stücke hinzufügen';

  @override
  String get setlistDelete => 'Setliste löschen';

  @override
  String get setlistRemoveSong => 'Aus der Setliste entfernen';

  @override
  String get setlistMissingChart => 'Stück fehlt';

  @override
  String get setlistMissingHint =>
      'Dieses Stück ist nicht mehr gespeichert. Es bleibt hier stehen, damit du es siehst.';

  @override
  String get setlistEntryKey => 'Tonart';

  @override
  String get setlistEntryTempo => 'Tempo';

  @override
  String get setlistEntryNote => 'Hinweis';

  @override
  String get setlistEntryUseChart => 'Wie notiert';

  @override
  String get setlistOverrideHint =>
      'Nur für diesen Auftritt — das Stück selbst bleibt unverändert.';

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stücke',
      one: '1 Stück',
      zero: 'keine Stücke',
    );
    return '$_temp0';
  }

  @override
  String get chartOpenFailed => 'Dieses Stück konnte nicht geöffnet werden.';

  @override
  String get gigMode => 'Auftritts-Modus';

  @override
  String get gigModeHint =>
      'Große Schrift, kein Bearbeiten, Bildschirm bleibt an';

  @override
  String get gigNext => 'Nächstes Stück';

  @override
  String get gigPrev => 'Vorheriges Stück';

  @override
  String gigPosition(int index, int total) {
    return '$index von $total';
  }

  @override
  String get gigEnd => 'Ende des Sets';

  @override
  String get gigLocked => 'Im Auftritts-Modus ist Bearbeiten aus';

  @override
  String get chartSearch => 'Gespeicherte Stücke suchen';

  @override
  String get chartSearchNone => 'Dazu passt nichts.';

  @override
  String get chartFavourites => 'Nur markierte';

  @override
  String get chartFavourite => 'Stück markieren';

  @override
  String get chartUnfavourite => 'Markierung entfernen';

  @override
  String get gigPlay => 'Abspielen';

  @override
  String get gigPause => 'Stopp';

  @override
  String get gigAutoAdvance => 'Automatisch weiter';

  @override
  String get transcriptionSepModelLabel => 'Trennmodell (GGUF nativ)';

  @override
  String get transcriptionSepModelSubtitle =>
      'Zerlegt einen Song in Spuren – zum Transkribieren und zum Üben mit deinem eigenen Song. Wird beim ersten Gebrauch heruntergeladen.';

  @override
  String get transcriptionSepModelAuto => 'Auto (HTDemucs, 38 MB)';

  @override
  String get transcriptionSepModelHtdemucs => 'HTDemucs – 4 Spuren (38 MB)';

  @override
  String get transcriptionSepModelMiniBs =>
      'Mini BS-RoFormer – 4 Spuren (50 MB)';

  @override
  String get transcriptionSepModelMelBand =>
      'Mel-Band RoFormer – nur Gesang (436 MB)';

  @override
  String get gamePracticeStems => 'Mit deinem Song üben';

  @override
  String get gamePracticeStemsSubtitle =>
      'Zerlege einen Song in Gesang, Schlagzeug, Bass und Rest – schalte eins stumm und spiel mit';

  @override
  String get practiceStemsPick => 'Song auswählen';

  @override
  String get practiceStemsPickHint =>
      'WAV, MP3, FLAC, OGG, Opus oder AAC. Der Song verlässt dieses Gerät nicht.';

  @override
  String get practiceStemsModeFour => 'Gesang, Schlagzeug, Bass, Rest';

  @override
  String get practiceStemsModeVoice => 'Nur Gesang (Karaoke)';

  @override
  String practiceStemsDownloadNote(int mb) {
    return 'Beim ersten Mal wird das Trennmodell heruntergeladen ($mb MB).';
  }

  @override
  String get practiceStemsDecoding => 'Song wird gelesen …';

  @override
  String practiceStemsSeparating(int minutes) {
    return 'Song wird zerlegt – das dauert etwa $minutes Min.';
  }

  @override
  String get practiceStemsBeats => 'Suche den Takt …';

  @override
  String get practiceStemsUnavailable =>
      'Zum Zerlegen eines Songs braucht es die Engine auf dem Gerät – auf diesem Gerät gibt es sie noch nicht.';

  @override
  String get practiceStemsFailed =>
      'Diese Datei konnte nicht gelesen oder zerlegt werden.';

  @override
  String practiceStemsTooLong(int minutes) {
    return 'Dieser Song ist länger als $minutes Minuten – zu lang, um ihn auf diesem Gerät zu zerlegen. Nimm einen kürzeren Song oder kürze diesen vorher.';
  }

  @override
  String get practiceStemsNoAudio =>
      'Audiowiedergabe ist hier nicht verfügbar.';

  @override
  String get practiceStemVocals => 'Gesang';

  @override
  String get practiceStemDrums => 'Schlagzeug';

  @override
  String get practiceStemBass => 'Bass';

  @override
  String get practiceStemOther => 'Alles andere';

  @override
  String get practiceStemsAll => 'Alles';

  @override
  String practiceStemsWithout(String stem) {
    return 'Ohne $stem';
  }

  @override
  String get practiceStemsSolo => 'Solo';

  @override
  String get practiceStemsMute => 'Stumm';

  @override
  String practiceStemsTempo(int bpm) {
    return '≈ $bpm BPM';
  }

  @override
  String get practiceStemsBack => '10 s zurück';

  @override
  String get practiceStemsForward => '10 s vor';

  @override
  String get practiceStemsSingAlong => 'Melodie singen';

  @override
  String get practiceStemsFindingMelody => 'Suche die Melodie …';

  @override
  String get practiceStemsNoMelody =>
      'Im Gesang wurde keine deutliche Melodie gefunden.';

  @override
  String get practiceStemsAnother => 'Anderer Song';

  @override
  String get practiceStemsLoop => 'Einen Teil wiederholen';

  @override
  String get practiceStemsSpeed => 'Tempo';

  @override
  String get practiceStemsPreparing => 'Langsamere Fassung wird vorbereitet …';
}
