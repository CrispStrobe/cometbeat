import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en')
  ];

  /// Inspector heading: pizzicato or arco
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get workshopPlayingState;

  /// Plucked, the printed abbreviation
  ///
  /// In en, this message translates to:
  /// **'pizz.'**
  String get workshopPizzicato;

  /// Bowed, the printed marking
  ///
  /// In en, this message translates to:
  /// **'arco'**
  String get workshopArco;

  /// Inspector heading for bow direction
  ///
  /// In en, this message translates to:
  /// **'Bowing'**
  String get workshopBowing;

  /// A pulled bow stroke
  ///
  /// In en, this message translates to:
  /// **'Down-bow'**
  String get workshopBowDown;

  /// A pushed bow stroke
  ///
  /// In en, this message translates to:
  /// **'Up-bow'**
  String get workshopBowUp;

  /// Let the rules choose the stroke again
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get workshopBowAuto;

  /// Notes lower than the instrument's lowest string
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 note below the range}other{{count} notes below the range}}'**
  String workshopPlayBelowRange(int count);

  /// Notes above the instrument's practical top
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 note above the range}other{{count} notes above the range}}'**
  String workshopPlayAboveRange(int count);

  /// Notes needing a position/technique above the chosen skill
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 note beyond this level}other{{count} notes beyond this level}}'**
  String workshopPlayOutOfReach(int count);

  /// Tab Editor menu: name the left-hand finger for every fretted note
  ///
  /// In en, this message translates to:
  /// **'Add left-hand fingerings'**
  String get tabAddFingerings;

  /// Score Editor part menu: write guitar left-hand fingerings
  ///
  /// In en, this message translates to:
  /// **'Add — guitar'**
  String get workshopFingeringsGuitar;

  /// Score Editor: instrument preset when adding a part
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get workshopInstrumentViolin;

  /// Score Editor: instrument preset when adding a part
  ///
  /// In en, this message translates to:
  /// **'Viola'**
  String get workshopInstrumentViola;

  /// Score Editor: instrument preset when adding a part
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get workshopInstrumentCello;

  /// Score Editor: instrument preset when adding a part
  ///
  /// In en, this message translates to:
  /// **'Double bass'**
  String get workshopInstrumentDoubleBass;

  /// Score Editor: instrument preset when adding a part
  ///
  /// In en, this message translates to:
  /// **'Blank part'**
  String get workshopInstrumentBlank;

  /// No description provided for @workshopEditFingerings.
  ///
  /// In en, this message translates to:
  /// **'Edit fingerings'**
  String get workshopEditFingerings;

  /// No description provided for @workshopReviewFingerings.
  ///
  /// In en, this message translates to:
  /// **'Review fingerings'**
  String get workshopReviewFingerings;

  /// No description provided for @workshopCurrentFingering.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get workshopCurrentFingering;

  /// No description provided for @workshopFingeringHint.
  ///
  /// In en, this message translates to:
  /// **'Check the notes to change. Notes with existing fingerings start unchecked.'**
  String get workshopFingeringHint;

  /// No description provided for @workshopStringNumbers.
  ///
  /// In en, this message translates to:
  /// **'String numbers'**
  String get workshopStringNumbers;

  /// No description provided for @workshopApplyFingerings.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get workshopApplyFingerings;

  /// No description provided for @workshopClearFingerings.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get workshopClearFingerings;

  /// No description provided for @workshopNoFingerings.
  ///
  /// In en, this message translates to:
  /// **'No suitable notes in this voice.'**
  String get workshopNoFingerings;

  /// No description provided for @workshopFingeringsStale.
  ///
  /// In en, this message translates to:
  /// **'The score changed. Review the fingerings again.'**
  String get workshopFingeringsStale;

  /// Score Editor part menu heading for bowed instruments and guitar
  ///
  /// In en, this message translates to:
  /// **'Fingering suggestions'**
  String get workshopPartFingerings;

  /// Score Editor part menu: fingering skill level — the player the part is FOR, not a quality setting
  ///
  /// In en, this message translates to:
  /// **'Add — first position'**
  String get workshopFingeringsFirst;

  /// Score Editor part menu: fingering skill level — the player the part is FOR, not a quality setting
  ///
  /// In en, this message translates to:
  /// **'Add — positions 1–4'**
  String get workshopFingeringsNeck;

  /// Score Editor part menu: fingering skill level — the player the part is FOR, not a quality setting
  ///
  /// In en, this message translates to:
  /// **'Add — whole neck + thumb'**
  String get workshopFingeringsAdvanced;

  /// Spoken form of a raised cello position, e.g. raised 2nd. Cello positions are numbered by letter name; a chromatic step between two of them is the lower one raised.
  ///
  /// In en, this message translates to:
  /// **'Position {n} raised'**
  String celloPositionRaised(int n);

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'CometBeat'**
  String get appTitle;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Discover the universe of music!'**
  String get homeTagline;

  /// No description provided for @moduleNoteValues.
  ///
  /// In en, this message translates to:
  /// **'Note Values'**
  String get moduleNoteValues;

  /// No description provided for @moduleNoteValuesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Whole, half, quarter — how long does a note last?'**
  String get moduleNoteValuesSubtitle;

  /// No description provided for @moduleNoteReading.
  ///
  /// In en, this message translates to:
  /// **'Reading Notes'**
  String get moduleNoteReading;

  /// No description provided for @moduleNoteReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Treble and bass clef — which note is that?'**
  String get moduleNoteReadingSubtitle;

  /// No description provided for @moduleMeasures.
  ///
  /// In en, this message translates to:
  /// **'Measures & Meter'**
  String get moduleMeasures;

  /// No description provided for @moduleMeasuresSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fill the measure so everything adds up'**
  String get moduleMeasuresSubtitle;

  /// No description provided for @moduleScales.
  ///
  /// In en, this message translates to:
  /// **'Scales'**
  String get moduleScales;

  /// No description provided for @moduleScalesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Major and minor, step by step'**
  String get moduleScalesSubtitle;

  /// No description provided for @moduleChords.
  ///
  /// In en, this message translates to:
  /// **'Chords & Intervals'**
  String get moduleChords;

  /// No description provided for @moduleChordsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build triads and train your ears'**
  String get moduleChordsSubtitle;

  /// No description provided for @moduleHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony'**
  String get moduleHarmony;

  /// No description provided for @moduleHarmonySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tonic, subdominant, dominant'**
  String get moduleHarmonySubtitle;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon!'**
  String get comingSoon;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @advancedGameHint.
  ///
  /// In en, this message translates to:
  /// **'Advanced! Earn 2 stars in the other Cello Corner games first.'**
  String get advancedGameHint;

  /// No description provided for @unlockHintProgress.
  ///
  /// In en, this message translates to:
  /// **'Keep playing {module} to unlock this — {have} of {need} done!'**
  String unlockHintProgress(String module, int have, int need);

  /// No description provided for @unlockHint.
  ///
  /// In en, this message translates to:
  /// **'Play {module} first to unlock this!'**
  String unlockHint(String module);

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @dueForReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to review} =1{1 item to review} other{{count} items to review}}'**
  String dueForReview(int count);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @karteikastenTitle.
  ///
  /// In en, this message translates to:
  /// **'Flashcard boxes'**
  String get karteikastenTitle;

  /// No description provided for @trickyNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your tricky spots'**
  String get trickyNotesTitle;

  /// No description provided for @trickyNotesHint.
  ///
  /// In en, this message translates to:
  /// **'The skills you miss most — reading, rhythm, chords and more. Review practises these first.'**
  String get trickyNotesHint;

  /// No description provided for @trickyMissed.
  ///
  /// In en, this message translates to:
  /// **'missed {count}×'**
  String trickyMissed(int count);

  /// No description provided for @moduleProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get moduleProgressTitle;

  /// No description provided for @boxNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get boxNew;

  /// No description provided for @boxMastered.
  ///
  /// In en, this message translates to:
  /// **'Mastered'**
  String get boxMastered;

  /// No description provided for @masteredOfTracked.
  ///
  /// In en, this message translates to:
  /// **'{mastered} of {tracked} mastered'**
  String masteredOfTracked(int mastered, int tracked);

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @workshopTitle.
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get workshopTitle;

  /// No description provided for @workshopComposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Composition Workshop'**
  String get workshopComposeTitle;

  /// No description provided for @workshopTimeSignature.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get workshopTimeSignature;

  /// No description provided for @workshopHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a note value, then tap the staff to write your tune.'**
  String get workshopHint;

  /// No description provided for @workshopEditHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the staff to move this note, or Delete it.'**
  String get workshopEditHint;

  /// No description provided for @workshopDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get workshopDelete;

  /// No description provided for @workshopRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get workshopRest;

  /// No description provided for @workshopRestLength.
  ///
  /// In en, this message translates to:
  /// **'Rest length'**
  String get workshopRestLength;

  /// No description provided for @workshopRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get workshopRedo;

  /// No description provided for @workshopDot.
  ///
  /// In en, this message translates to:
  /// **'Dotted'**
  String get workshopDot;

  /// No description provided for @workshopAccidental.
  ///
  /// In en, this message translates to:
  /// **'Accidental'**
  String get workshopAccidental;

  /// No description provided for @workshopKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get workshopKey;

  /// No description provided for @workshopSelectPrev.
  ///
  /// In en, this message translates to:
  /// **'Select previous'**
  String get workshopSelectPrev;

  /// No description provided for @workshopSelectNext.
  ///
  /// In en, this message translates to:
  /// **'Select next'**
  String get workshopSelectNext;

  /// No description provided for @workshopUp.
  ///
  /// In en, this message translates to:
  /// **'Up a semitone'**
  String get workshopUp;

  /// No description provided for @workshopDown.
  ///
  /// In en, this message translates to:
  /// **'Down a semitone'**
  String get workshopDown;

  /// No description provided for @workshopReady.
  ///
  /// In en, this message translates to:
  /// **'Pick a value, then tap a note'**
  String get workshopReady;

  /// No description provided for @workshopTapStaff.
  ///
  /// In en, this message translates to:
  /// **'Tap the staff to place a note'**
  String get workshopTapStaff;

  /// No description provided for @workshopScoreSettings.
  ///
  /// In en, this message translates to:
  /// **'Score settings'**
  String get workshopScoreSettings;

  /// No description provided for @workshopClef.
  ///
  /// In en, this message translates to:
  /// **'Clef'**
  String get workshopClef;

  /// No description provided for @workshopClefMidBar.
  ///
  /// In en, this message translates to:
  /// **'Clef (mid-bar)'**
  String get workshopClefMidBar;

  /// No description provided for @workshopVoice1.
  ///
  /// In en, this message translates to:
  /// **'V1'**
  String get workshopVoice1;

  /// No description provided for @workshopVoice2.
  ///
  /// In en, this message translates to:
  /// **'V2'**
  String get workshopVoice2;

  /// No description provided for @workshopVoice1Long.
  ///
  /// In en, this message translates to:
  /// **'Voice 1'**
  String get workshopVoice1Long;

  /// No description provided for @workshopVoice2Long.
  ///
  /// In en, this message translates to:
  /// **'Voice 2'**
  String get workshopVoice2Long;

  /// No description provided for @workshopVoiceSelectorHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose which independent melodic line receives newly inserted notes'**
  String get workshopVoiceSelectorHelp;

  /// No description provided for @workshopVoiceLegend.
  ///
  /// In en, this message translates to:
  /// **'Independent voices'**
  String get workshopVoiceLegend;

  /// No description provided for @workshopVoiceOverlapHelp.
  ///
  /// In en, this message translates to:
  /// **'Notes aligned in V1 and V2 sound together. Use Chord to stack any number of notes in one voice.'**
  String get workshopVoiceOverlapHelp;

  /// No description provided for @workshopSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set score title'**
  String get workshopSetTitle;

  /// No description provided for @workshopMetadata.
  ///
  /// In en, this message translates to:
  /// **'Score details'**
  String get workshopMetadata;

  /// No description provided for @workshopFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get workshopFieldTitle;

  /// No description provided for @workshopComposer.
  ///
  /// In en, this message translates to:
  /// **'Composer'**
  String get workshopComposer;

  /// No description provided for @workshopLyricist.
  ///
  /// In en, this message translates to:
  /// **'Lyricist'**
  String get workshopLyricist;

  /// No description provided for @workshopMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More score actions'**
  String get workshopMoreActions;

  /// No description provided for @workshopZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get workshopZoomIn;

  /// No description provided for @workshopZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get workshopZoomOut;

  /// No description provided for @workshopOpen.
  ///
  /// In en, this message translates to:
  /// **'Open a file…'**
  String get workshopOpen;

  /// No description provided for @workshopLoadFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Load from music library'**
  String get workshopLoadFromLibrary;

  /// No description provided for @workshopExport.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get workshopExport;

  /// No description provided for @workshopExportChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a format'**
  String get workshopExportChoose;

  /// Export sheet: this format writes every instrument part.
  ///
  /// In en, this message translates to:
  /// **'All {count} parts'**
  String workshopExportAllParts(int count);

  /// Export sheet: warns that the format drops all but the active part.
  ///
  /// In en, this message translates to:
  /// **'Only “{part}” — this format cannot hold several parts'**
  String workshopExportActivePartOnly(String part);

  /// No description provided for @workshopSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved: {path}'**
  String workshopSavedTo(String path);

  /// No description provided for @workshopDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name}'**
  String workshopDownloaded(String name);

  /// No description provided for @musicExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export as…'**
  String get musicExportTitle;

  /// No description provided for @musicExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet'**
  String get musicExportEmpty;

  /// No description provided for @musicExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get musicExportFailed;

  /// No description provided for @musicExportShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get musicExportShared;

  /// No description provided for @musicExportPart.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get musicExportPart;

  /// No description provided for @musicExportAllParts.
  ///
  /// In en, this message translates to:
  /// **'All parts'**
  String get musicExportAllParts;

  /// No description provided for @audioExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export sound'**
  String get audioExportTitle;

  /// No description provided for @audioExportWav.
  ///
  /// In en, this message translates to:
  /// **'WAV (uncompressed)'**
  String get audioExportWav;

  /// No description provided for @audioExportMp3.
  ///
  /// In en, this message translates to:
  /// **'MP3 (smaller)'**
  String get audioExportMp3;

  /// No description provided for @audioExportOpus.
  ///
  /// In en, this message translates to:
  /// **'Opus (smallest, best quality)'**
  String get audioExportOpus;

  /// No description provided for @audioExportAac.
  ///
  /// In en, this message translates to:
  /// **'AAC (smaller, Apple-friendly)'**
  String get audioExportAac;

  /// No description provided for @audioExportOpusRateNote.
  ///
  /// In en, this message translates to:
  /// **'Opus always saves at 48 kHz.'**
  String get audioExportOpusRateNote;

  /// No description provided for @audioExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet'**
  String get audioExportEmpty;

  /// No description provided for @audioExportStemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Export stems'**
  String get audioExportStemsTitle;

  /// No description provided for @audioExportStemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tracks, one file each'**
  String audioExportStemsCount(int count);

  /// No description provided for @audioExportStemsSave.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get audioExportStemsSave;

  /// No description provided for @audioExportStemsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} stems'**
  String audioExportStemsSaved(int count);

  /// No description provided for @audioExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get audioExportFailed;

  /// No description provided for @audioExportSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String audioExportSavedTo(String path);

  /// No description provided for @workshopExportXml.
  ///
  /// In en, this message translates to:
  /// **'Export MusicXML'**
  String get workshopExportXml;

  /// No description provided for @workshopExportSvg.
  ///
  /// In en, this message translates to:
  /// **'Export SVG (print)'**
  String get workshopExportSvg;

  /// No description provided for @workshopExportImage.
  ///
  /// In en, this message translates to:
  /// **'Export image (PNG)'**
  String get workshopExportImage;

  /// No description provided for @workshopExportedImage.
  ///
  /// In en, this message translates to:
  /// **'Image saved'**
  String get workshopExportedImage;

  /// No description provided for @workshopMarquee.
  ///
  /// In en, this message translates to:
  /// **'Select notes (rubber-band)'**
  String get workshopMarquee;

  /// No description provided for @workshopCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get workshopCut;

  /// No description provided for @workshopPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get workshopPaste;

  /// No description provided for @workshopMoveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get workshopMoveLeft;

  /// No description provided for @workshopMoveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get workshopMoveRight;

  /// No description provided for @workshopTransferSelection.
  ///
  /// In en, this message translates to:
  /// **'Move selection to part'**
  String get workshopTransferSelection;

  /// No description provided for @workshopTransferApply.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get workshopTransferApply;

  /// No description provided for @workshopTransferContiguous.
  ///
  /// In en, this message translates to:
  /// **'Select consecutive notes or rests in one voice.'**
  String get workshopTransferContiguous;

  /// No description provided for @workshopTransferTransposition.
  ///
  /// In en, this message translates to:
  /// **'Choose a part with the same transposition.'**
  String get workshopTransferTransposition;

  /// No description provided for @workshopTransferFull.
  ///
  /// In en, this message translates to:
  /// **'The destination voice is full.'**
  String get workshopTransferFull;

  /// No description provided for @workshopTransferLinked.
  ///
  /// In en, this message translates to:
  /// **'This move would break a tie, tuplet, slur or hairpin.'**
  String get workshopTransferLinked;

  /// No description provided for @workshopTransferStructure.
  ///
  /// In en, this message translates to:
  /// **'This selection contains a clef, meter, tempo, key or barline change.'**
  String get workshopTransferStructure;

  /// No description provided for @workshopExtendLeft.
  ///
  /// In en, this message translates to:
  /// **'Extend selection left'**
  String get workshopExtendLeft;

  /// No description provided for @workshopExtendRight.
  ///
  /// In en, this message translates to:
  /// **'Extend selection right'**
  String get workshopExtendRight;

  /// No description provided for @workshopSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String workshopSelectedCount(int count);

  /// No description provided for @workshopRepeatStart.
  ///
  /// In en, this message translates to:
  /// **'Repeat starts here'**
  String get workshopRepeatStart;

  /// No description provided for @workshopRepeatEnd.
  ///
  /// In en, this message translates to:
  /// **'Repeat ends here'**
  String get workshopRepeatEnd;

  /// No description provided for @workshopChangeHere.
  ///
  /// In en, this message translates to:
  /// **'Change from here…'**
  String get workshopChangeHere;

  /// No description provided for @workshopChangeHereTitle.
  ///
  /// In en, this message translates to:
  /// **'Change from this note'**
  String get workshopChangeHereTitle;

  /// No description provided for @workshopNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get workshopNoChange;

  /// No description provided for @workshopVolta.
  ///
  /// In en, this message translates to:
  /// **'Ending'**
  String get workshopVolta;

  /// No description provided for @workshopNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get workshopNavigation;

  /// No description provided for @workshopTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get workshopTempo;

  /// No description provided for @workshopInitialTempo.
  ///
  /// In en, this message translates to:
  /// **'Initial tempo…'**
  String get workshopInitialTempo;

  /// No description provided for @workshopTempoNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get workshopTempoNone;

  /// No description provided for @workshopGraceNotes.
  ///
  /// In en, this message translates to:
  /// **'Grace notes…'**
  String get workshopGraceNotes;

  /// No description provided for @workshopGraceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No grace notes yet — tap a note to add one.'**
  String get workshopGraceEmpty;

  /// No description provided for @workshopGraceAcciaccatura.
  ///
  /// In en, this message translates to:
  /// **'Acciaccatura'**
  String get workshopGraceAcciaccatura;

  /// No description provided for @workshopGraceAppoggiatura.
  ///
  /// In en, this message translates to:
  /// **'Appoggiatura'**
  String get workshopGraceAppoggiatura;

  /// No description provided for @workshopStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get workshopStop;

  /// No description provided for @workshopPlayWithInstrument.
  ///
  /// In en, this message translates to:
  /// **'Play with an instrument…'**
  String get workshopPlayWithInstrument;

  /// No description provided for @workshopMutePart.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get workshopMutePart;

  /// No description provided for @workshopPartView.
  ///
  /// In en, this message translates to:
  /// **'Show this part alone'**
  String get workshopPartView;

  /// No description provided for @workshopPlaybackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get workshopPlaybackSpeed;

  /// No description provided for @workshopCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in'**
  String get workshopCountIn;

  /// No description provided for @workshopLoopSelection.
  ///
  /// In en, this message translates to:
  /// **'Loop selection'**
  String get workshopLoopSelection;

  /// No description provided for @workshopLoopSelectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Repeat the selected range during playback; with no selection, the whole piece plays normally'**
  String get workshopLoopSelectionHelp;

  /// No description provided for @workshopArticulations.
  ///
  /// In en, this message translates to:
  /// **'Articulations & ties'**
  String get workshopArticulations;

  /// No description provided for @workshopOrnament.
  ///
  /// In en, this message translates to:
  /// **'Ornament'**
  String get workshopOrnament;

  /// No description provided for @workshopStaccato.
  ///
  /// In en, this message translates to:
  /// **'Staccato'**
  String get workshopStaccato;

  /// No description provided for @workshopTenuto.
  ///
  /// In en, this message translates to:
  /// **'Tenuto'**
  String get workshopTenuto;

  /// No description provided for @workshopAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get workshopAccent;

  /// No description provided for @workshopMarcato.
  ///
  /// In en, this message translates to:
  /// **'Marcato'**
  String get workshopMarcato;

  /// No description provided for @workshopFermata.
  ///
  /// In en, this message translates to:
  /// **'Fermata'**
  String get workshopFermata;

  /// No description provided for @workshopBarNumbers.
  ///
  /// In en, this message translates to:
  /// **'Bar numbers'**
  String get workshopBarNumbers;

  /// No description provided for @workshopBrowseScore.
  ///
  /// In en, this message translates to:
  /// **'Browse score'**
  String get workshopBrowseScore;

  /// No description provided for @workshopBrowsePart.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get workshopBrowsePart;

  /// No description provided for @workshopSpokenNoteValue.
  ///
  /// In en, this message translates to:
  /// **'{base, select, maxima{maxima note} long{longa note} breve{double whole note} whole{whole note} half{half note} quarter{quarter note} eighth{eighth note} sixteenth{sixteenth note} thirtySecond{thirty-second note} sixtyFourth{sixty-fourth note} oneHundredTwentyEighth{one hundred twenty-eighth note} twoHundredFiftySixth{two hundred fifty-sixth note} fiveHundredTwelfth{five hundred twelfth note} oneThousandTwentyFourth{one thousand twenty-fourth note} other{note}}'**
  String workshopSpokenNoteValue(String base);

  /// No description provided for @workshopSpokenRestValue.
  ///
  /// In en, this message translates to:
  /// **'{base, select, maxima{maxima rest} long{longa rest} breve{double whole rest} whole{whole rest} half{half rest} quarter{quarter rest} eighth{eighth rest} sixteenth{sixteenth rest} thirtySecond{thirty-second rest} sixtyFourth{sixty-fourth rest} oneHundredTwentyEighth{one hundred twenty-eighth rest} twoHundredFiftySixth{two hundred fifty-sixth rest} fiveHundredTwelfth{five hundred twelfth rest} oneThousandTwentyFourth{one thousand twenty-fourth rest} other{rest}}'**
  String workshopSpokenRestValue(String base);

  /// No description provided for @workshopSpokenDots.
  ///
  /// In en, this message translates to:
  /// **'{dots, plural, =1{dotted {value}} other{double-dotted {value}}}'**
  String workshopSpokenDots(int dots, String value);

  /// No description provided for @workshopSpokenPitch.
  ///
  /// In en, this message translates to:
  /// **'{step}{accidental, select, doubleFlat{ double flat} flat{ flat} sharp{ sharp} doubleSharp{ double sharp} halfFlat{ half flat} halfSharp{ half sharp} sesquiFlat{ sesquiflat} sesquiSharp{ sesquisharp} other{}} {octave}'**
  String workshopSpokenPitch(String step, String accidental, int octave);

  /// No description provided for @workshopSpokenNote.
  ///
  /// In en, this message translates to:
  /// **'{pitches} {duration}'**
  String workshopSpokenNote(String pitches, String duration);

  /// No description provided for @workshopSpokenChord.
  ///
  /// In en, this message translates to:
  /// **'{pitches} chord, {duration}'**
  String workshopSpokenChord(String pitches, String duration);

  /// No description provided for @workshopBrowseBar.
  ///
  /// In en, this message translates to:
  /// **'Bar {number}'**
  String workshopBrowseBar(int number);

  /// No description provided for @workshopBrowseVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice {number}'**
  String workshopBrowseVoice(int number);

  /// No description provided for @workshopNoteNames.
  ///
  /// In en, this message translates to:
  /// **'Note names'**
  String get workshopNoteNames;

  /// No description provided for @workshopAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis (colour by harmony)'**
  String get workshopAnalysis;

  /// No description provided for @workshopAnalysisHelp.
  ///
  /// In en, this message translates to:
  /// **'Tint notes by tonic, subdominant, or dominant function and show the detected harmony'**
  String get workshopAnalysisHelp;

  /// No description provided for @workshopInspector.
  ///
  /// In en, this message translates to:
  /// **'Inspector'**
  String get workshopInspector;

  /// No description provided for @workshopInspectorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select a note to see its properties.'**
  String get workshopInspectorEmpty;

  /// No description provided for @workshopStructure.
  ///
  /// In en, this message translates to:
  /// **'Structure'**
  String get workshopStructure;

  /// No description provided for @workshopInsertMode.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get workshopInsertMode;

  /// No description provided for @workshopInsertModeHelp.
  ///
  /// In en, this message translates to:
  /// **'Insert mode places new notes; Select mode lets you select and inspect notes without adding them'**
  String get workshopInsertModeHelp;

  /// No description provided for @workshopSelectMode.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get workshopSelectMode;

  /// No description provided for @workshopStudioMode.
  ///
  /// In en, this message translates to:
  /// **'Studio mode'**
  String get workshopStudioMode;

  /// No description provided for @workshopSplitNotes.
  ///
  /// In en, this message translates to:
  /// **'Split notes across barlines'**
  String get workshopSplitNotes;

  /// No description provided for @workshopScanImage.
  ///
  /// In en, this message translates to:
  /// **'Scan sheet music…'**
  String get workshopScanImage;

  /// No description provided for @workshopScanning.
  ///
  /// In en, this message translates to:
  /// **'Reading the sheet music…'**
  String get workshopScanning;

  /// No description provided for @workshopScanUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that image (or on-device sheet-music scanning isn\'t available here).'**
  String get workshopScanUnavailable;

  /// No description provided for @workshopTranscribe.
  ///
  /// In en, this message translates to:
  /// **'Transcribe a recording…'**
  String get workshopTranscribe;

  /// No description provided for @workshopTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Listening to the recording…'**
  String get workshopTranscribing;

  /// No description provided for @workshopPasteTokens.
  ///
  /// In en, this message translates to:
  /// **'Type or paste music…'**
  String get workshopPasteTokens;

  /// No description provided for @workshopPasteTokensHint.
  ///
  /// In en, this message translates to:
  /// **'ABC (X:1 K:G GABc|d2B2|), note names (c4:q d4 e4:h), LilyPond or scanner tokens'**
  String get workshopPasteTokensHint;

  /// No description provided for @workshopVoiceLimit.
  ///
  /// In en, this message translates to:
  /// **'Voices 3 and 4 stay in their original bars. You can edit voices 1 and 2. Project updates must preserve timing and read-only voices. Save a copy for rhythm changes.'**
  String get workshopVoiceLimit;

  /// No description provided for @workshopProjectTracks.
  ///
  /// In en, this message translates to:
  /// **'Project tracks'**
  String get workshopProjectTracks;

  /// No description provided for @workshopProjectUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update “{name}”'**
  String workshopProjectUpdate(String name);

  /// No description provided for @workshopProjectUpdated.
  ///
  /// In en, this message translates to:
  /// **'Project track updated'**
  String get workshopProjectUpdated;

  /// No description provided for @workshopProjectBlocked.
  ///
  /// In en, this message translates to:
  /// **'The project track is unchanged. Check the timing and markings, or add a separate track to keep your edits.'**
  String get workshopProjectBlocked;

  /// No description provided for @workshopRhythmChanged.
  ///
  /// In en, this message translates to:
  /// **'In {part}, the rhythm differs from the original starting at bar {bar}. Check how voices 3 and 4 line up before exporting.'**
  String workshopRhythmChanged(String part, int bar);

  /// No description provided for @workshopPasteTokensLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get workshopPasteTokensLoad;

  /// No description provided for @workshopAddInstrument.
  ///
  /// In en, this message translates to:
  /// **'Add instrument'**
  String get workshopAddInstrument;

  /// No description provided for @workshopRemoveInstrument.
  ///
  /// In en, this message translates to:
  /// **'Remove this part'**
  String get workshopRemoveInstrument;

  /// No description provided for @workshopPartClef.
  ///
  /// In en, this message translates to:
  /// **'Clef'**
  String get workshopPartClef;

  /// No description provided for @workshopPartTransposition.
  ///
  /// In en, this message translates to:
  /// **'Transposition'**
  String get workshopPartTransposition;

  /// No description provided for @workshopConcertPitch.
  ///
  /// In en, this message translates to:
  /// **'Concert pitch (C)'**
  String get workshopConcertPitch;

  /// No description provided for @workshopBraceBelow.
  ///
  /// In en, this message translates to:
  /// **'Brace with part below'**
  String get workshopBraceBelow;

  /// No description provided for @workshopBreakBarlineBelow.
  ///
  /// In en, this message translates to:
  /// **'Break barline below'**
  String get workshopBreakBarlineBelow;

  /// No description provided for @workshopTuplet.
  ///
  /// In en, this message translates to:
  /// **'Triplet (3 in the time of 2)'**
  String get workshopTuplet;

  /// No description provided for @workshopTie.
  ///
  /// In en, this message translates to:
  /// **'Tie'**
  String get workshopTie;

  /// No description provided for @workshopDynamics.
  ///
  /// In en, this message translates to:
  /// **'Dynamics'**
  String get workshopDynamics;

  /// No description provided for @workshopDynamicNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get workshopDynamicNone;

  /// No description provided for @workshopChord.
  ///
  /// In en, this message translates to:
  /// **'Chord: stack any number of notes'**
  String get workshopChord;

  /// No description provided for @workshopSlur.
  ///
  /// In en, this message translates to:
  /// **'Slur (phrase the selected notes)'**
  String get workshopSlur;

  /// No description provided for @workshopCrescendo.
  ///
  /// In en, this message translates to:
  /// **'Crescendo (getting louder)'**
  String get workshopCrescendo;

  /// No description provided for @workshopDiminuendo.
  ///
  /// In en, this message translates to:
  /// **'Diminuendo (getting softer)'**
  String get workshopDiminuendo;

  /// No description provided for @workshopPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup (upbeat)'**
  String get workshopPickup;

  /// No description provided for @workshopPickupNone.
  ///
  /// In en, this message translates to:
  /// **'No pickup'**
  String get workshopPickupNone;

  /// No description provided for @workshopLyric.
  ///
  /// In en, this message translates to:
  /// **'Lyric'**
  String get workshopLyric;

  /// No description provided for @workshopLyricHint.
  ///
  /// In en, this message translates to:
  /// **'Syllable…'**
  String get workshopLyricHint;

  /// No description provided for @workshopLyricVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get workshopLyricVerse;

  /// No description provided for @workshopShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get workshopShortcuts;

  /// No description provided for @workshopHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get workshopHelpTitle;

  /// No description provided for @workshopHelpControls.
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get workshopHelpControls;

  /// No description provided for @workshopHelpModes.
  ///
  /// In en, this message translates to:
  /// **'Insert adds notes as you tap the staff or piano; Select lets you pick notes to edit, slur, or delete.'**
  String get workshopHelpModes;

  /// No description provided for @workshopHelpVoices.
  ///
  /// In en, this message translates to:
  /// **'V1 and V2 are two independent voices on one staff (V1 stems up, V2 down). Pick which voice your input writes to.'**
  String get workshopHelpVoices;

  /// No description provided for @workshopHelpOctave.
  ///
  /// In en, this message translates to:
  /// **'Octave: Option/Alt + letter places that note an octave higher; add Shift for an octave lower. Option/Alt + ↑/↓ moves the entry octave — the 8va −/+ buttons do the same on touch, and tapping their readout resets it. To move an existing note instead, select it and use ↑/↓ (semitone) or Ctrl/⌘+↑/↓ (octave).'**
  String get workshopHelpOctave;

  /// No description provided for @workshopHelpChord.
  ///
  /// In en, this message translates to:
  /// **'Chord: hold Shift and type a letter to add that note above the selected chord (MuseScore/Sibelius), or press Q to keep stacking plain letters at the same position (Dorico). On a touch screen, tap the chord (layers) button. The 8va control sets the added note\'s octave.'**
  String get workshopHelpChord;

  /// No description provided for @workshopHelpButton.
  ///
  /// In en, this message translates to:
  /// **'Help: note entry, octaves, chords'**
  String get workshopHelpButton;

  /// No description provided for @workshopChordToggle.
  ///
  /// In en, this message translates to:
  /// **'Chord mode on / off'**
  String get workshopChordToggle;

  /// No description provided for @workshopHelpMarquee.
  ///
  /// In en, this message translates to:
  /// **'Marquee: drag a box across the staff to select every note inside it.'**
  String get workshopHelpMarquee;

  /// No description provided for @workshopHelpLoopSel.
  ///
  /// In en, this message translates to:
  /// **'Loop selection: with notes selected, playback repeats just that range so you can rehearse it.'**
  String get workshopHelpLoopSel;

  /// No description provided for @workshopHelpAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis colours each note by its harmonic function (home / away / tension) and names the detected key.'**
  String get workshopHelpAnalysis;

  /// No description provided for @workshopHelpDetails.
  ///
  /// In en, this message translates to:
  /// **'Score details set the title, composer and lyricist — they travel into PDF and MusicXML exports.'**
  String get workshopHelpDetails;

  /// No description provided for @workshopShortcutPlaceNote.
  ///
  /// In en, this message translates to:
  /// **'Place a note (its pitch)'**
  String get workshopShortcutPlaceNote;

  /// No description provided for @workshopShortcutAddToChord.
  ///
  /// In en, this message translates to:
  /// **'Add a note to the chord'**
  String get workshopShortcutAddToChord;

  /// No description provided for @workshopShortcutPlaceOctaveUp.
  ///
  /// In en, this message translates to:
  /// **'Place the note an octave higher'**
  String get workshopShortcutPlaceOctaveUp;

  /// No description provided for @workshopShortcutPlaceOctaveDown.
  ///
  /// In en, this message translates to:
  /// **'Place the note an octave lower'**
  String get workshopShortcutPlaceOctaveDown;

  /// No description provided for @workshopShortcutEntryOctave.
  ///
  /// In en, this message translates to:
  /// **'Move the note-entry octave'**
  String get workshopShortcutEntryOctave;

  /// No description provided for @workshopShortcutOctave.
  ///
  /// In en, this message translates to:
  /// **'Move pitch an octave up / down'**
  String get workshopShortcutOctave;

  /// No description provided for @workshopOctaveUp.
  ///
  /// In en, this message translates to:
  /// **'Place notes an octave higher'**
  String get workshopOctaveUp;

  /// No description provided for @workshopOctaveDown.
  ///
  /// In en, this message translates to:
  /// **'Place notes an octave lower'**
  String get workshopOctaveDown;

  /// No description provided for @workshopOctaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Note-entry octave (tap to reset)'**
  String get workshopOctaveLabel;

  /// No description provided for @workshopShortcutNoteValue.
  ///
  /// In en, this message translates to:
  /// **'Note value (whole … sixteenth)'**
  String get workshopShortcutNoteValue;

  /// No description provided for @workshopShortcutSelect.
  ///
  /// In en, this message translates to:
  /// **'Select previous / next'**
  String get workshopShortcutSelect;

  /// No description provided for @workshopShortcutTranspose.
  ///
  /// In en, this message translates to:
  /// **'Move pitch up / down'**
  String get workshopShortcutTranspose;

  /// No description provided for @workshopShortcutUndoRedo.
  ///
  /// In en, this message translates to:
  /// **'Undo / redo'**
  String get workshopShortcutUndoRedo;

  /// No description provided for @workshopShortcutCopyPaste.
  ///
  /// In en, this message translates to:
  /// **'Copy / cut / paste'**
  String get workshopShortcutCopyPaste;

  /// No description provided for @workshopExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the workshop?'**
  String get workshopExitTitle;

  /// No description provided for @workshopExitMessage.
  ///
  /// In en, this message translates to:
  /// **'Your score has unsaved changes.'**
  String get workshopExitMessage;

  /// No description provided for @workshopKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get workshopKeepEditing;

  /// No description provided for @workshopDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get workshopDiscard;

  /// No description provided for @instrumentLabel.
  ///
  /// In en, this message translates to:
  /// **'Instrument sound'**
  String get instrumentLabel;

  /// No description provided for @instrumentPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get instrumentPiano;

  /// No description provided for @instrumentCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get instrumentCello;

  /// No description provided for @instrumentFlute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get instrumentFlute;

  /// No description provided for @instrumentMusicBox.
  ///
  /// In en, this message translates to:
  /// **'Music box'**
  String get instrumentMusicBox;

  /// No description provided for @voicePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Instrument sound'**
  String get voicePickerTitle;

  /// No description provided for @voiceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search voices'**
  String get voiceSearchHint;

  /// No description provided for @voiceCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get voiceCatAll;

  /// No description provided for @voiceCatTonal.
  ///
  /// In en, this message translates to:
  /// **'Tonal'**
  String get voiceCatTonal;

  /// No description provided for @voiceCatChiptune.
  ///
  /// In en, this message translates to:
  /// **'Chiptune'**
  String get voiceCatChiptune;

  /// No description provided for @voiceCatPlucked.
  ///
  /// In en, this message translates to:
  /// **'Plucked'**
  String get voiceCatPlucked;

  /// No description provided for @voicePreview.
  ///
  /// In en, this message translates to:
  /// **'Tap to hear · long-press to choose'**
  String get voicePreview;

  /// No description provided for @voiceChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose {name}'**
  String voiceChoose(String name);

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load this voice. Check that its samples are still installed.'**
  String get voiceUnavailable;

  /// No description provided for @voicePluck.
  ///
  /// In en, this message translates to:
  /// **'Pluck'**
  String get voicePluck;

  /// No description provided for @voiceHarp.
  ///
  /// In en, this message translates to:
  /// **'Harp'**
  String get voiceHarp;

  /// No description provided for @voicePluckBass.
  ///
  /// In en, this message translates to:
  /// **'Plucked bass'**
  String get voicePluckBass;

  /// No description provided for @voiceEPiano.
  ///
  /// In en, this message translates to:
  /// **'Electric piano'**
  String get voiceEPiano;

  /// No description provided for @voiceFmBell.
  ///
  /// In en, this message translates to:
  /// **'FM bell'**
  String get voiceFmBell;

  /// No description provided for @voiceFmBass.
  ///
  /// In en, this message translates to:
  /// **'FM bass'**
  String get voiceFmBass;

  /// No description provided for @voicePad.
  ///
  /// In en, this message translates to:
  /// **'Pad'**
  String get voicePad;

  /// No description provided for @voiceLead.
  ///
  /// In en, this message translates to:
  /// **'Lead'**
  String get voiceLead;

  /// No description provided for @voiceSynthBass.
  ///
  /// In en, this message translates to:
  /// **'Synth bass'**
  String get voiceSynthBass;

  /// No description provided for @noteNamingLabel.
  ///
  /// In en, this message translates to:
  /// **'Note names'**
  String get noteNamingLabel;

  /// No description provided for @noteNamingAuto.
  ///
  /// In en, this message translates to:
  /// **'Follow language'**
  String get noteNamingAuto;

  /// No description provided for @noteNamingGerman.
  ///
  /// In en, this message translates to:
  /// **'German (C D E F G A H)'**
  String get noteNamingGerman;

  /// No description provided for @noteNamingEnglish.
  ///
  /// In en, this message translates to:
  /// **'English (C D E F G A B)'**
  String get noteNamingEnglish;

  /// No description provided for @noteNamingSolfege.
  ///
  /// In en, this message translates to:
  /// **'Solfège (Do Re Mi Fa Sol La Si)'**
  String get noteNamingSolfege;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1-day streak} other{{count}-day streak}}'**
  String streakDays(int count);

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Learning statistics'**
  String get statsTitle;

  /// No description provided for @statsTracked.
  ///
  /// In en, this message translates to:
  /// **'Tracked items'**
  String get statsTracked;

  /// No description provided for @statsLearning.
  ///
  /// In en, this message translates to:
  /// **'Still learning'**
  String get statsLearning;

  /// No description provided for @gameNoteValueQuiz.
  ///
  /// In en, this message translates to:
  /// **'Symbol Quiz'**
  String get gameNoteValueQuiz;

  /// No description provided for @gameNoteValueQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which note or rest is this?'**
  String get gameNoteValueQuizSubtitle;

  /// No description provided for @gameDurationDuel.
  ///
  /// In en, this message translates to:
  /// **'Duration Duel'**
  String get gameDurationDuel;

  /// No description provided for @gameDurationDuelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the symbol that lasts longer'**
  String get gameDurationDuelSubtitle;

  /// No description provided for @whichLastsLonger.
  ///
  /// In en, this message translates to:
  /// **'Which one lasts longer?'**
  String get whichLastsLonger;

  /// No description provided for @gameTempoDuel.
  ///
  /// In en, this message translates to:
  /// **'Faster or Slower?'**
  String get gameTempoDuel;

  /// No description provided for @gameTempoDuelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read two tempo words and tap the faster one'**
  String get gameTempoDuelSubtitle;

  /// No description provided for @whichIsFaster.
  ///
  /// In en, this message translates to:
  /// **'Which tempo is faster?'**
  String get whichIsFaster;

  /// No description provided for @gameDynamicsDuel.
  ///
  /// In en, this message translates to:
  /// **'Louder or Softer?'**
  String get gameDynamicsDuel;

  /// No description provided for @gameDynamicsDuelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read two dynamic marks and tap the louder one'**
  String get gameDynamicsDuelSubtitle;

  /// No description provided for @whichIsLouder.
  ///
  /// In en, this message translates to:
  /// **'Which mark is louder?'**
  String get whichIsLouder;

  /// No description provided for @gameNoteReadingTreble.
  ///
  /// In en, this message translates to:
  /// **'Treble Clef'**
  String get gameNoteReadingTreble;

  /// No description provided for @gameNoteReadingBass.
  ///
  /// In en, this message translates to:
  /// **'Bass Clef'**
  String get gameNoteReadingBass;

  /// No description provided for @gameNoteReadingTenor.
  ///
  /// In en, this message translates to:
  /// **'Tenor Clef'**
  String get gameNoteReadingTenor;

  /// No description provided for @gameNoteReadingAlto.
  ///
  /// In en, this message translates to:
  /// **'Alto Clef'**
  String get gameNoteReadingAlto;

  /// No description provided for @gameNoteReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the note on the staff'**
  String get gameNoteReadingSubtitle;

  /// No description provided for @gamePitchSort.
  ///
  /// In en, this message translates to:
  /// **'High or Low?'**
  String get gamePitchSort;

  /// No description provided for @gamePitchSortBass.
  ///
  /// In en, this message translates to:
  /// **'High or Low? (bass)'**
  String get gamePitchSortBass;

  /// No description provided for @gamePitchSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drag each note into the high or low basket'**
  String get gamePitchSortSubtitle;

  /// No description provided for @pitchSortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Is each note high or low? Drop it in the right basket!'**
  String get pitchSortPrompt;

  /// No description provided for @pitchHighLabel.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get pitchHighLabel;

  /// No description provided for @pitchLowLabel.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get pitchLowLabel;

  /// No description provided for @gameAccidentalSort.
  ///
  /// In en, this message translates to:
  /// **'Sharp or Flat?'**
  String get gameAccidentalSort;

  /// No description provided for @gameAccidentalSortBass.
  ///
  /// In en, this message translates to:
  /// **'Sharp or Flat? (bass)'**
  String get gameAccidentalSortBass;

  /// No description provided for @gameAccidentalSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drag each note into the sharp or flat basket'**
  String get gameAccidentalSortSubtitle;

  /// No description provided for @accidentalSortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Does the note have a sharp or a flat? Drop it in the right basket!'**
  String get accidentalSortPrompt;

  /// No description provided for @accidentalSharpLabel.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get accidentalSharpLabel;

  /// No description provided for @accidentalFlatLabel.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get accidentalFlatLabel;

  /// No description provided for @accidentalNaturalLabel.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get accidentalNaturalLabel;

  /// No description provided for @gameDirectionEar.
  ///
  /// In en, this message translates to:
  /// **'Higher or Lower?'**
  String get gameDirectionEar;

  /// No description provided for @gameDirectionEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen: does the second note go up or down?'**
  String get gameDirectionEarSubtitle;

  /// No description provided for @directionEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'Two notes play. Is the second one higher or lower?'**
  String get directionEarPrompt;

  /// No description provided for @directionUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Higher'**
  String get directionUpLabel;

  /// No description provided for @directionDownLabel.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get directionDownLabel;

  /// No description provided for @gameCrescendoEar.
  ///
  /// In en, this message translates to:
  /// **'Getting Louder or Softer?'**
  String get gameCrescendoEar;

  /// No description provided for @gameCrescendoEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen: does the pulse grow louder or fade away?'**
  String get gameCrescendoEarSubtitle;

  /// No description provided for @crescendoEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'A beat plays. Does it get louder or softer?'**
  String get crescendoEarPrompt;

  /// No description provided for @crescendoLouderLabel.
  ///
  /// In en, this message translates to:
  /// **'Getting louder'**
  String get crescendoLouderLabel;

  /// No description provided for @crescendoSofterLabel.
  ///
  /// In en, this message translates to:
  /// **'Getting softer'**
  String get crescendoSofterLabel;

  /// No description provided for @gameCrescendoRead.
  ///
  /// In en, this message translates to:
  /// **'Crescendo or Diminuendo?'**
  String get gameCrescendoRead;

  /// No description provided for @gameCrescendoReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the hairpin: does the music grow or fade?'**
  String get gameCrescendoReadSubtitle;

  /// No description provided for @crescendoReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Look at the wedge under the notes. Does it get louder or softer?'**
  String get crescendoReadPrompt;

  /// No description provided for @gameTempoChangeEar.
  ///
  /// In en, this message translates to:
  /// **'Speeding Up or Slowing Down?'**
  String get gameTempoChangeEar;

  /// No description provided for @gameTempoChangeEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen: do the beats get closer or further apart?'**
  String get gameTempoChangeEarSubtitle;

  /// No description provided for @tempoChangeEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'A beat plays. Does it speed up or slow down?'**
  String get tempoChangeEarPrompt;

  /// No description provided for @tempoFasterLabel.
  ///
  /// In en, this message translates to:
  /// **'Speeding up'**
  String get tempoFasterLabel;

  /// No description provided for @tempoSlowerLabel.
  ///
  /// In en, this message translates to:
  /// **'Slowing down'**
  String get tempoSlowerLabel;

  /// No description provided for @gameArticulationEar.
  ///
  /// In en, this message translates to:
  /// **'Smooth or Short?'**
  String get gameArticulationEar;

  /// No description provided for @gameArticulationEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen: are the notes connected or bouncy?'**
  String get gameArticulationEarSubtitle;

  /// No description provided for @articulationEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'A tune plays. Is it smooth or short and detached?'**
  String get articulationEarPrompt;

  /// No description provided for @articulationSmoothLabel.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get articulationSmoothLabel;

  /// No description provided for @articulationShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get articulationShortLabel;

  /// No description provided for @primerCrescendoExplain.
  ///
  /// In en, this message translates to:
  /// **'Music can grow louder (a crescendo) or fade away softer (a diminuendo). Listen — this note gets louder, then softer.'**
  String get primerCrescendoExplain;

  /// No description provided for @primerCrescendoTry.
  ///
  /// In en, this message translates to:
  /// **'Listen. Is this getting louder or softer?'**
  String get primerCrescendoTry;

  /// No description provided for @primerTempoExplain.
  ///
  /// In en, this message translates to:
  /// **'Music can speed up (accelerando) or slow down (ritardando). Listen — the beats get closer, then further apart.'**
  String get primerTempoExplain;

  /// No description provided for @primerTempoTry.
  ///
  /// In en, this message translates to:
  /// **'Listen. Is this speeding up or slowing down?'**
  String get primerTempoTry;

  /// No description provided for @primerArticulationExplain.
  ///
  /// In en, this message translates to:
  /// **'Notes can be smooth and connected (legato) or short and detached (staccato). Listen — smooth first, then short.'**
  String get primerArticulationExplain;

  /// No description provided for @primerArticulationTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: dots over the notes mean…?'**
  String get primerArticulationTry;

  /// No description provided for @gameStepSkip.
  ///
  /// In en, this message translates to:
  /// **'Step or Skip?'**
  String get gameStepSkip;

  /// No description provided for @gameStepSkipBass.
  ///
  /// In en, this message translates to:
  /// **'Step or Skip? (bass)'**
  String get gameStepSkipBass;

  /// No description provided for @gameStepSkipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Do the two notes step to a neighbour or skip a gap?'**
  String get gameStepSkipSubtitle;

  /// No description provided for @stepSkipPrompt.
  ///
  /// In en, this message translates to:
  /// **'Does the second note step next door, or skip over a gap?'**
  String get stepSkipPrompt;

  /// No description provided for @stepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get stepLabel;

  /// No description provided for @skipLabel.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipLabel;

  /// No description provided for @leapLabel.
  ///
  /// In en, this message translates to:
  /// **'Leap'**
  String get leapLabel;

  /// No description provided for @gameArticulation.
  ///
  /// In en, this message translates to:
  /// **'Read the Mark'**
  String get gameArticulation;

  /// No description provided for @gameArticulationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match the articulation mark on the note to its name'**
  String get gameArticulationSubtitle;

  /// No description provided for @articulationPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which mark is on the note?'**
  String get articulationPrompt;

  /// No description provided for @articulationStaccato.
  ///
  /// In en, this message translates to:
  /// **'Staccato'**
  String get articulationStaccato;

  /// No description provided for @articulationTenuto.
  ///
  /// In en, this message translates to:
  /// **'Tenuto'**
  String get articulationTenuto;

  /// No description provided for @articulationAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get articulationAccent;

  /// No description provided for @articulationMarcato.
  ///
  /// In en, this message translates to:
  /// **'Marcato'**
  String get articulationMarcato;

  /// No description provided for @gameTieSlur.
  ///
  /// In en, this message translates to:
  /// **'Tie or Slur?'**
  String get gameTieSlur;

  /// No description provided for @gameTieSlurSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Same pitch = a tie; different pitches = a slur'**
  String get gameTieSlurSubtitle;

  /// No description provided for @tieSlurPrompt.
  ///
  /// In en, this message translates to:
  /// **'Is the curve a tie or a slur?'**
  String get tieSlurPrompt;

  /// No description provided for @tieLabel.
  ///
  /// In en, this message translates to:
  /// **'Tie'**
  String get tieLabel;

  /// No description provided for @slurLabel.
  ///
  /// In en, this message translates to:
  /// **'Slur'**
  String get slurLabel;

  /// No description provided for @gameEnharmonic.
  ///
  /// In en, this message translates to:
  /// **'Enharmonic Twins'**
  String get gameEnharmonic;

  /// No description provided for @gameEnharmonicSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Same sound spelled two ways, or different notes?'**
  String get gameEnharmonicSubtitle;

  /// No description provided for @enharmonicPrompt.
  ///
  /// In en, this message translates to:
  /// **'Do these two notes sound the same?'**
  String get enharmonicPrompt;

  /// No description provided for @enharmonicSame.
  ///
  /// In en, this message translates to:
  /// **'Same sound'**
  String get enharmonicSame;

  /// No description provided for @enharmonicDifferent.
  ///
  /// In en, this message translates to:
  /// **'Different'**
  String get enharmonicDifferent;

  /// No description provided for @gameBeamFlag.
  ///
  /// In en, this message translates to:
  /// **'Beam or Flag?'**
  String get gameBeamFlag;

  /// No description provided for @gameBeamFlagSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Eighths joined by a beam, or each with its own flag?'**
  String get gameBeamFlagSubtitle;

  /// No description provided for @beamFlagPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are the eighth notes beamed or flagged?'**
  String get beamFlagPrompt;

  /// No description provided for @beamLabel.
  ///
  /// In en, this message translates to:
  /// **'Beam'**
  String get beamLabel;

  /// No description provided for @flagLabel.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get flagLabel;

  /// No description provided for @gameSpotUpbeat.
  ///
  /// In en, this message translates to:
  /// **'Spot the Upbeat'**
  String get gameSpotUpbeat;

  /// No description provided for @gameSpotUpbeatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Does the tune start on the beat, or with a pickup?'**
  String get gameSpotUpbeatSubtitle;

  /// No description provided for @spotUpbeatPrompt.
  ///
  /// In en, this message translates to:
  /// **'Where does the melody begin?'**
  String get spotUpbeatPrompt;

  /// No description provided for @spotUpbeatUpbeat.
  ///
  /// In en, this message translates to:
  /// **'Upbeat'**
  String get spotUpbeatUpbeat;

  /// No description provided for @spotUpbeatOnBeat.
  ///
  /// In en, this message translates to:
  /// **'On the beat'**
  String get spotUpbeatOnBeat;

  /// No description provided for @gameWhichClef.
  ///
  /// In en, this message translates to:
  /// **'Which Clef?'**
  String get gameWhichClef;

  /// No description provided for @gameWhichClefSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Is it the treble clef or the bass clef? (Alto & tenor at 2★.)'**
  String get gameWhichClefSubtitle;

  /// No description provided for @whichClefPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which clef is this?'**
  String get whichClefPrompt;

  /// No description provided for @trebleClefLabel.
  ///
  /// In en, this message translates to:
  /// **'Treble'**
  String get trebleClefLabel;

  /// No description provided for @bassClefLabel.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get bassClefLabel;

  /// No description provided for @altoClefLabel.
  ///
  /// In en, this message translates to:
  /// **'Alto'**
  String get altoClefLabel;

  /// No description provided for @tenorClefLabel.
  ///
  /// In en, this message translates to:
  /// **'Tenor'**
  String get tenorClefLabel;

  /// No description provided for @gameWholeHalf.
  ///
  /// In en, this message translates to:
  /// **'Whole or Half Step?'**
  String get gameWholeHalf;

  /// No description provided for @gameWholeHalfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two neighbour notes — a whole step (tone) or a half step (semitone)?'**
  String get gameWholeHalfSubtitle;

  /// No description provided for @wholeHalfPrompt.
  ///
  /// In en, this message translates to:
  /// **'Is the gap a whole step or a half step?'**
  String get wholeHalfPrompt;

  /// No description provided for @wholeStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Whole step'**
  String get wholeStepLabel;

  /// No description provided for @halfStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Half step'**
  String get halfStepLabel;

  /// No description provided for @gameSameDiff.
  ///
  /// In en, this message translates to:
  /// **'Same or Different?'**
  String get gameSameDiff;

  /// No description provided for @gameSameDiffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two notes play — are they the same pitch or different?'**
  String get gameSameDiffSubtitle;

  /// No description provided for @sameDiffPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are the two notes the same, or different?'**
  String get sameDiffPrompt;

  /// No description provided for @sameLabel.
  ///
  /// In en, this message translates to:
  /// **'Same'**
  String get sameLabel;

  /// No description provided for @differentLabel.
  ///
  /// In en, this message translates to:
  /// **'Different'**
  String get differentLabel;

  /// No description provided for @gameDottedSort.
  ///
  /// In en, this message translates to:
  /// **'Dotted or Not?'**
  String get gameDottedSort;

  /// No description provided for @gameDottedSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sort the notes — does it carry a dot (half again as long)?'**
  String get gameDottedSortSubtitle;

  /// No description provided for @dottedSortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Drag each note: does it have a dot?'**
  String get dottedSortPrompt;

  /// No description provided for @dottedLabel.
  ///
  /// In en, this message translates to:
  /// **'Dotted'**
  String get dottedLabel;

  /// No description provided for @plainLabel.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get plainLabel;

  /// No description provided for @gameRunDirection.
  ///
  /// In en, this message translates to:
  /// **'Ascending or Descending?'**
  String get gameRunDirection;

  /// No description provided for @gameRunDirectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A little run of notes plays — does it climb up or step down?'**
  String get gameRunDirectionSubtitle;

  /// No description provided for @runDirectionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Does the run go up or down?'**
  String get runDirectionPrompt;

  /// No description provided for @gameCountNotes.
  ///
  /// In en, this message translates to:
  /// **'Count the Notes'**
  String get gameCountNotes;

  /// No description provided for @gameCountNotesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen closely — how many notes did you hear?'**
  String get gameCountNotesSubtitle;

  /// No description provided for @countNotesPrompt.
  ///
  /// In en, this message translates to:
  /// **'How many notes did you hear?'**
  String get countNotesPrompt;

  /// No description provided for @ascendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get ascendingLabel;

  /// No description provided for @descendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get descendingLabel;

  /// No description provided for @moduleGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar Corner'**
  String get moduleGuitar;

  /// No description provided for @moduleGuitarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read tab and learn the strings'**
  String get moduleGuitarSubtitle;

  /// No description provided for @gameGuitarStringQuiz.
  ///
  /// In en, this message translates to:
  /// **'Open Strings'**
  String get gameGuitarStringQuiz;

  /// No description provided for @gameGuitarStringQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the open string (E A D G B E)'**
  String get gameGuitarStringQuizSubtitle;

  /// No description provided for @guitarStringPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which note is this open string?'**
  String get guitarStringPrompt;

  /// No description provided for @gameGuitarTabRead.
  ///
  /// In en, this message translates to:
  /// **'Read the Tab'**
  String get gameGuitarTabRead;

  /// No description provided for @gameGuitarTabReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What note does this fret play?'**
  String get gameGuitarTabReadSubtitle;

  /// No description provided for @gameFretboardFind.
  ///
  /// In en, this message translates to:
  /// **'Find the Note'**
  String get gameFretboardFind;

  /// No description provided for @gameFretboardFindSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap where the note is on the fretboard'**
  String get gameFretboardFindSubtitle;

  /// No description provided for @gameCapoMatch.
  ///
  /// In en, this message translates to:
  /// **'Capo Match'**
  String get gameCapoMatch;

  /// No description provided for @gameCapoMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'With a capo, what does the shape sound like?'**
  String get gameCapoMatchSubtitle;

  /// No description provided for @gamePowerChord.
  ///
  /// In en, this message translates to:
  /// **'Power Chords'**
  String get gamePowerChord;

  /// No description provided for @gamePowerChordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the two-note rock chord (root + fifth)'**
  String get gamePowerChordSubtitle;

  /// No description provided for @powerChordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which power chord is this? (R = root, 5 = fifth)'**
  String get powerChordPrompt;

  /// No description provided for @primerFretboardTitle.
  ///
  /// In en, this message translates to:
  /// **'One note, many places'**
  String get primerFretboardTitle;

  /// No description provided for @primerFretboardSame.
  ///
  /// In en, this message translates to:
  /// **'The same note lives in several spots on the fretboard — different strings, different frets.'**
  String get primerFretboardSame;

  /// No description provided for @primerFretboardAny.
  ///
  /// In en, this message translates to:
  /// **'So when you look for a note, tapping ANY of its spots is right!'**
  String get primerFretboardAny;

  /// No description provided for @primerCapoTitle.
  ///
  /// In en, this message translates to:
  /// **'What a capo does'**
  String get primerCapoTitle;

  /// No description provided for @primerCapoClamp.
  ///
  /// In en, this message translates to:
  /// **'A capo clamps all the strings up a fret — like a new nut higher up the neck.'**
  String get primerCapoClamp;

  /// No description provided for @primerCapoShape.
  ///
  /// In en, this message translates to:
  /// **'So a shape you know, like C…'**
  String get primerCapoShape;

  /// No description provided for @primerCapoSounds.
  ///
  /// In en, this message translates to:
  /// **'…sounds HIGHER. With the capo on the 2nd fret, that C shape rings out as a D.'**
  String get primerCapoSounds;

  /// No description provided for @capoMatchPrompt.
  ///
  /// In en, this message translates to:
  /// **'With the capo on, what does this shape sound like?'**
  String get capoMatchPrompt;

  /// No description provided for @capoMatchShapeLabel.
  ///
  /// In en, this message translates to:
  /// **'chord shape'**
  String get capoMatchShapeLabel;

  /// No description provided for @capoMatchCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo {fret}'**
  String capoMatchCapo(int fret);

  /// No description provided for @fretboardFindPrompt.
  ///
  /// In en, this message translates to:
  /// **'Find {note} on the fretboard'**
  String fretboardFindPrompt(String note);

  /// No description provided for @guitarTabReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which note is this?'**
  String get guitarTabReadPrompt;

  /// No description provided for @moduleCello.
  ///
  /// In en, this message translates to:
  /// **'Cello Corner'**
  String get moduleCello;

  /// No description provided for @moduleCelloSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Strings, fingers and clefs for young cellists'**
  String get moduleCelloSubtitle;

  /// No description provided for @gameCelloStringQuiz.
  ///
  /// In en, this message translates to:
  /// **'Which String?'**
  String get gameCelloStringQuiz;

  /// No description provided for @gameCelloStringQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the right cello string'**
  String get gameCelloStringQuizSubtitle;

  /// No description provided for @celloStringPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which open string is this?'**
  String get celloStringPrompt;

  /// No description provided for @gameCelloFingerQuiz.
  ///
  /// In en, this message translates to:
  /// **'Finger Quiz'**
  String get gameCelloFingerQuiz;

  /// No description provided for @gameCelloFingerQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'First position: which finger?'**
  String get gameCelloFingerQuizSubtitle;

  /// No description provided for @moduleComposition.
  ///
  /// In en, this message translates to:
  /// **'Composing'**
  String get moduleComposition;

  /// No description provided for @moduleCompositionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Endings, phrases — and your own melodies'**
  String get moduleCompositionSubtitle;

  /// No description provided for @gameEndingDetective.
  ///
  /// In en, this message translates to:
  /// **'Ending Detective'**
  String get gameEndingDetective;

  /// No description provided for @gameEndingDetectiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Does the melody sound finished?'**
  String get gameEndingDetectiveSubtitle;

  /// No description provided for @endingDetectivePrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Does this melody sound finished?'**
  String get endingDetectivePrompt;

  /// No description provided for @soundsFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished!'**
  String get soundsFinished;

  /// No description provided for @soundsOpen.
  ///
  /// In en, this message translates to:
  /// **'Not yet...'**
  String get soundsOpen;

  /// No description provided for @gameQuestionAnswer.
  ///
  /// In en, this message translates to:
  /// **'Question & Answer'**
  String get gameQuestionAnswer;

  /// No description provided for @gameQuestionAnswerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the answer phrase that fits'**
  String get gameQuestionAnswerSubtitle;

  /// No description provided for @questionAnswerPrompt.
  ///
  /// In en, this message translates to:
  /// **'The melody asks a question — which answer finishes it?'**
  String get questionAnswerPrompt;

  /// No description provided for @gameMyMelody.
  ///
  /// In en, this message translates to:
  /// **'My Melody'**
  String get gameMyMelody;

  /// No description provided for @gameMyMelodySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compose and play your own tune'**
  String get gameMyMelodySubtitle;

  /// No description provided for @gameGridComposer.
  ///
  /// In en, this message translates to:
  /// **'Colour Melody'**
  String get gameGridComposer;

  /// No description provided for @gameGridComposerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap colours to build a tune — no reading needed'**
  String get gameGridComposerSubtitle;

  /// No description provided for @gridComposerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the colours to make a tune!'**
  String get gridComposerPrompt;

  /// No description provided for @gameMelodyDoodle.
  ///
  /// In en, this message translates to:
  /// **'Melody doodle'**
  String get gameMelodyDoodle;

  /// No description provided for @gameMelodyDoodleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Draw a line and hear it as a tune'**
  String get gameMelodyDoodleSubtitle;

  /// No description provided for @melodyDoodlePrompt.
  ///
  /// In en, this message translates to:
  /// **'Drag a line across the box — higher is higher!'**
  String get melodyDoodlePrompt;

  /// No description provided for @gridComposerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get gridComposerPlay;

  /// No description provided for @gridComposerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get gridComposerClear;

  /// No description provided for @gameLoopMixer.
  ///
  /// In en, this message translates to:
  /// **'Loop Mixer'**
  String get gameLoopMixer;

  /// No description provided for @gameLoopMixerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Layer looping grooves — you are the band'**
  String get gameLoopMixerSubtitle;

  /// No description provided for @loopArrangementRecord.
  ///
  /// In en, this message translates to:
  /// **'Record arrangement'**
  String get loopArrangementRecord;

  /// No description provided for @loopArrangementStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording arrangement'**
  String get loopArrangementStop;

  /// No description provided for @loopArrangementSend.
  ///
  /// In en, this message translates to:
  /// **'Send arrangement to the Audio Editor'**
  String get loopArrangementSend;

  /// No description provided for @loopArrangementLoops.
  ///
  /// In en, this message translates to:
  /// **'Arrangement loops'**
  String get loopArrangementLoops;

  /// No description provided for @loopArrangementHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a loop to play its source in Loop Studio. Trims and mix effects stay in the Audio Editor.'**
  String get loopArrangementHint;

  /// No description provided for @loopArrangementEmpty.
  ///
  /// In en, this message translates to:
  /// **'Send a loop or a recorded arrangement to the Audio Editor to see its loops here.'**
  String get loopArrangementEmpty;

  /// No description provided for @loopArrangementReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace with current loop'**
  String get loopArrangementReplace;

  /// No description provided for @loopArrangementConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace this clip’s music with your current loop? Its start time and mix settings will stay the same.'**
  String get loopArrangementConfirm;

  /// No description provided for @loopArrangementChanged.
  ///
  /// In en, this message translates to:
  /// **'This clip changed. Select it again.'**
  String get loopArrangementChanged;

  /// No description provided for @loopArrangementUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo Audio Editor edit'**
  String get loopArrangementUndo;

  /// No description provided for @loopArrangementRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo Audio Editor edit'**
  String get loopArrangementRedo;

  /// No description provided for @loopSectionHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a section to open it in the Audio Editor. Hold and drag to reorder.'**
  String get loopSectionHint;

  /// No description provided for @loopSectionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open section {section} in the Audio Editor'**
  String loopSectionOpen(String section);

  /// No description provided for @loopSectionAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the song as a new track?'**
  String get loopSectionAddTitle;

  /// No description provided for @loopSectionAddBody.
  ///
  /// In en, this message translates to:
  /// **'No track matches this section order, timing and mix. Add the entire song as loop clips and mark the selected section? Existing tracks will stay unchanged.'**
  String get loopSectionAddBody;

  /// No description provided for @loopSectionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add track and open'**
  String get loopSectionAdd;

  /// No description provided for @loopSectionAudio.
  ///
  /// In en, this message translates to:
  /// **'Loop clips can’t carry audio layers. Export the arrangement as audio to keep those layers.'**
  String get loopSectionAudio;

  /// No description provided for @loopArrangementTrack.
  ///
  /// In en, this message translates to:
  /// **'Loop Studio arrangement'**
  String get loopArrangementTrack;

  /// No description provided for @loopArrangementLength.
  ///
  /// In en, this message translates to:
  /// **'{passes,plural, =1{1 loop recorded} other{{passes} loops recorded}}'**
  String loopArrangementLength(int passes);

  /// No description provided for @loopStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Loop Studio'**
  String get loopStudioTitle;

  /// No description provided for @loopStudioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create, edit, and arrange loops in one workspace'**
  String get loopStudioSubtitle;

  /// No description provided for @loopStudioSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get loopStudioSimple;

  /// No description provided for @loopStudioAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get loopStudioAdvanced;

  /// No description provided for @loopStudioClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get loopStudioClose;

  /// Loop Mixer: long-press a pitched track to voice it with a saved instrument
  ///
  /// In en, this message translates to:
  /// **'Play with a saved instrument'**
  String get loopVoiceWithInstrument;

  /// Loop Mixer: clear a track's saved-instrument voice
  ///
  /// In en, this message translates to:
  /// **'Reset to built-in sound'**
  String get loopVoiceReset;

  /// Loop Mixer: shown when a saved instrument is a SoundFont reference without bytes
  ///
  /// In en, this message translates to:
  /// **'This voice needs its SoundFont file, so it can\'t be used here.'**
  String get loopVoiceUnavailable;

  /// No description provided for @loopMixerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the cards to start your band!'**
  String get loopMixerPrompt;

  /// No description provided for @loopMixerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get loopMixerStop;

  /// No description provided for @loopMixerSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get loopMixerSwing;

  /// No description provided for @loopMixerSwingStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get loopMixerSwingStraight;

  /// No description provided for @loopMixerSwingShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get loopMixerSwingShuffle;

  /// No description provided for @loopMixerFilterDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get loopMixerFilterDark;

  /// No description provided for @loopMixerFilterThin.
  ///
  /// In en, this message translates to:
  /// **'Thin'**
  String get loopMixerFilterThin;

  /// No description provided for @loopMixerHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony'**
  String get loopMixerHarmony;

  /// No description provided for @loopMixerHarmonyMake.
  ///
  /// In en, this message translates to:
  /// **'Make your own'**
  String get loopMixerHarmonyMake;

  /// No description provided for @loopMixerHarmonyMakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a harmony'**
  String get loopMixerHarmonyMakeTitle;

  /// No description provided for @loopMixerHarmonyMakeHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a chord for each of the 4 bars — they always sound good together.'**
  String get loopMixerHarmonyMakeHint;

  /// No description provided for @loopMixerHarmonyMakeCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get loopMixerHarmonyMakeCreate;

  /// No description provided for @loopMixerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get loopMixerCancel;

  /// No description provided for @loopMixerKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get loopMixerKey;

  /// No description provided for @loopMixerScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get loopMixerScale;

  /// No description provided for @loopMixerScaleMajor.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get loopMixerScaleMajor;

  /// No description provided for @loopMixerScaleMinor.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get loopMixerScaleMinor;

  /// No description provided for @loopMixerKit.
  ///
  /// In en, this message translates to:
  /// **'Kit'**
  String get loopMixerKit;

  /// No description provided for @loopMixerKitClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get loopMixerKitClean;

  /// No description provided for @loopMixerKitDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get loopMixerKitDeep;

  /// No description provided for @loopMixerKitWarm.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get loopMixerKitWarm;

  /// No description provided for @loopMixerKitLofi.
  ///
  /// In en, this message translates to:
  /// **'Lo-fi'**
  String get loopMixerKitLofi;

  /// No description provided for @loopMixerKitPunchy.
  ///
  /// In en, this message translates to:
  /// **'Punchy'**
  String get loopMixerKitPunchy;

  /// No description provided for @loopMixerKitBoom.
  ///
  /// In en, this message translates to:
  /// **'Boom'**
  String get loopMixerKitBoom;

  /// No description provided for @loopMixerKitTight.
  ///
  /// In en, this message translates to:
  /// **'Tight'**
  String get loopMixerKitTight;

  /// No description provided for @loopMixerKitTape.
  ///
  /// In en, this message translates to:
  /// **'Tape'**
  String get loopMixerKitTape;

  /// No description provided for @loopMixerEditTrack.
  ///
  /// In en, this message translates to:
  /// **'Edit this track\'s notes'**
  String get loopMixerEditTrack;

  /// No description provided for @loopMixerOpenWorkshopEditor.
  ///
  /// In en, this message translates to:
  /// **'Open in Score Workshop'**
  String get loopMixerOpenWorkshopEditor;

  /// No description provided for @gameDrumKit.
  ///
  /// In en, this message translates to:
  /// **'Drum Kit'**
  String get gameDrumKit;

  /// No description provided for @gameDrumKitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build a beat on the pads — swap sounds, add bars'**
  String get gameDrumKitSubtitle;

  /// No description provided for @loopMixerFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get loopMixerFilter;

  /// No description provided for @primerLoopMixerTitle.
  ///
  /// In en, this message translates to:
  /// **'Loop Mixer'**
  String get primerLoopMixerTitle;

  /// No description provided for @primerLoopMixerConcept.
  ///
  /// In en, this message translates to:
  /// **'This is your band! Tap a creature to switch its part on or off. Stack a few and they play together — instantly in time.'**
  String get primerLoopMixerConcept;

  /// No description provided for @primerLoopMixerVariant.
  ///
  /// In en, this message translates to:
  /// **'The letter (A / B / C) on a card is that part\'s pattern — tap it to try another, or hold it to shuffle a fresh one.'**
  String get primerLoopMixerVariant;

  /// No description provided for @primerLoopMixerLevel.
  ///
  /// In en, this message translates to:
  /// **'The little slider on a card makes that part louder or softer, so you can balance the band.'**
  String get primerLoopMixerLevel;

  /// No description provided for @primerLoopMixerCapture.
  ///
  /// In en, this message translates to:
  /// **'Sing a tune or beatbox a beat — it counts you in, records, and adds YOUR part to the band as a new card.'**
  String get primerLoopMixerCapture;

  /// No description provided for @primerLoopMixerStyle.
  ///
  /// In en, this message translates to:
  /// **'Style changes the whole band\'s flavour. Harmony gives it chord changes instead of a single vamp.'**
  String get primerLoopMixerStyle;

  /// No description provided for @primerLoopMixerKeyScale.
  ///
  /// In en, this message translates to:
  /// **'Key moves every part higher or lower together. Scale picks major (happy) or minor (moody) — the band always stays in tune.'**
  String get primerLoopMixerKeyScale;

  /// No description provided for @primerLoopMixerKitFeel.
  ///
  /// In en, this message translates to:
  /// **'Kit swaps the drum sound, Swing adds a shuffle, and Filter is the big sweep: Dark on the left, Thin on the right.'**
  String get primerLoopMixerKitFeel;

  /// No description provided for @primerLoopMixerScore.
  ///
  /// In en, this message translates to:
  /// **'Turn on the notes to SEE your groove written out — and watch each note light up as it plays.'**
  String get primerLoopMixerScore;

  /// No description provided for @loopMixerQuantize.
  ///
  /// In en, this message translates to:
  /// **'Quantize launch (drop in on the beat)'**
  String get loopMixerQuantize;

  /// No description provided for @loopMixerSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo pad (drag to play in key)'**
  String get loopMixerSolo;

  /// No description provided for @loopMixerSoloKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get loopMixerSoloKeep;

  /// No description provided for @loopMixerScenes.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get loopMixerScenes;

  /// No description provided for @loopMixerScenesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to launch, hold to capture the current layers'**
  String get loopMixerScenesHint;

  /// No description provided for @loopMixerChain.
  ///
  /// In en, this message translates to:
  /// **'Chain sections (auto-advance)'**
  String get loopMixerChain;

  /// No description provided for @loopMixerExportArrangement.
  ///
  /// In en, this message translates to:
  /// **'Export the sections as one track'**
  String get loopMixerExportArrangement;

  /// No description provided for @loopMixerNoPitchedNotes.
  ///
  /// In en, this message translates to:
  /// **'Only drums so far — there are no pitched notes yet'**
  String get loopMixerNoPitchedNotes;

  /// No description provided for @loopMixerSoloTrack.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get loopMixerSoloTrack;

  /// No description provided for @loopMixerUnsoloTrack.
  ///
  /// In en, this message translates to:
  /// **'Unsolo'**
  String get loopMixerUnsoloTrack;

  /// No description provided for @loopMixerChallengeSparkle.
  ///
  /// In en, this message translates to:
  /// **'Try: add something high and sparkly ✨'**
  String get loopMixerChallengeSparkle;

  /// No description provided for @loopMixerChallengeBass.
  ///
  /// In en, this message translates to:
  /// **'Try: add a deep bassline'**
  String get loopMixerChallengeBass;

  /// No description provided for @loopMixerChallengeMelody.
  ///
  /// In en, this message translates to:
  /// **'Try: add a tune on top'**
  String get loopMixerChallengeMelody;

  /// No description provided for @loopMixerChallengeLayers.
  ///
  /// In en, this message translates to:
  /// **'Try: stack three layers at once'**
  String get loopMixerChallengeLayers;

  /// No description provided for @loopMixerChallengeFullBand.
  ///
  /// In en, this message translates to:
  /// **'Try: play the whole band together'**
  String get loopMixerChallengeFullBand;

  /// No description provided for @loopMixerChallengeDone.
  ///
  /// In en, this message translates to:
  /// **'Nice! Tap for another idea →'**
  String get loopMixerChallengeDone;

  /// No description provided for @loopMixerStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get loopMixerStyle;

  /// No description provided for @loopMixerStyleClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get loopMixerStyleClassic;

  /// No description provided for @loopMixerStyleFour.
  ///
  /// In en, this message translates to:
  /// **'Four-on-floor'**
  String get loopMixerStyleFour;

  /// No description provided for @loopMixerStyleChill.
  ///
  /// In en, this message translates to:
  /// **'Lounge'**
  String get loopMixerStyleChill;

  /// No description provided for @loopStyleGallery.
  ///
  /// In en, this message translates to:
  /// **'Style gallery'**
  String get loopStyleGallery;

  /// No description provided for @loopStyleDice.
  ///
  /// In en, this message translates to:
  /// **'Roll a whole new groove'**
  String get loopStyleDice;

  /// No description provided for @loopStyleRolled.
  ///
  /// In en, this message translates to:
  /// **'New groove: {style}'**
  String loopStyleRolled(String style);

  /// No description provided for @loopStyleUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get loopStyleUndo;

  /// No description provided for @loopStyleBpm.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String loopStyleBpm(String bpm);

  /// No description provided for @loopStyleGenrePopRock.
  ///
  /// In en, this message translates to:
  /// **'Pop & Rock'**
  String get loopStyleGenrePopRock;

  /// No description provided for @loopStyleGenreGroove.
  ///
  /// In en, this message translates to:
  /// **'Groove'**
  String get loopStyleGenreGroove;

  /// No description provided for @loopStyleGenreWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get loopStyleGenreWorld;

  /// No description provided for @loopStyleGenreClassic.
  ///
  /// In en, this message translates to:
  /// **'Classics'**
  String get loopStyleGenreClassic;

  /// No description provided for @loopStyleFeelStraight.
  ///
  /// In en, this message translates to:
  /// **'straight'**
  String get loopStyleFeelStraight;

  /// No description provided for @loopStyleFeelDriving.
  ///
  /// In en, this message translates to:
  /// **'driving'**
  String get loopStyleFeelDriving;

  /// No description provided for @loopStyleFeelSwung.
  ///
  /// In en, this message translates to:
  /// **'swung'**
  String get loopStyleFeelSwung;

  /// No description provided for @loopStyleFeelShuffle.
  ///
  /// In en, this message translates to:
  /// **'shuffle'**
  String get loopStyleFeelShuffle;

  /// No description provided for @loopStyleFeelLaidBack.
  ///
  /// In en, this message translates to:
  /// **'laid-back'**
  String get loopStyleFeelLaidBack;

  /// No description provided for @loopStyleFeelGentle.
  ///
  /// In en, this message translates to:
  /// **'gentle'**
  String get loopStyleFeelGentle;

  /// No description provided for @loopStyleNamePop.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get loopStyleNamePop;

  /// No description provided for @loopStyleNameRock.
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get loopStyleNameRock;

  /// No description provided for @loopStyleNameBallad.
  ///
  /// In en, this message translates to:
  /// **'Ballad'**
  String get loopStyleNameBallad;

  /// No description provided for @loopStyleNameFunk.
  ///
  /// In en, this message translates to:
  /// **'Funk'**
  String get loopStyleNameFunk;

  /// No description provided for @loopStyleNameHiphop.
  ///
  /// In en, this message translates to:
  /// **'Hip-hop'**
  String get loopStyleNameHiphop;

  /// No description provided for @loopStyleNameHouse.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get loopStyleNameHouse;

  /// No description provided for @loopStyleNameLofi.
  ///
  /// In en, this message translates to:
  /// **'Lo-fi'**
  String get loopStyleNameLofi;

  /// No description provided for @loopStyleNameReggae.
  ///
  /// In en, this message translates to:
  /// **'Reggae'**
  String get loopStyleNameReggae;

  /// No description provided for @loopStyleNameBossa.
  ///
  /// In en, this message translates to:
  /// **'Bossa nova'**
  String get loopStyleNameBossa;

  /// No description provided for @loopStyleNameSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get loopStyleNameSwing;

  /// No description provided for @loopStyleNameMarch.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get loopStyleNameMarch;

  /// No description provided for @loopStyleNameWaltz.
  ///
  /// In en, this message translates to:
  /// **'Waltz'**
  String get loopStyleNameWaltz;

  /// No description provided for @loopStyleNameJig.
  ///
  /// In en, this message translates to:
  /// **'Jig'**
  String get loopStyleNameJig;

  /// No description provided for @loopStyleNewMeter.
  ///
  /// In en, this message translates to:
  /// **'Start a new groove in {meter}?'**
  String loopStyleNewMeter(String meter);

  /// No description provided for @loopStyleReplaceGrid.
  ///
  /// In en, this message translates to:
  /// **'This starts a new band and clears the sections. Undo brings back your previous groove and sections.'**
  String get loopStyleReplaceGrid;

  /// No description provided for @loopStyleStart.
  ///
  /// In en, this message translates to:
  /// **'Start groove'**
  String get loopStyleStart;

  /// No description provided for @loopStyleNameKinderlied.
  ///
  /// In en, this message translates to:
  /// **'Children\'s song'**
  String get loopStyleNameKinderlied;

  /// No description provided for @loopStyleDiceTrack.
  ///
  /// In en, this message translates to:
  /// **'New take for {track}'**
  String loopStyleDiceTrack(String track);

  /// No description provided for @loopStyleLock.
  ///
  /// In en, this message translates to:
  /// **'Lock {track}'**
  String loopStyleLock(String track);

  /// No description provided for @loopStyleUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock {track}'**
  String loopStyleUnlock(String track);

  /// No description provided for @loopStylePreview.
  ///
  /// In en, this message translates to:
  /// **'Listen to {style}'**
  String loopStylePreview(String style);

  /// No description provided for @loopStyleStopPreview.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get loopStyleStopPreview;

  /// No description provided for @loopStyleSavePreset.
  ///
  /// In en, this message translates to:
  /// **'Save as my preset'**
  String get loopStyleSavePreset;

  /// No description provided for @loopStyleMyPresets.
  ///
  /// In en, this message translates to:
  /// **'My presets'**
  String get loopStyleMyPresets;

  /// No description provided for @loopMixerHarmonyOff.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get loopMixerHarmonyOff;

  /// Tooltip for the dice button that randomizes the Loop Mixer groove.
  ///
  /// In en, this message translates to:
  /// **'Surprise me — roll a new groove'**
  String get loopMixerRoll;

  /// No description provided for @loopMixerSaveSlot.
  ///
  /// In en, this message translates to:
  /// **'Save to my grooves'**
  String get loopMixerSaveSlot;

  /// No description provided for @loopMixerMySlots.
  ///
  /// In en, this message translates to:
  /// **'My grooves'**
  String get loopMixerMySlots;

  /// No description provided for @loopMixerSlotNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name your groove'**
  String get loopMixerSlotNameHint;

  /// No description provided for @loopMixerSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get loopMixerSave;

  /// No description provided for @loopMixerAssignMeter.
  ///
  /// In en, this message translates to:
  /// **'This pattern has no time signature. It will play in {meter}.'**
  String loopMixerAssignMeter(String meter);

  /// No description provided for @loopMixerTrimSteps.
  ///
  /// In en, this message translates to:
  /// **'Only the first two bars fit. The ending will be trimmed by {steps} steps.'**
  String loopMixerTrimSteps(int steps);

  /// No description provided for @loopMixerSlotSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}”'**
  String loopMixerSlotSaved(String name);

  /// No description provided for @loopMixerNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No saved grooves yet'**
  String get loopMixerNoSlots;

  /// Snackbar when a secret Loop Mixer combo is discovered.
  ///
  /// In en, this message translates to:
  /// **'Combo unlocked: {name}!'**
  String loopMixerComboFound(String name);

  /// No description provided for @loopMixerCombosTip.
  ///
  /// In en, this message translates to:
  /// **'Secret combos found'**
  String get loopMixerCombosTip;

  /// No description provided for @loopMixerComboRhythmSection.
  ///
  /// In en, this message translates to:
  /// **'Rhythm Section'**
  String get loopMixerComboRhythmSection;

  /// No description provided for @loopMixerComboDuo.
  ///
  /// In en, this message translates to:
  /// **'Duo'**
  String get loopMixerComboDuo;

  /// No description provided for @loopMixerComboDreamy.
  ///
  /// In en, this message translates to:
  /// **'Dreamy'**
  String get loopMixerComboDreamy;

  /// No description provided for @loopMixerComboMarching.
  ///
  /// In en, this message translates to:
  /// **'Marching Band'**
  String get loopMixerComboMarching;

  /// No description provided for @loopMixerComboFullBand.
  ///
  /// In en, this message translates to:
  /// **'Full Band'**
  String get loopMixerComboFullBand;

  /// No description provided for @loopMixerScore.
  ///
  /// In en, this message translates to:
  /// **'Show as sheet music'**
  String get loopMixerScore;

  /// No description provided for @loopMixerEditHistory.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get loopMixerEditHistory;

  /// No description provided for @loopMixerBeatEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the beat'**
  String get loopMixerBeatEdit;

  /// No description provided for @loopMixerBeatEditHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the grid to build a beat — hold a hit to make it a soft ghost note.'**
  String get loopMixerBeatEditHint;

  /// No description provided for @loopMixerTuneEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the tune'**
  String get loopMixerTuneEdit;

  /// No description provided for @loopMixerTuneEditHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the grid to build a tune — tap a note again to make it longer, hold it to make it soft.'**
  String get loopMixerTuneEditHint;

  /// No description provided for @loopMixerTuneMine.
  ///
  /// In en, this message translates to:
  /// **'My tune'**
  String get loopMixerTuneMine;

  /// No description provided for @firstRunLoopTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a song, live'**
  String get firstRunLoopTitle;

  /// No description provided for @firstRunLoopStart.
  ///
  /// In en, this message translates to:
  /// **'Tap a card — your band starts playing the instant you do. That\'s your loop, going round and round.'**
  String get firstRunLoopStart;

  /// No description provided for @firstRunLoopLayer.
  ///
  /// In en, this message translates to:
  /// **'Stack more cards to build the groove: drums, bass, chords, melody, sparkle. Everything fits, so you can\'t go wrong.'**
  String get firstRunLoopLayer;

  /// No description provided for @firstRunLoopRecord.
  ///
  /// In en, this message translates to:
  /// **'Sing or Beatbox your own part — it records over two bars and joins the band as its own card.'**
  String get firstRunLoopRecord;

  /// No description provided for @firstRunLoopEdit.
  ///
  /// In en, this message translates to:
  /// **'Tap ✎ on any card (or a note on the sheet music) to change what it plays — you hear the change right away.'**
  String get firstRunLoopEdit;

  /// No description provided for @firstRunLoopMore.
  ///
  /// In en, this message translates to:
  /// **'Stuck? Roll 🎲 for a surprise. Want more? Open the beat in the Drum Kit, or the whole song in the Tracker or Score Workshop.'**
  String get firstRunLoopMore;

  /// No description provided for @loopMixerTuneWide.
  ///
  /// In en, this message translates to:
  /// **'Wide range'**
  String get loopMixerTuneWide;

  /// No description provided for @loopMixerSongBookLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded into “My tune”.'**
  String get loopMixerSongBookLoaded;

  /// Shown when the picked music was longer than the 2-bar loop grid, or was quantised onto it. The loss is stated rather than applied silently.
  ///
  /// In en, this message translates to:
  /// **'Loaded the opening of it into “My tune” — a loop is two bars.'**
  String get loopMixerSongBookShortened;

  /// No description provided for @loopMixerSongBookSilent.
  ///
  /// In en, this message translates to:
  /// **'That piece has no melody we could turn into a loop.'**
  String get loopMixerSongBookSilent;

  /// Pattern editor lens: scale-locked rows, no numbers.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get loopEditorSimple;

  /// Pattern editor lens: every semitone, with note names, lengths and dynamics shown.
  ///
  /// In en, this message translates to:
  /// **'Precise'**
  String get loopEditorPrecise;

  /// No description provided for @loopEditorClear.
  ///
  /// In en, this message translates to:
  /// **'Clear part'**
  String get loopEditorClear;

  /// No description provided for @loopEditorMidiStep.
  ///
  /// In en, this message translates to:
  /// **'MIDI step {position}'**
  String loopEditorMidiStep(String position);

  /// Pattern editor: drop the edit and restore the track's preset pattern (Clear part empties it instead).
  ///
  /// In en, this message translates to:
  /// **'Reset to preset'**
  String get loopEditorReset;

  /// No description provided for @loopEditorAddLane.
  ///
  /// In en, this message translates to:
  /// **'Add a drum'**
  String get loopEditorAddLane;

  /// No description provided for @loopEditorPreciseIdle.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell to see its note, length and position.'**
  String get loopEditorPreciseIdle;

  /// Shown when the pattern was seeded from a chord-resolved shape, so the user knows editing changes the behaviour rather than just the notes.
  ///
  /// In en, this message translates to:
  /// **'This part follows the chords. Editing it pins it to your own notes instead.'**
  String get loopEditorFollowsChords;

  /// Button in the Loop Studio tune editor: open the full (Advanced) Tracker to fine-edit the groove on the chromatic grid; a tune shared back folds into the loop.
  ///
  /// In en, this message translates to:
  /// **'Fine-tune in Tracker'**
  String get loopMixerTuneInTracker;

  /// Hint shown in the Loop Mixer score panel when no track is enabled to engrave.
  ///
  /// In en, this message translates to:
  /// **'Turn on a layer to see it written as notes.'**
  String get loopMixerScoreEmpty;

  /// No description provided for @loopMixerShare.
  ///
  /// In en, this message translates to:
  /// **'Share your groove'**
  String get loopMixerShare;

  /// No description provided for @loopMixerUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get loopMixerUndo;

  /// No description provided for @loopMixerRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get loopMixerRedo;

  /// No description provided for @loopMixerDeleteTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove this track'**
  String get loopMixerDeleteTrack;

  /// No description provided for @loopMixerTrackLength.
  ///
  /// In en, this message translates to:
  /// **'How often this track repeats — tap to make it shorter, so it drifts against the others'**
  String get loopMixerTrackLength;

  /// No description provided for @loopMixerPan.
  ///
  /// In en, this message translates to:
  /// **'Left ↔ right (double-tap to centre)'**
  String get loopMixerPan;

  /// No description provided for @loopMixerMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get loopMixerMore;

  /// No description provided for @loopMixerGroupView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get loopMixerGroupView;

  /// No description provided for @loopMixerGroupPerform.
  ///
  /// In en, this message translates to:
  /// **'Perform'**
  String get loopMixerGroupPerform;

  /// No description provided for @loopMixerGroupShare.
  ///
  /// In en, this message translates to:
  /// **'Share & export'**
  String get loopMixerGroupShare;

  /// No description provided for @loopMixerShareExport.
  ///
  /// In en, this message translates to:
  /// **'Share & export…'**
  String get loopMixerShareExport;

  /// No description provided for @loopMixerSoundFeel.
  ///
  /// In en, this message translates to:
  /// **'Sound & feel'**
  String get loopMixerSoundFeel;

  /// No description provided for @loopMixerHelp.
  ///
  /// In en, this message translates to:
  /// **'How this works'**
  String get loopMixerHelp;

  /// No description provided for @loopMixerTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get loopMixerTempo;

  /// No description provided for @loopMixerArrangementStrip.
  ///
  /// In en, this message translates to:
  /// **'Your song so far'**
  String get loopMixerArrangementStrip;

  /// No description provided for @loopMixerArrange.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get loopMixerArrange;

  /// No description provided for @loopMixerSendNone.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get loopMixerSendNone;

  /// No description provided for @loopMixerSendReverb.
  ///
  /// In en, this message translates to:
  /// **'reverb'**
  String get loopMixerSendReverb;

  /// No description provided for @loopMixerSendDelay.
  ///
  /// In en, this message translates to:
  /// **'delay'**
  String get loopMixerSendDelay;

  /// No description provided for @loopMixerCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy groove code'**
  String get loopMixerCopyCode;

  /// No description provided for @loopMixerPasteCode.
  ///
  /// In en, this message translates to:
  /// **'Paste a groove code'**
  String get loopMixerPasteCode;

  /// No description provided for @loopMixerCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Groove code copied — paste it anywhere!'**
  String get loopMixerCodeCopied;

  /// No description provided for @loopMixerCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That groove code didn\'t work'**
  String get loopMixerCodeInvalid;

  /// No description provided for @loopMixerSaveAudio.
  ///
  /// In en, this message translates to:
  /// **'Save as audio (WAV)'**
  String get loopMixerSaveAudio;

  /// No description provided for @loopMixerSaveSongBook.
  ///
  /// In en, this message translates to:
  /// **'Save to Song Book'**
  String get loopMixerSaveSongBook;

  /// No description provided for @loopMixerExportMusicXml.
  ///
  /// In en, this message translates to:
  /// **'Export sheet music (MusicXML)'**
  String get loopMixerExportMusicXml;

  /// No description provided for @loopMixerOpenTracker.
  ///
  /// In en, this message translates to:
  /// **'Open in the Tracker'**
  String get loopMixerOpenTracker;

  /// No description provided for @loopMixerOpenWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Open in the Score Workshop'**
  String get loopMixerOpenWorkshop;

  /// No description provided for @loopMixerSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your groove'**
  String get loopMixerSaveTitle;

  /// No description provided for @loopMixerSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving audio isn\'t available here'**
  String get loopMixerSaveFailed;

  /// No description provided for @loopMixerLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get loopMixerLoad;

  /// No description provided for @loopMixerInfinite.
  ///
  /// In en, this message translates to:
  /// **'Infinite mode — every loop a little different'**
  String get loopMixerInfinite;

  /// No description provided for @loopMixerDuplicateSection.
  ///
  /// In en, this message translates to:
  /// **'Copy this section to a new one'**
  String get loopMixerDuplicateSection;

  /// No description provided for @loopMixerSectionsFull.
  ///
  /// In en, this message translates to:
  /// **'All four sections are used — free one first'**
  String get loopMixerSectionsFull;

  /// No description provided for @loopMixerRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get loopMixerRepeats;

  /// No description provided for @loopMixerSwingPerTrack.
  ///
  /// In en, this message translates to:
  /// **'Swing per track'**
  String get loopMixerSwingPerTrack;

  /// No description provided for @loopMixerSwingPerTrackHint.
  ///
  /// In en, this message translates to:
  /// **'tap to give this track its own swing (– follows the groove)'**
  String get loopMixerSwingPerTrackHint;

  /// No description provided for @loopMixerAutomation.
  ///
  /// In en, this message translates to:
  /// **'Shape over the loop'**
  String get loopMixerAutomation;

  /// No description provided for @loopMixerAutomationVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get loopMixerAutomationVolume;

  /// No description provided for @loopMixerAutomationPan.
  ///
  /// In en, this message translates to:
  /// **'Left / right'**
  String get loopMixerAutomationPan;

  /// No description provided for @loopMixerAutomationFilter.
  ///
  /// In en, this message translates to:
  /// **'Tone'**
  String get loopMixerAutomationFilter;

  /// No description provided for @loopMixerAutomationHint.
  ///
  /// In en, this message translates to:
  /// **'tap a square to shape this track across the loop; hold the name to clear it'**
  String get loopMixerAutomationHint;

  /// No description provided for @loopMixerDuplicateTrack.
  ///
  /// In en, this message translates to:
  /// **'Add another track'**
  String get loopMixerDuplicateTrack;

  /// No description provided for @loopMixerDuplicateTrackHint.
  ///
  /// In en, this message translates to:
  /// **'tap to add a copy of this track, with all its settings'**
  String get loopMixerDuplicateTrackHint;

  /// No description provided for @loopMixerAddToProject.
  ///
  /// In en, this message translates to:
  /// **'Add this groove to the project'**
  String get loopMixerAddToProject;

  /// No description provided for @loopMixerInProject.
  ///
  /// In en, this message translates to:
  /// **'In the project — edits go back'**
  String get loopMixerInProject;

  /// No description provided for @loopMixerAddedToProject.
  ///
  /// In en, this message translates to:
  /// **'Added to the project'**
  String get loopMixerAddedToProject;

  /// No description provided for @loopMixerAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add a new track'**
  String get loopMixerAddTrack;

  /// No description provided for @loopMixerAddTrackHint.
  ///
  /// In en, this message translates to:
  /// **'tap a part to add a fresh one of it'**
  String get loopMixerAddTrackHint;

  /// No description provided for @loopMixerAddEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get loopMixerAddEmpty;

  /// No description provided for @projectBrowser.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectBrowser;

  /// No description provided for @projectTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get projectTemplates;

  /// No description provided for @projectTemplateEmpty.
  ///
  /// In en, this message translates to:
  /// **'Blank project'**
  String get projectTemplateEmpty;

  /// No description provided for @projectTemplateBeat.
  ///
  /// In en, this message translates to:
  /// **'Just a beat'**
  String get projectTemplateBeat;

  /// No description provided for @projectTemplateBand.
  ///
  /// In en, this message translates to:
  /// **'Whole band'**
  String get projectTemplateBand;

  /// No description provided for @projectTemplateSlowBand.
  ///
  /// In en, this message translates to:
  /// **'Whole band, slower'**
  String get projectTemplateSlowBand;

  /// No description provided for @projectCatalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get projectCatalog;

  /// No description provided for @projectBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'Your music'**
  String get projectBrowserTitle;

  /// No description provided for @trayPutClip.
  ///
  /// In en, this message translates to:
  /// **'Copy source music to clipboard'**
  String get trayPutClip;

  /// No description provided for @trayPutSample.
  ///
  /// In en, this message translates to:
  /// **'Put sample on clipboard'**
  String get trayPutSample;

  /// No description provided for @trayTitle.
  ///
  /// In en, this message translates to:
  /// **'Clipboard'**
  String get trayTitle;

  /// No description provided for @trayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Put something on it from any editor.'**
  String get trayEmpty;

  /// No description provided for @trayPutGroove.
  ///
  /// In en, this message translates to:
  /// **'Put groove on clipboard'**
  String get trayPutGroove;

  /// No description provided for @projectSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get projectSave;

  /// No description provided for @projectOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get projectOpen;

  /// No description provided for @projectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectDelete;

  /// No description provided for @projectRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get projectRename;

  /// No description provided for @projectNone.
  ///
  /// In en, this message translates to:
  /// **'No saved projects yet — save this one to keep it.'**
  String get projectNone;

  /// No description provided for @projectRenameFailed.
  ///
  /// In en, this message translates to:
  /// **'That name is already taken'**
  String get projectRenameFailed;

  /// No description provided for @projectOpenConfirm.
  ///
  /// In en, this message translates to:
  /// **'Open “{name}”? What is loaded now will be replaced.'**
  String projectOpenConfirm(String name);

  /// No description provided for @projectDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? This cannot be undone.'**
  String projectDeleteConfirm(String name);

  /// No description provided for @projectOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open “{name}”'**
  String projectOpenFailed(String name);

  /// No description provided for @loopMixerCopyPattern.
  ///
  /// In en, this message translates to:
  /// **'Copy a pattern'**
  String get loopMixerCopyPattern;

  /// No description provided for @loopMixerCopyPatternHint.
  ///
  /// In en, this message translates to:
  /// **'tap to put this track\'s pattern onto another track'**
  String get loopMixerCopyPatternHint;

  /// No description provided for @loopMixerCopyPatternTo.
  ///
  /// In en, this message translates to:
  /// **'Copy {name} onto…'**
  String loopMixerCopyPatternTo(String name);

  /// No description provided for @loopMixerCopiedPattern.
  ///
  /// In en, this message translates to:
  /// **'{from} copied onto {to}'**
  String loopMixerCopiedPattern(String from, String to);

  /// No description provided for @loopMixerAddAudio.
  ///
  /// In en, this message translates to:
  /// **'Import a loop'**
  String get loopMixerAddAudio;

  /// No description provided for @loopMixerAddAudioHint.
  ///
  /// In en, this message translates to:
  /// **'add a recorded loop from a file — it stretches to fit the groove'**
  String get loopMixerAddAudioHint;

  /// No description provided for @loopMixerTrackAudio.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get loopMixerTrackAudio;

  /// No description provided for @loopMixerAudioImportFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read that audio file'**
  String get loopMixerAudioImportFailed;

  /// No description provided for @loopMixerAudioStretched.
  ///
  /// In en, this message translates to:
  /// **'{name} was stretched {percent}% to fit the groove'**
  String loopMixerAudioStretched(String name, String percent);

  /// No description provided for @loopMixerAddEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'add a silent track and draw your own tune into it'**
  String get loopMixerAddEmptyHint;

  /// No description provided for @loopMixerTrackEmpty.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get loopMixerTrackEmpty;

  /// No description provided for @loopMixerRenameTrack.
  ///
  /// In en, this message translates to:
  /// **'Rename a track'**
  String get loopMixerRenameTrack;

  /// No description provided for @loopMixerRenameTrackHint.
  ///
  /// In en, this message translates to:
  /// **'tap to give this track your own name'**
  String get loopMixerRenameTrackHint;

  /// No description provided for @loopMixerRenameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ukulele'**
  String get loopMixerRenameHint;

  /// No description provided for @loopMixerTrackFilter.
  ///
  /// In en, this message translates to:
  /// **'Tone per track'**
  String get loopMixerTrackFilter;

  /// No description provided for @loopMixerTrackFilterHint.
  ///
  /// In en, this message translates to:
  /// **'tap to make this track darker or thinner (– leaves it alone, ~ means the shape below is driving it)'**
  String get loopMixerTrackFilterHint;

  /// No description provided for @loopMixerMasterFx.
  ///
  /// In en, this message translates to:
  /// **'Master effects'**
  String get loopMixerMasterFx;

  /// No description provided for @loopMixerMasterFxHint.
  ///
  /// In en, this message translates to:
  /// **'Effects on the whole mix. They run across the loop seam, so tails carry over instead of dropping out on the downbeat.'**
  String get loopMixerMasterFxHint;

  /// No description provided for @loopMixerSend.
  ///
  /// In en, this message translates to:
  /// **'Space effect (reverb / echo)'**
  String get loopMixerSend;

  /// No description provided for @loopMixerSing.
  ///
  /// In en, this message translates to:
  /// **'Sing a track!'**
  String get loopMixerSing;

  /// No description provided for @loopMixerSingAgain.
  ///
  /// In en, this message translates to:
  /// **'Sing your track again'**
  String get loopMixerSingAgain;

  /// No description provided for @loopMixerSingNow.
  ///
  /// In en, this message translates to:
  /// **'Sing now!'**
  String get loopMixerSingNow;

  /// No description provided for @loopMixerSingNothing.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t hear a tune — try again!'**
  String get loopMixerSingNothing;

  /// No description provided for @loopMixerTrackVoice.
  ///
  /// In en, this message translates to:
  /// **'My voice'**
  String get loopMixerTrackVoice;

  /// No description provided for @loopMixerBeatbox.
  ///
  /// In en, this message translates to:
  /// **'Beatbox a beat!'**
  String get loopMixerBeatbox;

  /// No description provided for @loopMixerBeatboxAgain.
  ///
  /// In en, this message translates to:
  /// **'Beatbox again'**
  String get loopMixerBeatboxAgain;

  /// No description provided for @loopMixerBeatNow.
  ///
  /// In en, this message translates to:
  /// **'Beatbox now!'**
  String get loopMixerBeatNow;

  /// No description provided for @loopMixerTrackBeat.
  ///
  /// In en, this message translates to:
  /// **'My beat'**
  String get loopMixerTrackBeat;

  /// No description provided for @loopMixerJam.
  ///
  /// In en, this message translates to:
  /// **'Jam along — best with headphones'**
  String get loopMixerJam;

  /// No description provided for @loopMixerJamHint.
  ///
  /// In en, this message translates to:
  /// **'Play or sing along — green fits the chord! Headphones help the mic hear only you.'**
  String get loopMixerJamHint;

  /// No description provided for @loopMixerJamHintAec.
  ///
  /// In en, this message translates to:
  /// **'Play or sing along — the band listens back! Green fits the chord.'**
  String get loopMixerJamHintAec;

  /// No description provided for @loopMixerJamGraded.
  ///
  /// In en, this message translates to:
  /// **'🎧 Band cancelled — this grades you'**
  String get loopMixerJamGraded;

  /// No description provided for @loopMixerJamHeadphones.
  ///
  /// In en, this message translates to:
  /// **'Headphones help the mic hear only you'**
  String get loopMixerJamHeadphones;

  /// No description provided for @loopMixerFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow the melody'**
  String get loopMixerFollow;

  /// No description provided for @loopMixerFollowScore.
  ///
  /// In en, this message translates to:
  /// **'🎯 Melody match: {pct}%'**
  String loopMixerFollowScore(int pct);

  /// No description provided for @loopMixerTempoChill.
  ///
  /// In en, this message translates to:
  /// **'Chill'**
  String get loopMixerTempoChill;

  /// No description provided for @loopMixerTempoGroove.
  ///
  /// In en, this message translates to:
  /// **'Groove'**
  String get loopMixerTempoGroove;

  /// No description provided for @loopMixerTempoFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get loopMixerTempoFast;

  /// No description provided for @loopMixerTrackDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get loopMixerTrackDrums;

  /// No description provided for @loopMixerTrackBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get loopMixerTrackBass;

  /// No description provided for @loopMixerTrackChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get loopMixerTrackChords;

  /// No description provided for @loopMixerTrackMelody.
  ///
  /// In en, this message translates to:
  /// **'Melody'**
  String get loopMixerTrackMelody;

  /// No description provided for @loopMixerTrackSparkle.
  ///
  /// In en, this message translates to:
  /// **'Sparkle'**
  String get loopMixerTrackSparkle;

  /// No description provided for @gameTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get gameTracker;

  /// No description provided for @gameTrackerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build a looping beat, track by track'**
  String get gameTrackerSubtitle;

  /// No description provided for @gameTrackerAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced Tracker'**
  String get gameTrackerAdvanced;

  /// No description provided for @workshopModeScore.
  ///
  /// In en, this message translates to:
  /// **'Score Workshop'**
  String get workshopModeScore;

  /// No description provided for @workshopModeTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get workshopModeTracker;

  /// No description provided for @workshopModeTab.
  ///
  /// In en, this message translates to:
  /// **'Guitar Tab'**
  String get workshopModeTab;

  /// No description provided for @workshopModePerform.
  ///
  /// In en, this message translates to:
  /// **'Live Looper'**
  String get workshopModePerform;

  /// No description provided for @workshopModeLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop Mixer'**
  String get workshopModeLoop;

  /// No description provided for @workshopModeLoopStudio.
  ///
  /// In en, this message translates to:
  /// **'Loop Studio'**
  String get workshopModeLoopStudio;

  /// No description provided for @workshopModeDrums.
  ///
  /// In en, this message translates to:
  /// **'Drum Kit'**
  String get workshopModeDrums;

  /// No description provided for @workshopModeTranscribe.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get workshopModeTranscribe;

  /// No description provided for @transcribeTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcribe a recording'**
  String get transcribeTitle;

  /// No description provided for @transcribeIntro.
  ///
  /// In en, this message translates to:
  /// **'Turn a recording into notes. Works best on a single clear melody or voice; chords and full songs use the neural engine when it is available.'**
  String get transcribeIntro;

  /// No description provided for @transcribePickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose an audio file (WAV)'**
  String get transcribePickFile;

  /// No description provided for @transcribeEngineAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get transcribeEngineAuto;

  /// No description provided for @transcribeEngineMono.
  ///
  /// In en, this message translates to:
  /// **'Melody'**
  String get transcribeEngineMono;

  /// No description provided for @transcribeEngineNeural.
  ///
  /// In en, this message translates to:
  /// **'Neural'**
  String get transcribeEngineNeural;

  /// No description provided for @transcribeNeuralWebNote.
  ///
  /// In en, this message translates to:
  /// **'The neural engine needs the app (not the web version) — the melody engine will be used here.'**
  String get transcribeNeuralWebNote;

  /// Toggle: use the CREPE neural F0 model for the melody pitch instead of the built-in tracker. More accurate on singing; downloads a small model on first use.
  ///
  /// In en, this message translates to:
  /// **'Neural pitch (CREPE)'**
  String get transcribeNeuralPitch;

  /// Toggle: separate a full recording into stems (vocals/bass/etc.) and transcribe each into its own staff, producing a multi-part score.
  ///
  /// In en, this message translates to:
  /// **'Whole song (separate into parts)'**
  String get transcribeWholeSong;

  /// No description provided for @transcribeWholeSongHint.
  ///
  /// In en, this message translates to:
  /// **'Splits the mix into parts and notates each one'**
  String get transcribeWholeSongHint;

  /// No description provided for @transcribeSongResult.
  ///
  /// In en, this message translates to:
  /// **'{count} parts'**
  String transcribeSongResult(int count);

  /// No description provided for @transcribeSaveSongBook.
  ///
  /// In en, this message translates to:
  /// **'Save to Song Book'**
  String get transcribeSaveSongBook;

  /// No description provided for @transcribeSongSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to the Song Book'**
  String get transcribeSongSaved;

  /// No description provided for @transcribeResult.
  ///
  /// In en, this message translates to:
  /// **'{count} notes · {bpm} BPM'**
  String transcribeResult(int count, int bpm);

  /// No description provided for @transcribeEngineUsed.
  ///
  /// In en, this message translates to:
  /// **'Engine: {engine}'**
  String transcribeEngineUsed(String engine);

  /// No description provided for @transcribeOpenSongBook.
  ///
  /// In en, this message translates to:
  /// **'Open in Song Book'**
  String get transcribeOpenSongBook;

  /// No description provided for @transcribeOpenScore.
  ///
  /// In en, this message translates to:
  /// **'Open in Score editor'**
  String get transcribeOpenScore;

  /// No description provided for @transcribeOpenTab.
  ///
  /// In en, this message translates to:
  /// **'Open in Tab editor'**
  String get transcribeOpenTab;

  /// No description provided for @transcribeNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes found — try a clearer solo recording.'**
  String get transcribeNoNotes;

  /// No description provided for @transcribeError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t transcribe: {message}'**
  String transcribeError(String message);

  /// No description provided for @dawTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio Editor'**
  String get dawTitle;

  /// No description provided for @dawAddBeat.
  ///
  /// In en, this message translates to:
  /// **'Add beat'**
  String get dawAddBeat;

  /// No description provided for @dawAddSample.
  ///
  /// In en, this message translates to:
  /// **'Add sample'**
  String get dawAddSample;

  /// No description provided for @dawAddTune.
  ///
  /// In en, this message translates to:
  /// **'Add tune'**
  String get dawAddTune;

  /// No description provided for @dawAddMusic.
  ///
  /// In en, this message translates to:
  /// **'Add music (song / import)'**
  String get dawAddMusic;

  /// No description provided for @musicPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Add music'**
  String get musicPickerTitle;

  /// No description provided for @musicPickerImport.
  ///
  /// In en, this message translates to:
  /// **'Import a file (MIDI · MusicXML · ABC · GP · MEI · kern · MuseScore)'**
  String get musicPickerImport;

  /// No description provided for @musicPickerBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Song Book'**
  String get musicPickerBuiltin;

  /// No description provided for @musicPickerYours.
  ///
  /// In en, this message translates to:
  /// **'Your songs'**
  String get musicPickerYours;

  /// No description provided for @musicPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved songs yet — import a file or add some in the Song Book.'**
  String get musicPickerEmpty;

  /// No description provided for @musicPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that music file.'**
  String get musicPickerFailed;

  /// No description provided for @musicPickerCatalog.
  ///
  /// In en, this message translates to:
  /// **'Browse online catalog'**
  String get musicPickerCatalog;

  /// No description provided for @musicPickerCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No online scores found.'**
  String get musicPickerCatalogEmpty;

  /// No description provided for @musicPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title or composer'**
  String get musicPickerSearchHint;

  /// No description provided for @musicPickerByTitle.
  ///
  /// In en, this message translates to:
  /// **'By title'**
  String get musicPickerByTitle;

  /// No description provided for @musicPickerByMelody.
  ///
  /// In en, this message translates to:
  /// **'By melody'**
  String get musicPickerByMelody;

  /// No description provided for @musicPickerSingIt.
  ///
  /// In en, this message translates to:
  /// **'Sing or hum it'**
  String get musicPickerSingIt;

  /// No description provided for @musicPickerFindThisTune.
  ///
  /// In en, this message translates to:
  /// **'What is this tune?'**
  String get musicPickerFindThisTune;

  /// No description provided for @musicPickerFindTuneTooShort.
  ///
  /// In en, this message translates to:
  /// **'Not enough notes yet to search for a tune.'**
  String get musicPickerFindTuneTooShort;

  /// No description provided for @musicPickerStopSinging.
  ///
  /// In en, this message translates to:
  /// **'Stop and search'**
  String get musicPickerStopSinging;

  /// No description provided for @musicPickerListening.
  ///
  /// In en, this message translates to:
  /// **'Listening — sing the opening…'**
  String get musicPickerListening;

  /// No description provided for @musicPickerMicFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use the microphone.'**
  String get musicPickerMicFailed;

  /// Shown in the melody search before enough notes are entered. Says explicitly that the key does not matter, because a user who thinks it does will not try.
  ///
  /// In en, this message translates to:
  /// **'Tap the first few notes of the tune. Any key — we match the shape, not the pitch. ({count} pieces searchable.)'**
  String musicPickerMelodyHint(int count);

  /// No description provided for @dawInsertMusicTitle.
  ///
  /// In en, this message translates to:
  /// **'How should this music arrive?'**
  String get dawInsertMusicTitle;

  /// No description provided for @dawInsertMusicSymbolic.
  ///
  /// In en, this message translates to:
  /// **'Notation'**
  String get dawInsertMusicSymbolic;

  /// No description provided for @dawInsertMusicRendered.
  ///
  /// In en, this message translates to:
  /// **'Rendered'**
  String get dawInsertMusicRendered;

  /// No description provided for @dawInsertMusicSymbolicHint.
  ///
  /// In en, this message translates to:
  /// **'Keep it as notes — editable, re-voiceable, and it follows the tempo.'**
  String get dawInsertMusicSymbolicHint;

  /// No description provided for @dawInsertMusicRenderedHint.
  ///
  /// In en, this message translates to:
  /// **'Render it to fixed audio now. You can thaw it back to notes later.'**
  String get dawInsertMusicRenderedHint;

  /// No description provided for @dawInsertMusicTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get dawInsertMusicTempo;

  /// No description provided for @dawInsertMusicConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add to the timeline'**
  String get dawInsertMusicConfirm;

  /// No description provided for @musicPickerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that. Try a composer\'s name, or part of a title.'**
  String get musicPickerNoMatch;

  /// No description provided for @musicPickerCatalogFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the catalog.'**
  String get musicPickerCatalogFailed;

  /// No description provided for @dawAddClip.
  ///
  /// In en, this message translates to:
  /// **'Add clip'**
  String get dawAddClip;

  /// No description provided for @dawAddToTimeline.
  ///
  /// In en, this message translates to:
  /// **'Add to timeline'**
  String get dawAddToTimeline;

  /// No description provided for @dawAddFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'From Sound Library'**
  String get dawAddFromLibrary;

  /// No description provided for @dawImportAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Import audio file'**
  String get dawImportAudioFile;

  /// No description provided for @dawAddFx.
  ///
  /// In en, this message translates to:
  /// **'Generate FX (Sound Lab)'**
  String get dawAddFx;

  /// No description provided for @dawAddVoice.
  ///
  /// In en, this message translates to:
  /// **'Shape a voice (Voice Lab)'**
  String get dawAddVoice;

  /// No description provided for @dawExtractSample.
  ///
  /// In en, this message translates to:
  /// **'Extract from module / pack'**
  String get dawExtractSample;

  /// No description provided for @dawAddFromCatalog.
  ///
  /// In en, this message translates to:
  /// **'From assets catalog'**
  String get dawAddFromCatalog;

  /// No description provided for @dawTrackInstrument.
  ///
  /// In en, this message translates to:
  /// **'Track instrument…'**
  String get dawTrackInstrument;

  /// No description provided for @dawEffect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get dawEffect;

  /// No description provided for @dawEffectNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get dawEffectNone;

  /// No description provided for @dawEffectReverb.
  ///
  /// In en, this message translates to:
  /// **'Reverb'**
  String get dawEffectReverb;

  /// No description provided for @dawEffectEcho.
  ///
  /// In en, this message translates to:
  /// **'Echo'**
  String get dawEffectEcho;

  /// No description provided for @dawVoiceShaping.
  ///
  /// In en, this message translates to:
  /// **'Voice Shaping'**
  String get dawVoiceShaping;

  /// No description provided for @dawEffectVoiceChipmunk.
  ///
  /// In en, this message translates to:
  /// **'Chipmunk'**
  String get dawEffectVoiceChipmunk;

  /// No description provided for @dawEffectVoiceDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get dawEffectVoiceDeep;

  /// No description provided for @dawEffectVoiceRobot.
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get dawEffectVoiceRobot;

  /// No description provided for @dawEffectVoiceRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get dawEffectVoiceRadio;

  /// No description provided for @dawInstrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get dawInstrument;

  /// No description provided for @dawOpenInEditor.
  ///
  /// In en, this message translates to:
  /// **'Open in editor'**
  String get dawOpenInEditor;

  /// No description provided for @scoreRouterTitle.
  ///
  /// In en, this message translates to:
  /// **'Open this music in…'**
  String get scoreRouterTitle;

  /// No description provided for @dawInstrumentDefault.
  ///
  /// In en, this message translates to:
  /// **'Default sound'**
  String get dawInstrumentDefault;

  /// No description provided for @dawInstrumentSet.
  ///
  /// In en, this message translates to:
  /// **'Voiced through {name}'**
  String dawInstrumentSet(String name);

  /// No description provided for @dawEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your tracks are ready — tap Add clip to drop in a beat, a tune, a sample or an effect, then press play.'**
  String get dawEmpty;

  /// No description provided for @dawSend.
  ///
  /// In en, this message translates to:
  /// **'To Audio Editor'**
  String get dawSend;

  /// No description provided for @dawSent.
  ///
  /// In en, this message translates to:
  /// **'Added to the Audio Editor'**
  String get dawSent;

  /// No description provided for @drumkitBars.
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get drumkitBars;

  /// No description provided for @drumkitSounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get drumkitSounds;

  /// No description provided for @drumkitDefaultSound.
  ///
  /// In en, this message translates to:
  /// **'Default drum'**
  String get drumkitDefaultSound;

  /// No description provided for @drumkitChangeSound.
  ///
  /// In en, this message translates to:
  /// **'Change sound'**
  String get drumkitChangeSound;

  /// No description provided for @drumkitDone.
  ///
  /// In en, this message translates to:
  /// **'Done — send back to Loop Studio'**
  String get drumkitDone;

  /// No description provided for @loopMixerEditDrumsInKit.
  ///
  /// In en, this message translates to:
  /// **'Edit drums on the Drum Kit pads'**
  String get loopMixerEditDrumsInKit;

  /// No description provided for @drumkitResetSound.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get drumkitResetSound;

  /// No description provided for @drumkitSoundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That voice needs its SoundFont loaded first'**
  String get drumkitSoundUnavailable;

  /// No description provided for @drumkitPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get drumkitPresets;

  /// No description provided for @drumkitPresetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a groove'**
  String get drumkitPresetsTitle;

  /// No description provided for @beatShare.
  ///
  /// In en, this message translates to:
  /// **'Share beat'**
  String get beatShare;

  /// No description provided for @beatLoadShared.
  ///
  /// In en, this message translates to:
  /// **'Load shared'**
  String get beatLoadShared;

  /// No description provided for @beatShared.
  ///
  /// In en, this message translates to:
  /// **'Beat shared — load it in the Loop Mixer, Tracker or Looper'**
  String get beatShared;

  /// No description provided for @beatLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded the shared beat'**
  String get beatLoaded;

  /// No description provided for @tuneShare.
  ///
  /// In en, this message translates to:
  /// **'Copy tune'**
  String get tuneShare;

  /// No description provided for @tuneLoadShared.
  ///
  /// In en, this message translates to:
  /// **'Paste tune'**
  String get tuneLoadShared;

  /// No description provided for @tuneShared.
  ///
  /// In en, this message translates to:
  /// **'Tune copied — paste it in the Loop Mixer, Tracker or another editor'**
  String get tuneShared;

  /// No description provided for @tuneLoaded.
  ///
  /// In en, this message translates to:
  /// **'Pasted the copied tune'**
  String get tuneLoaded;

  /// No description provided for @dawBpm.
  ///
  /// In en, this message translates to:
  /// **'{n} BPM'**
  String dawBpm(int n);

  /// No description provided for @dawTempoUp.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get dawTempoUp;

  /// No description provided for @dawTempoDown.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get dawTempoDown;

  /// No description provided for @dawAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add track'**
  String get dawAddTrack;

  /// No description provided for @dawLaneToTracker.
  ///
  /// In en, this message translates to:
  /// **'Open lane in Advanced Tracker…'**
  String get dawLaneToTracker;

  /// No description provided for @dawLaneCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Open a copy of this lane?'**
  String get dawLaneCopyTitle;

  /// No description provided for @dawLaneCopyLosses.
  ///
  /// In en, this message translates to:
  /// **'Tracker will play one stereo sample from time zero. Gaps, trims and automation are baked in. Sends and master effects are rendered with this lane alone, without the mix limiter. Levels may change.\n\nClips, notes, routing and tempo changes won’t be editable. The grid uses the rounded starting tempo and may add silence at the end. The original lane stays here.'**
  String get dawLaneCopyLosses;

  /// No description provided for @dawLaneOpenCopy.
  ///
  /// In en, this message translates to:
  /// **'Open copy'**
  String get dawLaneOpenCopy;

  /// No description provided for @dawLaneNewScore.
  ///
  /// In en, this message translates to:
  /// **'New score clip…'**
  String get dawLaneNewScore;

  /// No description provided for @dawLaneCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t render this lane. Check for silence or shorten the lane.'**
  String get dawLaneCopyFailed;

  /// No description provided for @dawTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get dawTrackTitle;

  /// No description provided for @dawTrackName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dawTrackName;

  /// No description provided for @dawRenameTrack.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get dawRenameTrack;

  /// No description provided for @dawRemoveTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove track'**
  String get dawRemoveTrack;

  /// No description provided for @dawRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get dawRename;

  /// No description provided for @dawCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dawCancel;

  /// No description provided for @dawSaveProject.
  ///
  /// In en, this message translates to:
  /// **'Save project'**
  String get dawSaveProject;

  /// No description provided for @dawOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get dawOpenProject;

  /// No description provided for @dawProjectSaved.
  ///
  /// In en, this message translates to:
  /// **'Project saved'**
  String get dawProjectSaved;

  /// No description provided for @dawProjectSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the project'**
  String get dawProjectSaveFailed;

  /// No description provided for @dawProjectOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the project'**
  String get dawProjectOpenFailed;

  /// No description provided for @dawMergeAll.
  ///
  /// In en, this message translates to:
  /// **'Merge all'**
  String get dawMergeAll;

  /// No description provided for @dawMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged into one audio take'**
  String get dawMerged;

  /// No description provided for @dawDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get dawDuplicate;

  /// No description provided for @dawSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get dawSplit;

  /// No description provided for @dawReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get dawReverse;

  /// No description provided for @dawNormalize.
  ///
  /// In en, this message translates to:
  /// **'Normalize'**
  String get dawNormalize;

  /// No description provided for @dawInvertPhase.
  ///
  /// In en, this message translates to:
  /// **'Invert phase'**
  String get dawInvertPhase;

  /// No description provided for @dawRemoveDc.
  ///
  /// In en, this message translates to:
  /// **'Remove DC offset'**
  String get dawRemoveDc;

  /// No description provided for @dawTrimSilence.
  ///
  /// In en, this message translates to:
  /// **'Trim silence'**
  String get dawTrimSilence;

  /// No description provided for @dawAmplify.
  ///
  /// In en, this message translates to:
  /// **'Amplify…'**
  String get dawAmplify;

  /// No description provided for @dawAmplifyApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get dawAmplifyApply;

  /// No description provided for @dawRangeEdit.
  ///
  /// In en, this message translates to:
  /// **'Range Edit'**
  String get dawRangeEdit;

  /// No description provided for @dawRangeSilence.
  ///
  /// In en, this message translates to:
  /// **'Silence range'**
  String get dawRangeSilence;

  /// No description provided for @dawRangeCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop to range'**
  String get dawRangeCrop;

  /// No description provided for @dawStatsClipping.
  ///
  /// In en, this message translates to:
  /// **'clipping!'**
  String get dawStatsClipping;

  /// No description provided for @dawGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate…'**
  String get dawGenerate;

  /// No description provided for @dawFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get dawFrequency;

  /// No description provided for @dawLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get dawLength;

  /// No description provided for @dawLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get dawLevel;

  /// No description provided for @dawShapeSine.
  ///
  /// In en, this message translates to:
  /// **'Sine tone'**
  String get dawShapeSine;

  /// No description provided for @dawShapeSquare.
  ///
  /// In en, this message translates to:
  /// **'Square tone'**
  String get dawShapeSquare;

  /// No description provided for @dawShapeSaw.
  ///
  /// In en, this message translates to:
  /// **'Sawtooth tone'**
  String get dawShapeSaw;

  /// No description provided for @dawShapeTriangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle tone'**
  String get dawShapeTriangle;

  /// No description provided for @dawShapeWhiteNoise.
  ///
  /// In en, this message translates to:
  /// **'White noise'**
  String get dawShapeWhiteNoise;

  /// No description provided for @dawShapePinkNoise.
  ///
  /// In en, this message translates to:
  /// **'Pink noise'**
  String get dawShapePinkNoise;

  /// No description provided for @dawShapeSilence.
  ///
  /// In en, this message translates to:
  /// **'Silence'**
  String get dawShapeSilence;

  /// No description provided for @dawZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get dawZoomIn;

  /// No description provided for @dawZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get dawZoomOut;

  /// No description provided for @dawZoomFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get dawZoomFit;

  /// No description provided for @dawMarkers.
  ///
  /// In en, this message translates to:
  /// **'Markers'**
  String get dawMarkers;

  /// No description provided for @dawAddMarker.
  ///
  /// In en, this message translates to:
  /// **'Add marker'**
  String get dawAddMarker;

  /// No description provided for @dawMarkerName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dawMarkerName;

  /// No description provided for @dawPreviousMarker.
  ///
  /// In en, this message translates to:
  /// **'Previous marker'**
  String get dawPreviousMarker;

  /// No description provided for @dawNextMarker.
  ///
  /// In en, this message translates to:
  /// **'Next marker'**
  String get dawNextMarker;

  /// No description provided for @dawClearMarkers.
  ///
  /// In en, this message translates to:
  /// **'Clear all markers'**
  String get dawClearMarkers;

  /// No description provided for @dawDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get dawDelete;

  /// No description provided for @dawClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dawClose;

  /// No description provided for @dawMoveToLane.
  ///
  /// In en, this message translates to:
  /// **'Move to lane'**
  String get dawMoveToLane;

  /// No description provided for @dawCurveHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a point to shape the curve · tap to add · hold to remove'**
  String get dawCurveHint;

  /// No description provided for @dawExportBlocked.
  ///
  /// In en, this message translates to:
  /// **'Cannot export'**
  String get dawExportBlocked;

  /// No description provided for @licenseCannotExport.
  ///
  /// In en, this message translates to:
  /// **'Cannot export'**
  String get licenseCannotExport;

  /// No description provided for @licenseTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Licence terms'**
  String get licenseTermsTitle;

  /// No description provided for @licenseCannotInclude.
  ///
  /// In en, this message translates to:
  /// **'Cannot be included'**
  String get licenseCannotInclude;

  /// No description provided for @licenseAgreeAndExport.
  ///
  /// In en, this message translates to:
  /// **'Agree and export'**
  String get licenseAgreeAndExport;

  /// No description provided for @dawExportFullMix.
  ///
  /// In en, this message translates to:
  /// **'Full mix'**
  String get dawExportFullMix;

  /// No description provided for @dawExportStemsAll.
  ///
  /// In en, this message translates to:
  /// **'All as stems'**
  String get dawExportStemsAll;

  /// No description provided for @dawExportStemsSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected as stems'**
  String get dawExportStemsSelected;

  /// No description provided for @dawExportTrackOnly.
  ///
  /// In en, this message translates to:
  /// **'Only: {track}'**
  String dawExportTrackOnly(String track);

  /// No description provided for @dawSpectrogram.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get dawSpectrogram;

  /// No description provided for @dawSpectrogramEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show'**
  String get dawSpectrogramEmpty;

  /// No description provided for @dawRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get dawRecord;

  /// No description provided for @dawRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get dawRecording;

  /// No description provided for @dawRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t record — check the microphone'**
  String get dawRecordFailed;

  /// No description provided for @dawSlower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get dawSlower;

  /// No description provided for @dawFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get dawFaster;

  /// No description provided for @dawFreeze.
  ///
  /// In en, this message translates to:
  /// **'Freeze to audio'**
  String get dawFreeze;

  /// No description provided for @dawFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen to an audio take'**
  String get dawFrozen;

  /// No description provided for @dawEditHistory.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get dawEditHistory;

  /// No description provided for @dawUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get dawUndo;

  /// No description provided for @dawRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get dawRedo;

  /// No description provided for @dawGain.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get dawGain;

  /// No description provided for @dawFadeIn.
  ///
  /// In en, this message translates to:
  /// **'Fade in'**
  String get dawFadeIn;

  /// No description provided for @dawTrimStart.
  ///
  /// In en, this message translates to:
  /// **'Trim start'**
  String get dawTrimStart;

  /// No description provided for @dawTrimEnd.
  ///
  /// In en, this message translates to:
  /// **'Trim end'**
  String get dawTrimEnd;

  /// No description provided for @dawFadeOut.
  ///
  /// In en, this message translates to:
  /// **'Fade out'**
  String get dawFadeOut;

  /// No description provided for @dawRemoveClip.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get dawRemoveClip;

  /// No description provided for @dawLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get dawLoop;

  /// No description provided for @dawSnap.
  ///
  /// In en, this message translates to:
  /// **'Snap to grid'**
  String get dawSnap;

  /// No description provided for @dawHelpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get dawHelpTooltip;

  /// No description provided for @dawHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio Editor guide'**
  String get dawHelpTitle;

  /// No description provided for @dawHelpIntro.
  ///
  /// In en, this message translates to:
  /// **'The Audio Editor is a multitrack studio: stack clips on lanes, shape them, add effects, then play or export. Tap any clip to edit it.'**
  String get dawHelpIntro;

  /// No description provided for @dawHelpToolbarTitle.
  ///
  /// In en, this message translates to:
  /// **'Top toolbar'**
  String get dawHelpToolbarTitle;

  /// No description provided for @dawHelpToolbarBody.
  ///
  /// In en, this message translates to:
  /// **'Undo and redo every edit. With clips selected, copy, cut, paste at the playhead, or delete them across lanes. Play or stop, toggle Loop, toggle Snap to grid, export the mix, or clear everything. Generate… builds a fresh tone, noise or silence clip on its own lane, and the zoom buttons stretch or squeeze the timeline (Fit shows the whole arrangement at once). If you mark a range while Loop is on, playback loops just that selection instead of the whole arrangement.'**
  String get dawHelpToolbarBody;

  /// No description provided for @dawHelpBuildTitle.
  ///
  /// In en, this message translates to:
  /// **'Building a track'**
  String get dawHelpBuildTitle;

  /// No description provided for @dawHelpBuildBody.
  ///
  /// In en, this message translates to:
  /// **'Use Add clip to drop in a sound: a sample from the Sound Library, an imported audio file, a song or score (Add music), a sample lifted from a module or pack, or a ready-made beat or groove. Add track makes a new lane; drag a clip along a lane to move it in time.'**
  String get dawHelpBuildBody;

  /// No description provided for @dawHelpClipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Editing a clip'**
  String get dawHelpClipsTitle;

  /// No description provided for @dawHelpClipsBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a clip to open its inspector: set volume, fade in and out, trim the start and end, then Split at the playhead, Duplicate, Reverse, change speed (Slower or Faster), Crossfade into the next clip, Freeze to a plain audio take, or Remove it. Use the small check on a clip to select several for batch actions.'**
  String get dawHelpClipsBody;

  /// No description provided for @dawHelpFxTitle.
  ///
  /// In en, this message translates to:
  /// **'Effects and mixing'**
  String get dawHelpFxTitle;

  /// No description provided for @dawHelpFxBody.
  ///
  /// In en, this message translates to:
  /// **'Effects live in chains at four scopes: a single clip, a whole track, a bus, or the master output. Add effects like Reverb, Delay, Compressor, Gate, Chorus, Pan or Gain, and automate any control with breakpoints over time. Each track has its own volume and pan.'**
  String get dawHelpFxBody;

  /// No description provided for @dawHelpRoundTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked editors'**
  String get dawHelpRoundTripTitle;

  /// No description provided for @dawHelpRoundTripBody.
  ///
  /// In en, this message translates to:
  /// **'A music clip (shown with a note badge) stays linked to the notation editors. Open in editor takes it to the Score or Tab Workshop; when you Send to Audio Editor there, it updates this same clip in place. You can also send it one way to the Advanced Tracker.'**
  String get dawHelpRoundTripBody;

  /// No description provided for @dawHelpShortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get dawHelpShortcutsTitle;

  /// No description provided for @dawHelpShortcutsBody.
  ///
  /// In en, this message translates to:
  /// **'On a keyboard: Space plays or stops; Delete removes the selected clips.'**
  String get dawHelpShortcutsBody;

  /// No description provided for @helpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Help for this screen'**
  String get helpTooltip;

  /// No description provided for @helpHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting around'**
  String get helpHomeTitle;

  /// No description provided for @helpHomeBody.
  ///
  /// In en, this message translates to:
  /// **'• Learn: each game card teaches one skill.\n• Create: Score Workshop, Tab Workshop, Tracker, Loop Studio and the Audio Editor open from the authoring menu (piano icon).\n• Tools: Transcribe, Tuner, Sound Lab, Library and the Song Book sit alongside them.\n• The ? on any screen explains that screen; this one explains the app.'**
  String get helpHomeBody;

  /// No description provided for @helpTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Guitar Tab'**
  String get helpTabTitle;

  /// No description provided for @helpTabBody.
  ///
  /// In en, this message translates to:
  /// **'• Tap a fret cell and type a fret number, or use the on-screen keypad.\n• The duration strip sets the note length; letters add notes at the caret.\n• Patterns and Chords insert ready-made material.\n• Tuning and Capo change what each string sounds.\n• Mic captures a performance onto the grid.\n• Notation shows the staff above the tab; Export saves MusicXML, MIDI or PDF.'**
  String get helpTabBody;

  /// No description provided for @helpTranscribeTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get helpTranscribeTitle;

  /// No description provided for @helpTranscribeBody.
  ///
  /// In en, this message translates to:
  /// **'• Import an audio file or record from the microphone.\n• Monophonic suits one line or a voice; Polyphonic suits chords and piano.\n• The engine list is the model: CREPE/RMVPE track pitch, Basic Pitch/MT3/CrispASR find notes.\n• Defaults are a good start; the first use of a model may download it.\n• Open the result in the Score or Tab Workshop to edit.'**
  String get helpTranscribeBody;

  /// No description provided for @helpPracticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice with your song'**
  String get helpPracticeTitle;

  /// No description provided for @helpPracticeBody.
  ///
  /// In en, this message translates to:
  /// **'• Pick a song; the app separates it into stems (vocals, drums, bass, other).\n• Choose a separator: faster, or higher quality.\n• Mute or solo stems, loop a section, and slow it down.\n• Songs longer than 10 minutes are refused on phones to bound memory.'**
  String get helpPracticeBody;

  /// No description provided for @helpTrackerTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get helpTrackerTitle;

  /// No description provided for @helpTrackerBody.
  ///
  /// In en, this message translates to:
  /// **'• Rows are time; the columns are channels.\n• In the note column type A–G then an octave digit.\n• Instrument column: the instrument-pool number. Effect column: command + 2 hex digits.\n• Long-press a cell or a column header for the block and channel menus.\n• Space plays from the cursor; the toolbar sets tempo and edit step.'**
  String get helpTrackerBody;

  /// No description provided for @helpPerformTitle.
  ///
  /// In en, this message translates to:
  /// **'Perform'**
  String get helpPerformTitle;

  /// No description provided for @helpPerformBody.
  ///
  /// In en, this message translates to:
  /// **'• The transport plays, pauses and records.\n• The counter shows bars and beats.\n• Record captures what you play; stop ends the take.\n• Balance parts in the mixer before recording.'**
  String get helpPerformBody;

  /// No description provided for @helpChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Chart editor'**
  String get helpChartTitle;

  /// No description provided for @helpChartBody.
  ///
  /// In en, this message translates to:
  /// **'• One bar sits between each |; two chords split a bar.\n• % or an empty bar holds the previous chord.\n• [A] starts a section; [A] x2 repeats it.\n• The key menu sets the key; transpose moves the whole chart.\n• Practice loop plays the chart with the backing band.'**
  String get helpChartBody;

  /// No description provided for @helpSoundLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound Lab'**
  String get helpSoundLabTitle;

  /// No description provided for @helpSoundLabBody.
  ///
  /// In en, this message translates to:
  /// **'• Pick a voice or sample, then shape it with the controls.\n• Preview plays the current sound.\n• Save to My Instruments to reuse it in scores and loops.'**
  String get helpSoundLabBody;

  /// No description provided for @helpVoiceLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Lab'**
  String get helpVoiceLabTitle;

  /// No description provided for @helpVoiceLabBody.
  ///
  /// In en, this message translates to:
  /// **'• Choose a neural voice; the first use downloads a small model.\n• Enter text and preview it through the selected voice.\n• Speed and pitch change the delivery.\n• Save a voice for lessons and narration.'**
  String get helpVoiceLabBody;

  /// No description provided for @helpSongBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Song Book'**
  String get helpSongBookTitle;

  /// No description provided for @helpSongBookBody.
  ///
  /// In en, this message translates to:
  /// **'• Tap a song to play it.\n• Choose Edit a copy beside a built-in piece or in a saved song’s ⋮ menu. Save creates a new entry.\n• Use the school icon to find teaching scores by title or melody.\n• Share MusicXML or MXL files to keep credits with the parts.'**
  String get helpSongBookBody;

  /// No description provided for @helpLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get helpLibraryTitle;

  /// No description provided for @helpLibraryBody.
  ///
  /// In en, this message translates to:
  /// **'• Browse bundled songs, exercises and soundfonts.\n• Filter by source or tag.\n• Tap an item to preview and open it.\n• Licence notes explain what you may share.'**
  String get helpLibraryBody;

  /// No description provided for @helpMixerTitle.
  ///
  /// In en, this message translates to:
  /// **'Mixer'**
  String get helpMixerTitle;

  /// No description provided for @helpMixerBody.
  ///
  /// In en, this message translates to:
  /// **'• Each track has level and pan.\n• Buses group tracks; sends feed effects.\n• Master sets the final level.\n• Solo and mute isolate a part.'**
  String get helpMixerBody;

  /// No description provided for @helpSetlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Setlist'**
  String get helpSetlistTitle;

  /// No description provided for @helpSetlistBody.
  ///
  /// In en, this message translates to:
  /// **'• Add songs in playing order.\n• Drag to reorder.\n• Start begins the set; the next song advances at the end.\n• The set length estimates the timing.'**
  String get helpSetlistBody;

  /// No description provided for @helpGigTitle.
  ///
  /// In en, this message translates to:
  /// **'Gig mode'**
  String get helpGigTitle;

  /// No description provided for @helpGigBody.
  ///
  /// In en, this message translates to:
  /// **'• Large, legible controls for the stage.\n• Swipe or tap to move between songs.\n• Auto-advance follows the setlist.\n• The screen stays awake while active.'**
  String get helpGigBody;

  /// No description provided for @helpTunerTitle.
  ///
  /// In en, this message translates to:
  /// **'Tuner'**
  String get helpTunerTitle;

  /// No description provided for @helpTunerBody.
  ///
  /// In en, this message translates to:
  /// **'• Set A4 and choose how many cents count as in tune.\n• Pick a string, then tap Play tone to hear it. Without a selected string you hear A4.\n• Listening pauses during the tone and resumes afterward.\n• The graph shows the last five seconds. The percentage counts detected pitches only.'**
  String get helpTunerBody;

  /// No description provided for @helpSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample Extractor'**
  String get helpSampleTitle;

  /// No description provided for @helpSampleBody.
  ///
  /// In en, this message translates to:
  /// **'• Load a song or a sample.\n• Drag the handles to set start and end.\n• Loop previews the selection.\n• Save writes a new sample or soundfont entry.'**
  String get helpSampleBody;

  /// No description provided for @helpImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get helpImportTitle;

  /// No description provided for @helpImportBody.
  ///
  /// In en, this message translates to:
  /// **'• Pick a file: MusicXML, MIDI, ABC, MuseScore, GP, LilyPond and more.\n• Photos of scores use OMR, which downloads a model on first use.\n• Licensed material is marked; export rules are shown.\n• The result opens in the Score or Tab Workshop.'**
  String get helpImportBody;

  /// No description provided for @dawClipLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked to editor'**
  String get dawClipLinked;

  /// No description provided for @dawClipLinkedHint.
  ///
  /// In en, this message translates to:
  /// **'Edits sent back from the Score or Tab editor update this clip in place.'**
  String get dawClipLinkedHint;

  /// No description provided for @dawCopyClips.
  ///
  /// In en, this message translates to:
  /// **'Copy selected clips'**
  String get dawCopyClips;

  /// No description provided for @dawCutClips.
  ///
  /// In en, this message translates to:
  /// **'Cut selected clips'**
  String get dawCutClips;

  /// No description provided for @dawPasteClips.
  ///
  /// In en, this message translates to:
  /// **'Paste clips at playhead'**
  String get dawPasteClips;

  /// No description provided for @dawDeleteClips.
  ///
  /// In en, this message translates to:
  /// **'Delete selected clips'**
  String get dawDeleteClips;

  /// No description provided for @dawMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get dawMoreActions;

  /// No description provided for @drumkitTitle.
  ///
  /// In en, this message translates to:
  /// **'Drum Kit'**
  String get drumkitTitle;

  /// No description provided for @drumkitRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get drumkitRecord;

  /// No description provided for @drumkitStopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get drumkitStopRecording;

  /// No description provided for @drumkitBeatbox.
  ///
  /// In en, this message translates to:
  /// **'Beatbox'**
  String get drumkitBeatbox;

  /// No description provided for @drumkitStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get drumkitStopListening;

  /// No description provided for @drumkitBeatboxNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing heard — try beatboxing louder.'**
  String get drumkitBeatboxNothing;

  /// No description provided for @drumkitSave.
  ///
  /// In en, this message translates to:
  /// **'Save to Song Book'**
  String get drumkitSave;

  /// No description provided for @drumkitExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get drumkitExport;

  /// No description provided for @drumkitSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your beat'**
  String get drumkitSaveTitle;

  /// No description provided for @drumkitDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My beat'**
  String get drumkitDefaultName;

  /// No description provided for @drumkitSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to the Song Book'**
  String get drumkitSaved;

  /// No description provided for @drumkitStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get drumkitStraight;

  /// No description provided for @drumkitSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get drumkitSwing;

  /// No description provided for @drumkitKick.
  ///
  /// In en, this message translates to:
  /// **'Kick'**
  String get drumkitKick;

  /// No description provided for @drumkitSnare.
  ///
  /// In en, this message translates to:
  /// **'Snare'**
  String get drumkitSnare;

  /// No description provided for @drumkitHat.
  ///
  /// In en, this message translates to:
  /// **'Hi-hat'**
  String get drumkitHat;

  /// No description provided for @drumkitOpenHat.
  ///
  /// In en, this message translates to:
  /// **'Open hat'**
  String get drumkitOpenHat;

  /// No description provided for @drumkitClap.
  ///
  /// In en, this message translates to:
  /// **'Clap'**
  String get drumkitClap;

  /// No description provided for @drumkitTom.
  ///
  /// In en, this message translates to:
  /// **'Tom'**
  String get drumkitTom;

  /// No description provided for @drumkitRim.
  ///
  /// In en, this message translates to:
  /// **'Rim'**
  String get drumkitRim;

  /// No description provided for @drumkitCowbell.
  ///
  /// In en, this message translates to:
  /// **'Cowbell'**
  String get drumkitCowbell;

  /// No description provided for @drumkitCrash.
  ///
  /// In en, this message translates to:
  /// **'Crash'**
  String get drumkitCrash;

  /// No description provided for @drumkitRide.
  ///
  /// In en, this message translates to:
  /// **'Ride'**
  String get drumkitRide;

  /// No description provided for @drumkitLowTom.
  ///
  /// In en, this message translates to:
  /// **'Low tom'**
  String get drumkitLowTom;

  /// No description provided for @drumkitHighTom.
  ///
  /// In en, this message translates to:
  /// **'High tom'**
  String get drumkitHighTom;

  /// No description provided for @tabWorkshopTitle.
  ///
  /// In en, this message translates to:
  /// **'Guitar Tab'**
  String get tabWorkshopTitle;

  /// No description provided for @tabImport.
  ///
  /// In en, this message translates to:
  /// **'Open a file'**
  String get tabImport;

  /// No description provided for @tabRig.
  ///
  /// In en, this message translates to:
  /// **'Guitar rig'**
  String get tabRig;

  /// No description provided for @tabRigNone.
  ///
  /// In en, this message translates to:
  /// **'Clean (no effects)'**
  String get tabRigNone;

  /// No description provided for @tabRigHint.
  ///
  /// In en, this message translates to:
  /// **'Effects for this track only — a rhythm part can crunch while the lead fuzzes.'**
  String get tabRigHint;

  /// No description provided for @tabMenu.
  ///
  /// In en, this message translates to:
  /// **'Tab editor menu'**
  String get tabMenu;

  /// No description provided for @tabTuning.
  ///
  /// In en, this message translates to:
  /// **'Tuning'**
  String get tabTuning;

  /// No description provided for @tabCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo'**
  String get tabCapo;

  /// No description provided for @tabShowStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard notation'**
  String get tabShowStandard;

  /// No description provided for @tabTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get tabTempo;

  /// No description provided for @tabMic.
  ///
  /// In en, this message translates to:
  /// **'Play it in (microphone)'**
  String get tabMic;

  /// No description provided for @tabMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is needed'**
  String get tabMicDenied;

  /// No description provided for @tabMicFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the microphone'**
  String get tabMicFailed;

  /// No description provided for @tabTracks.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get tabTracks;

  /// No description provided for @tabAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add track'**
  String get tabAddTrack;

  /// No description provided for @tabRemoveTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove track'**
  String get tabRemoveTrack;

  /// No description provided for @tabOpenSongBook.
  ///
  /// In en, this message translates to:
  /// **'Open from Song Book'**
  String get tabOpenSongBook;

  /// No description provided for @tabOpenWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Open in Score Workshop'**
  String get tabOpenWorkshop;

  /// No description provided for @soundLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound Lab'**
  String get soundLabTitle;

  /// No description provided for @soundLabPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get soundLabPlay;

  /// No description provided for @soundLabExport.
  ///
  /// In en, this message translates to:
  /// **'Export WAV'**
  String get soundLabExport;

  /// No description provided for @soundLabShare.
  ///
  /// In en, this message translates to:
  /// **'Copy share code'**
  String get soundLabShare;

  /// No description provided for @soundLabRandomize.
  ///
  /// In en, this message translates to:
  /// **'Randomize'**
  String get soundLabRandomize;

  /// No description provided for @soundLabMutate.
  ///
  /// In en, this message translates to:
  /// **'Mutate'**
  String get soundLabMutate;

  /// No description provided for @soundLabSetA.
  ///
  /// In en, this message translates to:
  /// **'Snapshot A'**
  String get soundLabSetA;

  /// No description provided for @soundLabSetB.
  ///
  /// In en, this message translates to:
  /// **'Snapshot B'**
  String get soundLabSetB;

  /// No description provided for @soundLabMorphHint.
  ///
  /// In en, this message translates to:
  /// **'Snapshot two sounds into A and B to blend between them.'**
  String get soundLabMorphHint;

  /// No description provided for @soundLabCopied.
  ///
  /// In en, this message translates to:
  /// **'Share code copied'**
  String get soundLabCopied;

  /// No description provided for @soundLabExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get soundLabExportFailed;

  /// No description provided for @soundLabSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String soundLabSavedTo(String path);

  /// No description provided for @soundLabSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save…'**
  String get soundLabSaveTitle;

  /// No description provided for @soundLabSaveRecipe.
  ///
  /// In en, this message translates to:
  /// **'Save recipe (My Sounds)'**
  String get soundLabSaveRecipe;

  /// No description provided for @soundLabToSamples.
  ///
  /// In en, this message translates to:
  /// **'Save as sample (My Samples)'**
  String get soundLabToSamples;

  /// No description provided for @soundLabSfxName.
  ///
  /// In en, this message translates to:
  /// **'Sample name'**
  String get soundLabSfxName;

  /// No description provided for @soundLabMyTitle.
  ///
  /// In en, this message translates to:
  /// **'My Sounds'**
  String get soundLabMyTitle;

  /// No description provided for @soundLabSaveName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get soundLabSaveName;

  /// No description provided for @soundLabCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get soundLabCancel;

  /// No description provided for @soundLabSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get soundLabSave;

  /// No description provided for @soundLabDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get soundLabDelete;

  /// No description provided for @soundLabDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Sound {n}'**
  String soundLabDefaultName(int n);

  /// No description provided for @soundLabSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}”'**
  String soundLabSaved(String name);

  /// No description provided for @soundLabMyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved sounds yet. Make one, then tap the bookmark to keep it.'**
  String get soundLabMyEmpty;

  /// No description provided for @soundLabSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get soundLabSquare;

  /// No description provided for @soundLabSaw.
  ///
  /// In en, this message translates to:
  /// **'Saw'**
  String get soundLabSaw;

  /// No description provided for @soundLabSine.
  ///
  /// In en, this message translates to:
  /// **'Sine'**
  String get soundLabSine;

  /// No description provided for @soundLabNoise.
  ///
  /// In en, this message translates to:
  /// **'Noise'**
  String get soundLabNoise;

  /// No description provided for @soundLabPitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get soundLabPitch;

  /// No description provided for @soundLabSlide.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get soundLabSlide;

  /// No description provided for @soundLabAttack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get soundLabAttack;

  /// No description provided for @soundLabHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get soundLabHold;

  /// No description provided for @soundLabFade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get soundLabFade;

  /// No description provided for @soundLabPunch.
  ///
  /// In en, this message translates to:
  /// **'Punch'**
  String get soundLabPunch;

  /// No description provided for @soundLabBuzz.
  ///
  /// In en, this message translates to:
  /// **'Buzz'**
  String get soundLabBuzz;

  /// No description provided for @soundLabWobble.
  ///
  /// In en, this message translates to:
  /// **'Wobble'**
  String get soundLabWobble;

  /// No description provided for @soundLabBright.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get soundLabBright;

  /// No description provided for @soundLabCrunch.
  ///
  /// In en, this message translates to:
  /// **'Crunch'**
  String get soundLabCrunch;

  /// No description provided for @soundLabEcho.
  ///
  /// In en, this message translates to:
  /// **'Echo'**
  String get soundLabEcho;

  /// No description provided for @voiceLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Lab'**
  String get voiceLabTitle;

  /// No description provided for @voiceLabPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get voiceLabPlay;

  /// No description provided for @voiceLabUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get voiceLabUndo;

  /// No description provided for @voiceLabRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get voiceLabRedo;

  /// No description provided for @voiceLabSurprise.
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get voiceLabSurprise;

  /// No description provided for @voiceLabExport.
  ///
  /// In en, this message translates to:
  /// **'Export WAV'**
  String get voiceLabExport;

  /// No description provided for @voiceLabRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get voiceLabRecord;

  /// No description provided for @voiceLabLoad.
  ///
  /// In en, this message translates to:
  /// **'Load audio'**
  String get voiceLabLoad;

  /// No description provided for @voiceLabHint.
  ///
  /// In en, this message translates to:
  /// **'Record your voice or load a sound, then transform it.'**
  String get voiceLabHint;

  /// No description provided for @voiceLabCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get voiceLabCharacter;

  /// No description provided for @voiceLabPitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get voiceLabPitch;

  /// No description provided for @voiceLabSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get voiceLabSpeed;

  /// No description provided for @voiceLabTremolo.
  ///
  /// In en, this message translates to:
  /// **'Wobble'**
  String get voiceLabTremolo;

  /// No description provided for @voiceLabGate.
  ///
  /// In en, this message translates to:
  /// **'Gate'**
  String get voiceLabGate;

  /// No description provided for @voiceLabReverb.
  ///
  /// In en, this message translates to:
  /// **'Reverb'**
  String get voiceLabReverb;

  /// No description provided for @voiceLabAlien.
  ///
  /// In en, this message translates to:
  /// **'Alien'**
  String get voiceLabAlien;

  /// No description provided for @voiceLabCrunch.
  ///
  /// In en, this message translates to:
  /// **'Crunch'**
  String get voiceLabCrunch;

  /// No description provided for @voiceLabEcho.
  ///
  /// In en, this message translates to:
  /// **'Echo'**
  String get voiceLabEcho;

  /// No description provided for @voiceLabNoMic.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is needed'**
  String get voiceLabNoMic;

  /// No description provided for @voiceLabRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t record'**
  String get voiceLabRecordFailed;

  /// No description provided for @voiceLabExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get voiceLabExportFailed;

  /// No description provided for @voiceLabSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String voiceLabSavedTo(String path);

  /// No description provided for @voiceLabSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save to My Samples'**
  String get voiceLabSaveTitle;

  /// No description provided for @voiceLabMyTitle.
  ///
  /// In en, this message translates to:
  /// **'My Samples'**
  String get voiceLabMyTitle;

  /// No description provided for @voiceLabSaveName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get voiceLabSaveName;

  /// No description provided for @voiceLabCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get voiceLabCancel;

  /// No description provided for @voiceLabSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get voiceLabSave;

  /// No description provided for @voiceLabDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get voiceLabDelete;

  /// No description provided for @voiceLabDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Voice {n}'**
  String voiceLabDefaultName(int n);

  /// No description provided for @voiceLabMyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved samples yet. Shape a voice, then tap the bookmark to keep it.'**
  String get voiceLabMyEmpty;

  /// No description provided for @sampleExtractTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample Extractor'**
  String get sampleExtractTitle;

  /// No description provided for @sampleExtractOpen.
  ///
  /// In en, this message translates to:
  /// **'Open modules…'**
  String get sampleExtractOpen;

  /// No description provided for @sampleExtractHint.
  ///
  /// In en, this message translates to:
  /// **'Open one or more tracker modules (.mod, .xm, .s3m, .it) to lift out their samples. You can preview each, export it as a WAV, or add it to My Samples.\n\nUse only files you have the right to reuse — the app makes no licensing claim about a module\'s samples.'**
  String get sampleExtractHint;

  /// No description provided for @sampleExtractCount.
  ///
  /// In en, this message translates to:
  /// **'{n} samples'**
  String sampleExtractCount(int n);

  /// No description provided for @sampleExtractLibrary.
  ///
  /// In en, this message translates to:
  /// **'My Samples: {n}'**
  String sampleExtractLibrary(int n);

  /// No description provided for @sampleExtractMeta.
  ///
  /// In en, this message translates to:
  /// **'{module} · {secs}s'**
  String sampleExtractMeta(String module, String secs);

  /// No description provided for @sampleExtractBrowsePacks.
  ///
  /// In en, this message translates to:
  /// **'Browse free packs'**
  String get sampleExtractBrowsePacks;

  /// No description provided for @samplePackSearch.
  ///
  /// In en, this message translates to:
  /// **'Search instruments…'**
  String get samplePackSearch;

  /// No description provided for @samplePackHint.
  ///
  /// In en, this message translates to:
  /// **'Free instrument sample packs. Only packs whose licence is clearly permissive are listed — anything ambiguous is hidden.'**
  String get samplePackHint;

  /// No description provided for @samplePackEmpty.
  ///
  /// In en, this message translates to:
  /// **'No packs found'**
  String get samplePackEmpty;

  /// No description provided for @mySamplesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Samples'**
  String get mySamplesTitle;

  /// No description provided for @myInstrumentsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Instruments'**
  String get myInstrumentsTitle;

  /// No description provided for @myInstrumentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved instruments yet. Shape a voice and tap “Save as instrument”.'**
  String get myInstrumentsEmpty;

  /// No description provided for @myInstrumentsAudition.
  ///
  /// In en, this message translates to:
  /// **'Play a note'**
  String get myInstrumentsAudition;

  /// No description provided for @myInstrumentsPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get myInstrumentsPlay;

  /// No description provided for @instrumentPlayOctaveDown.
  ///
  /// In en, this message translates to:
  /// **'Octave down'**
  String get instrumentPlayOctaveDown;

  /// No description provided for @instrumentPlayOctaveUp.
  ///
  /// In en, this message translates to:
  /// **'Octave up'**
  String get instrumentPlayOctaveUp;

  /// No description provided for @instrumentPlayHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the keys to play your instrument.'**
  String get instrumentPlayHint;

  /// No description provided for @myInstrumentsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get myInstrumentsDelete;

  /// No description provided for @soundLibraryBrowseCatalog.
  ///
  /// In en, this message translates to:
  /// **'Browse catalog'**
  String get soundLibraryBrowseCatalog;

  /// No description provided for @catalogNotInstallable.
  ///
  /// In en, this message translates to:
  /// **'Install needs the app (samples are cached on your device) — open the source to preview'**
  String get catalogNotInstallable;

  /// No description provided for @catalogInstallInstrument.
  ///
  /// In en, this message translates to:
  /// **'Install instrument'**
  String get catalogInstallInstrument;

  /// No description provided for @catalogInstalling.
  ///
  /// In en, this message translates to:
  /// **'Downloading samples…'**
  String get catalogInstalling;

  /// No description provided for @catalogInstrumentInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed ({n} files)'**
  String catalogInstrumentInstalled(int n);

  /// No description provided for @catalogInstallUnplayable.
  ///
  /// In en, this message translates to:
  /// **'Downloaded, but its samples aren\'t playable yet (FLAC support coming).'**
  String get catalogInstallUnplayable;

  /// No description provided for @catalogKindAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catalogKindAll;

  /// No description provided for @catalogKindSoundFonts.
  ///
  /// In en, this message translates to:
  /// **'SoundFonts'**
  String get catalogKindSoundFonts;

  /// No description provided for @catalogKindInstruments.
  ///
  /// In en, this message translates to:
  /// **'Instruments'**
  String get catalogKindInstruments;

  /// No description provided for @catalogKindSamples.
  ///
  /// In en, this message translates to:
  /// **'Samples'**
  String get catalogKindSamples;

  /// No description provided for @catalogKindModules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get catalogKindModules;

  /// No description provided for @catalogKindSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get catalogKindSongs;

  /// No description provided for @catalogLicenseAll.
  ///
  /// In en, this message translates to:
  /// **'All licences'**
  String get catalogLicenseAll;

  /// No description provided for @catalogOpenInTracker.
  ///
  /// In en, this message translates to:
  /// **'Open in Tracker'**
  String get catalogOpenInTracker;

  /// No description provided for @catalogAudition.
  ///
  /// In en, this message translates to:
  /// **'Audition & pick preset'**
  String get catalogAudition;

  /// No description provided for @catalogAddToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Add to library'**
  String get catalogAddToLibrary;

  /// No description provided for @catalogInsertInAudioTrack.
  ///
  /// In en, this message translates to:
  /// **'Insert in audio track'**
  String get catalogInsertInAudioTrack;

  /// No description provided for @catalogPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get catalogPlay;

  /// No description provided for @catalogOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Source page'**
  String get catalogOpenSource;

  /// No description provided for @catalogAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to your library'**
  String get catalogAdded;

  /// No description provided for @catalogItemCount.
  ///
  /// In en, this message translates to:
  /// **'{n} items'**
  String catalogItemCount(int n);

  /// No description provided for @soundLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound Library'**
  String get soundLibraryTitle;

  /// No description provided for @soundLibraryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get soundLibraryAll;

  /// No description provided for @soundLibraryCatInstruments.
  ///
  /// In en, this message translates to:
  /// **'Instruments'**
  String get soundLibraryCatInstruments;

  /// No description provided for @soundLibraryCatSamples.
  ///
  /// In en, this message translates to:
  /// **'Samples'**
  String get soundLibraryCatSamples;

  /// No description provided for @soundLibraryCatFx.
  ///
  /// In en, this message translates to:
  /// **'FX'**
  String get soundLibraryCatFx;

  /// No description provided for @soundLibraryCatSoundfonts.
  ///
  /// In en, this message translates to:
  /// **'SoundFonts'**
  String get soundLibraryCatSoundfonts;

  /// No description provided for @soundLibraryCatDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get soundLibraryCatDrums;

  /// No description provided for @soundLibraryNewFx.
  ///
  /// In en, this message translates to:
  /// **'New FX'**
  String get soundLibraryNewFx;

  /// No description provided for @soundLibraryFxTitle.
  ///
  /// In en, this message translates to:
  /// **'Generate a sound effect'**
  String get soundLibraryFxTitle;

  /// No description provided for @soundLibraryFxHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a type, then tap Save to add it to your library.'**
  String get soundLibraryFxHint;

  /// No description provided for @soundLibraryAttribution.
  ///
  /// In en, this message translates to:
  /// **'Credit required'**
  String get soundLibraryAttribution;

  /// No description provided for @voiceLabSaveInstrument.
  ///
  /// In en, this message translates to:
  /// **'Save as instrument'**
  String get voiceLabSaveInstrument;

  /// No description provided for @voiceLabInstrumentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}” to My Instruments'**
  String voiceLabInstrumentSaved(String name);

  /// No description provided for @voiceLabMyInstruments.
  ///
  /// In en, this message translates to:
  /// **'My Instruments'**
  String get voiceLabMyInstruments;

  /// No description provided for @mySamplesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved samples yet. Extract some from a module or pack, or save a voice.'**
  String get mySamplesEmpty;

  /// No description provided for @mySamplesCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get mySamplesCredits;

  /// No description provided for @mySamplesClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get mySamplesClose;

  /// No description provided for @mySamplesImport.
  ///
  /// In en, this message translates to:
  /// **'Import file'**
  String get mySamplesImport;

  /// No description provided for @mySamplesImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that audio file.'**
  String get mySamplesImportFailed;

  /// No description provided for @mySamplesPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get mySamplesPreview;

  /// No description provided for @mySamplesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get mySamplesDelete;

  /// No description provided for @sampleExtractPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get sampleExtractPreview;

  /// No description provided for @sampleExtractExport.
  ///
  /// In en, this message translates to:
  /// **'Export WAV'**
  String get sampleExtractExport;

  /// No description provided for @sampleExtractExportFolder.
  ///
  /// In en, this message translates to:
  /// **'Export all to a folder'**
  String get sampleExtractExportFolder;

  /// No description provided for @sampleExtractSavedFolder.
  ///
  /// In en, this message translates to:
  /// **'Saved {n} WAVs to {dir}'**
  String sampleExtractSavedFolder(int n, String dir);

  /// No description provided for @sampleExtractAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to My Samples'**
  String get sampleExtractAdd;

  /// No description provided for @sampleExtractAddAll.
  ///
  /// In en, this message translates to:
  /// **'Add all to My Samples'**
  String get sampleExtractAddAll;

  /// No description provided for @sampleExtractAdded.
  ///
  /// In en, this message translates to:
  /// **'Added “{name}”'**
  String sampleExtractAdded(String name);

  /// No description provided for @sampleExtractAddedAll.
  ///
  /// In en, this message translates to:
  /// **'Added {n} samples'**
  String sampleExtractAddedAll(int n);

  /// No description provided for @sampleExtractFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read: {files}'**
  String sampleExtractFailed(String files);

  /// No description provided for @tabPasteAscii.
  ///
  /// In en, this message translates to:
  /// **'Paste ASCII tab'**
  String get tabPasteAscii;

  /// No description provided for @tabPasteAsciiHint.
  ///
  /// In en, this message translates to:
  /// **'e|--0--3--|\nB|--1-----|\n...'**
  String get tabPasteAsciiHint;

  /// No description provided for @tabSongBookEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your Song Book is empty'**
  String get tabSongBookEmpty;

  /// No description provided for @tabSaveSongBook.
  ///
  /// In en, this message translates to:
  /// **'Save to Song Book'**
  String get tabSaveSongBook;

  /// No description provided for @tabSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{title}”'**
  String tabSaved(String title);

  /// No description provided for @performTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Looper'**
  String get performTitle;

  /// No description provided for @performPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap a loop to start, then stack more on top. Mute or undo layers as you build your jam.'**
  String get performPrompt;

  /// No description provided for @performSeedBeat.
  ///
  /// In en, this message translates to:
  /// **'Beat'**
  String get performSeedBeat;

  /// No description provided for @performSeedBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get performSeedBass;

  /// No description provided for @performSeedChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get performSeedChords;

  /// No description provided for @performSeedMelody.
  ///
  /// In en, this message translates to:
  /// **'Melody'**
  String get performSeedMelody;

  /// No description provided for @performEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a loop above to start your jam!'**
  String get performEmptyHint;

  /// No description provided for @performPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get performPlay;

  /// No description provided for @performStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get performStop;

  /// No description provided for @performUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo layer'**
  String get performUndo;

  /// No description provided for @performRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo layer'**
  String get performRedo;

  /// No description provided for @performClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get performClear;

  /// No description provided for @performPlayIn.
  ///
  /// In en, this message translates to:
  /// **'Play a melody'**
  String get performPlayIn;

  /// No description provided for @performPlayInHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the keys to play your melody — it becomes a new layer.'**
  String get performPlayInHint;

  /// No description provided for @performTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get performTempo;

  /// No description provided for @performKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get performKey;

  /// No description provided for @performLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get performLength;

  /// No description provided for @performFeel.
  ///
  /// In en, this message translates to:
  /// **'Feel'**
  String get performFeel;

  /// No description provided for @performFeelStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get performFeelStraight;

  /// No description provided for @performFeelSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get performFeelSwing;

  /// No description provided for @performBars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bar} other{{count} bars}}'**
  String performBars(int count);

  /// No description provided for @performSing.
  ///
  /// In en, this message translates to:
  /// **'Sing a part'**
  String get performSing;

  /// No description provided for @performBeatbox.
  ///
  /// In en, this message translates to:
  /// **'Beatbox'**
  String get performBeatbox;

  /// No description provided for @performRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… sing or beatbox one bar'**
  String get performRecording;

  /// No description provided for @performCountIn.
  ///
  /// In en, this message translates to:
  /// **'Get ready… {count}'**
  String performCountIn(int count);

  /// No description provided for @performSingNothing.
  ///
  /// In en, this message translates to:
  /// **'I didn\'t hear anything — try again'**
  String get performSingNothing;

  /// No description provided for @performAccent.
  ///
  /// In en, this message translates to:
  /// **'Dynamics'**
  String get performAccent;

  /// No description provided for @performAccentSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get performAccentSoft;

  /// No description provided for @performAccentNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get performAccentNormal;

  /// No description provided for @performAccentLoud.
  ///
  /// In en, this message translates to:
  /// **'Loud'**
  String get performAccentLoud;

  /// No description provided for @performPickSound.
  ///
  /// In en, this message translates to:
  /// **'Pick a sound'**
  String get performPickSound;

  /// No description provided for @performVoiceSample.
  ///
  /// In en, this message translates to:
  /// **'Your sound'**
  String get performVoiceSample;

  /// No description provided for @performVoiceSynth.
  ///
  /// In en, this message translates to:
  /// **'Synth voice'**
  String get performVoiceSynth;

  /// No description provided for @performPlayInBeat.
  ///
  /// In en, this message translates to:
  /// **'Play a beat'**
  String get performPlayInBeat;

  /// No description provided for @performPlayInBeatHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the pads to play a beat — it becomes a new layer.'**
  String get performPlayInBeatHint;

  /// No description provided for @performPadKick.
  ///
  /// In en, this message translates to:
  /// **'Kick'**
  String get performPadKick;

  /// No description provided for @performPadSnare.
  ///
  /// In en, this message translates to:
  /// **'Snare'**
  String get performPadSnare;

  /// No description provided for @performPadHat.
  ///
  /// In en, this message translates to:
  /// **'Hat'**
  String get performPadHat;

  /// No description provided for @performDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get performDone;

  /// No description provided for @performCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get performCancel;

  /// No description provided for @performTapBeat.
  ///
  /// In en, this message translates to:
  /// **'Tap the grid to change the beat'**
  String get performTapBeat;

  /// No description provided for @performTapMelody.
  ///
  /// In en, this message translates to:
  /// **'Tap the grid to change the tune'**
  String get performTapMelody;

  /// No description provided for @performMute.
  ///
  /// In en, this message translates to:
  /// **'Mute layer'**
  String get performMute;

  /// No description provided for @performUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute layer'**
  String get performUnmute;

  /// No description provided for @performDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop!'**
  String get performDrop;

  /// No description provided for @performAudioPath.
  ///
  /// In en, this message translates to:
  /// **'Sound engine'**
  String get performAudioPath;

  /// No description provided for @performAudioAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (best available)'**
  String get performAudioAuto;

  /// No description provided for @performAudioClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get performAudioClassic;

  /// No description provided for @performAudioRealtime.
  ///
  /// In en, this message translates to:
  /// **'Real-time (low latency)'**
  String get performAudioRealtime;

  /// No description provided for @performExport.
  ///
  /// In en, this message translates to:
  /// **'Export / share'**
  String get performExport;

  /// No description provided for @performBounce.
  ///
  /// In en, this message translates to:
  /// **'Send to arranger'**
  String get performBounce;

  /// No description provided for @performBounceMix.
  ///
  /// In en, this message translates to:
  /// **'Whole loop as one clip'**
  String get performBounceMix;

  /// No description provided for @performBounceLayers.
  ///
  /// In en, this message translates to:
  /// **'Each layer as a clip'**
  String get performBounceLayers;

  /// No description provided for @performBounceName.
  ///
  /// In en, this message translates to:
  /// **'Perform loop'**
  String get performBounceName;

  /// No description provided for @performBounceDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saved to My Samples — open the Arranger to use it} other{Saved {count} clips to My Samples — open the Arranger to use them}}'**
  String performBounceDone(int count);

  /// No description provided for @performSceneSave.
  ///
  /// In en, this message translates to:
  /// **'Save scene'**
  String get performSceneSave;

  /// No description provided for @performChainPlay.
  ///
  /// In en, this message translates to:
  /// **'Play scenes'**
  String get performChainPlay;

  /// No description provided for @performChainStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get performChainStop;

  /// No description provided for @performSceneLabel.
  ///
  /// In en, this message translates to:
  /// **'Scene {number} · {active} on'**
  String performSceneLabel(int number, int active);

  /// No description provided for @tabUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get tabUndo;

  /// No description provided for @tabRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get tabRedo;

  /// No description provided for @tabPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get tabPlay;

  /// No description provided for @tabCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in'**
  String get tabCountIn;

  /// No description provided for @tabClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get tabClear;

  /// No description provided for @tabDuration.
  ///
  /// In en, this message translates to:
  /// **'Note length'**
  String get tabDuration;

  /// No description provided for @tabClearCell.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get tabClearCell;

  /// No description provided for @tabAddColumn.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get tabAddColumn;

  /// No description provided for @tabRemoveColumn.
  ///
  /// In en, this message translates to:
  /// **'Remove step'**
  String get tabRemoveColumn;

  /// No description provided for @tabDuplicateBar.
  ///
  /// In en, this message translates to:
  /// **'Duplicate bar'**
  String get tabDuplicateBar;

  /// No description provided for @tabTranspose.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get tabTranspose;

  /// No description provided for @tabTransposeUp.
  ///
  /// In en, this message translates to:
  /// **'Transpose up a semitone'**
  String get tabTransposeUp;

  /// No description provided for @tabTransposeDown.
  ///
  /// In en, this message translates to:
  /// **'Transpose down a semitone'**
  String get tabTransposeDown;

  /// No description provided for @tabTransposeLimit.
  ///
  /// In en, this message translates to:
  /// **'Can\'t transpose further — a note would fall off the fretboard.'**
  String get tabTransposeLimit;

  /// No description provided for @tabTechnique.
  ///
  /// In en, this message translates to:
  /// **'Technique'**
  String get tabTechnique;

  /// No description provided for @tabTechHammer.
  ///
  /// In en, this message translates to:
  /// **'H/P'**
  String get tabTechHammer;

  /// No description provided for @tabTechSlide.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get tabTechSlide;

  /// No description provided for @tabTechBend.
  ///
  /// In en, this message translates to:
  /// **'Bend'**
  String get tabTechBend;

  /// No description provided for @tabTechVibrato.
  ///
  /// In en, this message translates to:
  /// **'Vibrato'**
  String get tabTechVibrato;

  /// No description provided for @tabTechDead.
  ///
  /// In en, this message translates to:
  /// **'Dead ✕'**
  String get tabTechDead;

  /// No description provided for @tabTechGhost.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get tabTechGhost;

  /// No description provided for @tabTechHarmonic.
  ///
  /// In en, this message translates to:
  /// **'Harmonic'**
  String get tabTechHarmonic;

  /// No description provided for @tabChord.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get tabChord;

  /// No description provided for @tabChordPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a chord'**
  String get tabChordPick;

  /// No description provided for @tabChordNone.
  ///
  /// In en, this message translates to:
  /// **'No chord'**
  String get tabChordNone;

  /// No description provided for @tabPattern.
  ///
  /// In en, this message translates to:
  /// **'Insert…'**
  String get tabPattern;

  /// No description provided for @tabPatternChord.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get tabPatternChord;

  /// No description provided for @tabPatternProgression.
  ///
  /// In en, this message translates to:
  /// **'Progression'**
  String get tabPatternProgression;

  /// No description provided for @tabPatternRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get tabPatternRepeat;

  /// No description provided for @tabPatternScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get tabPatternScale;

  /// No description provided for @tabPatternStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get tabPatternStyle;

  /// No description provided for @tabPatternStrum.
  ///
  /// In en, this message translates to:
  /// **'Strum'**
  String get tabPatternStrum;

  /// No description provided for @tabPatternUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get tabPatternUp;

  /// No description provided for @tabPatternDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get tabPatternDown;

  /// No description provided for @tabPatternUpDown.
  ///
  /// In en, this message translates to:
  /// **'Up-down'**
  String get tabPatternUpDown;

  /// No description provided for @tabPatternDownUp.
  ///
  /// In en, this message translates to:
  /// **'Down-up'**
  String get tabPatternDownUp;

  /// No description provided for @tabPatternTravis.
  ///
  /// In en, this message translates to:
  /// **'Travis'**
  String get tabPatternTravis;

  /// No description provided for @tabPatternBoomChuck.
  ///
  /// In en, this message translates to:
  /// **'Boom-chuck'**
  String get tabPatternBoomChuck;

  /// No description provided for @tabPatternStrumEighths.
  ///
  /// In en, this message translates to:
  /// **'8ths strum'**
  String get tabPatternStrumEighths;

  /// No description provided for @tabPatternIsland.
  ///
  /// In en, this message translates to:
  /// **'Island'**
  String get tabPatternIsland;

  /// No description provided for @tabPatternRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get tabPatternRoot;

  /// No description provided for @tabPatternScaleType.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get tabPatternScaleType;

  /// No description provided for @tabPatternOctaves.
  ///
  /// In en, this message translates to:
  /// **'Octaves'**
  String get tabPatternOctaves;

  /// No description provided for @tabPatternPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get tabPatternPosition;

  /// No description provided for @tabPatternPositionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tabPatternPositionOpen;

  /// No description provided for @tabPatternPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get tabPatternPreview;

  /// No description provided for @tabPatternInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get tabPatternInsert;

  /// No description provided for @tabPatternAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count} steps'**
  String tabPatternAdded(int count);

  /// No description provided for @tabExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get tabExport;

  /// No description provided for @tabExportGp.
  ///
  /// In en, this message translates to:
  /// **'GP tab (.gp)'**
  String get tabExportGp;

  /// No description provided for @tabExportMusicXml.
  ///
  /// In en, this message translates to:
  /// **'MusicXML'**
  String get tabExportMusicXml;

  /// No description provided for @tabExportMidi.
  ///
  /// In en, this message translates to:
  /// **'MIDI'**
  String get tabExportMidi;

  /// No description provided for @tabExportPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF (print)'**
  String get tabExportPdf;

  /// No description provided for @tabExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get tabExportFailed;

  /// No description provided for @tabSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String tabSavedTo(String path);

  /// No description provided for @tabImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that file'**
  String get tabImportFailed;

  /// No description provided for @tabOpenRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording → tab'**
  String get tabOpenRecording;

  /// No description provided for @tabRecordingLoaded.
  ///
  /// In en, this message translates to:
  /// **'Turned the recording into tab'**
  String get tabRecordingLoaded;

  /// No description provided for @tabNoAudioModel.
  ///
  /// In en, this message translates to:
  /// **'Tab model unavailable (needs a connection the first time)'**
  String get tabNoAudioModel;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Free music libraries'**
  String get libraryTitle;

  /// No description provided for @librarySaveToMy.
  ///
  /// In en, this message translates to:
  /// **'Save to My Samples'**
  String get librarySaveToMy;

  /// No description provided for @librarySavedToMy.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}” to My Samples'**
  String librarySavedToMy(String name);

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by title or composer'**
  String get librarySearchHint;

  /// Button that fetches the next page of library search results
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get libraryLoadMore;

  /// Toggle that also searches the sung text, fetching a separate lyrics shard
  ///
  /// In en, this message translates to:
  /// **'Search lyrics'**
  String get librarySearchLyrics;

  /// No description provided for @libraryImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get libraryImport;

  /// No description provided for @libraryImported.
  ///
  /// In en, this message translates to:
  /// **'Imported “{title}”'**
  String libraryImported(String title);

  /// No description provided for @libraryAlreadyImported.
  ///
  /// In en, this message translates to:
  /// **'Already in your Song Book'**
  String get libraryAlreadyImported;

  /// No description provided for @libraryLicenseBlocked.
  ///
  /// In en, this message translates to:
  /// **'That work isn\'t openly licensed — skipped'**
  String get libraryLicenseBlocked;

  /// No description provided for @libraryImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get libraryImportFailed;

  /// No description provided for @libraryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the library'**
  String get libraryLoadFailed;

  /// No description provided for @libraryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryRetry;

  /// No description provided for @libraryNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get libraryNoResults;

  /// No description provided for @librarySourcesCredits.
  ///
  /// In en, this message translates to:
  /// **'Sources & credits'**
  String get librarySourcesCredits;

  /// No description provided for @downloadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadsTitle;

  /// No description provided for @downloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage downloaded data & free space'**
  String get downloadsSubtitle;

  /// No description provided for @downloadsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing downloaded yet.'**
  String get downloadsEmpty;

  /// No description provided for @downloadsTotal.
  ///
  /// In en, this message translates to:
  /// **'{size} total'**
  String downloadsTotal(String size);

  /// No description provided for @downloadsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get downloadsRemove;

  /// No description provided for @downloadsFiles.
  ///
  /// In en, this message translates to:
  /// **'{n} files'**
  String downloadsFiles(int n);

  /// No description provided for @downloadsRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}? It re-downloads when next needed.'**
  String downloadsRemoveConfirm(String label);

  /// No description provided for @downloadsWebNote.
  ///
  /// In en, this message translates to:
  /// **'Downloads are managed on device; nothing is cached on the web.'**
  String get downloadsWebNote;

  /// No description provided for @libraryNoCredits.
  ///
  /// In en, this message translates to:
  /// **'Nothing imported from a library yet'**
  String get libraryNoCredits;

  /// No description provided for @libraryCreditsSongs.
  ///
  /// In en, this message translates to:
  /// **'Scores & songs'**
  String get libraryCreditsSongs;

  /// No description provided for @libraryCreditsSamples.
  ///
  /// In en, this message translates to:
  /// **'Samples'**
  String get libraryCreditsSamples;

  /// No description provided for @libraryCreditsMusicSources.
  ///
  /// In en, this message translates to:
  /// **'Music sources'**
  String get libraryCreditsMusicSources;

  /// No description provided for @libraryCreditsIntro.
  ///
  /// In en, this message translates to:
  /// **'Works imported from open music libraries, with their licenses.'**
  String get libraryCreditsIntro;

  /// No description provided for @librarySupportDev.
  ///
  /// In en, this message translates to:
  /// **'Support the developer'**
  String get librarySupportDev;

  /// No description provided for @trackerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Pick an instrument, then tap to build your loop!'**
  String get trackerPrompt;

  /// No description provided for @trackerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get trackerClear;

  /// No description provided for @trackerChannelMelody.
  ///
  /// In en, this message translates to:
  /// **'Melody'**
  String get trackerChannelMelody;

  /// No description provided for @trackerChannelSparkle.
  ///
  /// In en, this message translates to:
  /// **'Sparkle'**
  String get trackerChannelSparkle;

  /// No description provided for @trackerChannelZap.
  ///
  /// In en, this message translates to:
  /// **'Zap'**
  String get trackerChannelZap;

  /// No description provided for @trackerChannelBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get trackerChannelBass;

  /// No description provided for @trackerChannelDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get trackerChannelDrums;

  /// No description provided for @trackerChannelVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get trackerChannelVoice;

  /// No description provided for @trackerToggleNotation.
  ///
  /// In en, this message translates to:
  /// **'Show notation'**
  String get trackerToggleNotation;

  /// No description provided for @trackerWideRange.
  ///
  /// In en, this message translates to:
  /// **'Wide range (more octaves)'**
  String get trackerWideRange;

  /// No description provided for @trackerSimplified.
  ///
  /// In en, this message translates to:
  /// **'Simplified for Beginner mode (pitched notes snapped to the grid; drums dropped)'**
  String get trackerSimplified;

  /// No description provided for @trackerImportTune.
  ///
  /// In en, this message translates to:
  /// **'Load a tune'**
  String get trackerImportTune;

  /// No description provided for @trackerSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get trackerSwing;

  /// No description provided for @trackerDemoTune.
  ///
  /// In en, this message translates to:
  /// **'Simple tune (C D E G)'**
  String get trackerDemoTune;

  /// No description provided for @trackerChangeInstrument.
  ///
  /// In en, this message translates to:
  /// **'Change instrument'**
  String get trackerChangeInstrument;

  /// No description provided for @trackerPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get trackerPattern;

  /// No description provided for @trackerSong.
  ///
  /// In en, this message translates to:
  /// **'Song'**
  String get trackerSong;

  /// No description provided for @trackerPlaySong.
  ///
  /// In en, this message translates to:
  /// **'Play song'**
  String get trackerPlaySong;

  /// No description provided for @trackerSoftNote.
  ///
  /// In en, this message translates to:
  /// **'Soft note'**
  String get trackerSoftNote;

  /// No description provided for @trackerEffect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get trackerEffect;

  /// No description provided for @trackerEffectNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get trackerEffectNone;

  /// No description provided for @trackerEffectArp.
  ///
  /// In en, this message translates to:
  /// **'Arpeggio'**
  String get trackerEffectArp;

  /// No description provided for @trackerEffectVibrato.
  ///
  /// In en, this message translates to:
  /// **'Vibrato'**
  String get trackerEffectVibrato;

  /// No description provided for @trackerEffectSlideUp.
  ///
  /// In en, this message translates to:
  /// **'Slide up'**
  String get trackerEffectSlideUp;

  /// No description provided for @trackerEffectSlideDown.
  ///
  /// In en, this message translates to:
  /// **'Slide down'**
  String get trackerEffectSlideDown;

  /// No description provided for @trackerImportMod.
  ///
  /// In en, this message translates to:
  /// **'Import tune (MOD/XM/S3M/IT)…'**
  String get trackerImportMod;

  /// No description provided for @trackerExportMod.
  ///
  /// In en, this message translates to:
  /// **'Export .mod…'**
  String get trackerExportMod;

  /// No description provided for @trackerImportMidi.
  ///
  /// In en, this message translates to:
  /// **'Import MIDI…'**
  String get trackerImportMidi;

  /// No description provided for @trackerImportAbc.
  ///
  /// In en, this message translates to:
  /// **'Import ABC…'**
  String get trackerImportAbc;

  /// No description provided for @trackerExportMidi.
  ///
  /// In en, this message translates to:
  /// **'Export MIDI…'**
  String get trackerExportMidi;

  /// No description provided for @trackerModFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read/write that .mod.'**
  String get trackerModFailed;

  /// No description provided for @trackerBorrowSample.
  ///
  /// In en, this message translates to:
  /// **'Borrow instrument…'**
  String get trackerBorrowSample;

  /// No description provided for @trackerSaveSong.
  ///
  /// In en, this message translates to:
  /// **'Save to Song Book'**
  String get trackerSaveSong;

  /// No description provided for @trackerImportScore.
  ///
  /// In en, this message translates to:
  /// **'Import score (MusicXML/ABC/MEI/kern/MIDI)…'**
  String get trackerImportScore;

  /// No description provided for @trackerExportXml.
  ///
  /// In en, this message translates to:
  /// **'Export MusicXML…'**
  String get trackerExportXml;

  /// No description provided for @trackerExportAbc.
  ///
  /// In en, this message translates to:
  /// **'Export ABC…'**
  String get trackerExportAbc;

  /// No description provided for @trackerExportModule.
  ///
  /// In en, this message translates to:
  /// **'Export module (.mod/.xm/.s3m/.it)…'**
  String get trackerExportModule;

  /// No description provided for @trackerExport16Bit.
  ///
  /// In en, this message translates to:
  /// **'16-bit samples'**
  String get trackerExport16Bit;

  /// No description provided for @trackerExport16BitHint.
  ///
  /// In en, this message translates to:
  /// **'Higher quality, ~2× the file size. MOD is always 8-bit.'**
  String get trackerExport16BitHint;

  /// No description provided for @trackerExportLossTitle.
  ///
  /// In en, this message translates to:
  /// **'Export limitations'**
  String get trackerExportLossTitle;

  /// No description provided for @trackerExportLossBody.
  ///
  /// In en, this message translates to:
  /// **'The {format} format can’t represent everything in this song:'**
  String trackerExportLossBody(String format);

  /// No description provided for @trackerExportLossContinue.
  ///
  /// In en, this message translates to:
  /// **'Export anyway'**
  String get trackerExportLossContinue;

  /// No description provided for @trackerFlowTimeline.
  ///
  /// In en, this message translates to:
  /// **'Flow timeline'**
  String get trackerFlowTimeline;

  /// No description provided for @trackerFlowTimelineHint.
  ///
  /// In en, this message translates to:
  /// **'How this song actually plays once its flow commands (jumps, breaks, loops, tempo) are followed.'**
  String get trackerFlowTimelineHint;

  /// No description provided for @trackerFlowEntry.
  ///
  /// In en, this message translates to:
  /// **'Order {order} · pattern {pattern} · rows {first}–{last}'**
  String trackerFlowEntry(int order, int pattern, int first, int last);

  /// No description provided for @trackerFlowTiming.
  ///
  /// In en, this message translates to:
  /// **'tempo {tempo} · speed {speed}'**
  String trackerFlowTiming(int tempo, int speed);

  /// No description provided for @trackerFlowJump.
  ///
  /// In en, this message translates to:
  /// **'→ jump to order {order}'**
  String trackerFlowJump(int order);

  /// No description provided for @trackerFlowBreak.
  ///
  /// In en, this message translates to:
  /// **'→ break to row {row}'**
  String trackerFlowBreak(int row);

  /// No description provided for @trackerFlowLoop.
  ///
  /// In en, this message translates to:
  /// **'pattern loop'**
  String get trackerFlowLoop;

  /// No description provided for @trackerFlowSetSpeed.
  ///
  /// In en, this message translates to:
  /// **'speed → {value}'**
  String trackerFlowSetSpeed(int value);

  /// No description provided for @trackerFlowSetTempo.
  ///
  /// In en, this message translates to:
  /// **'tempo → {value}'**
  String trackerFlowSetTempo(int value);

  /// No description provided for @trackerFlowEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit flow · order {order}'**
  String trackerFlowEditTitle(int order);

  /// No description provided for @trackerFlowEditHint.
  ///
  /// In en, this message translates to:
  /// **'Author the order-command for this entry.'**
  String get trackerFlowEditHint;

  /// No description provided for @trackerFlowEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit flow'**
  String get trackerFlowEdit;

  /// No description provided for @trackerFlowSetJump.
  ///
  /// In en, this message translates to:
  /// **'Jump to order…'**
  String get trackerFlowSetJump;

  /// No description provided for @trackerFlowSetBreak.
  ///
  /// In en, this message translates to:
  /// **'Break to row…'**
  String get trackerFlowSetBreak;

  /// No description provided for @trackerFlowSetSpeedCmd.
  ///
  /// In en, this message translates to:
  /// **'Set speed…'**
  String get trackerFlowSetSpeedCmd;

  /// No description provided for @trackerFlowSetTempoCmd.
  ///
  /// In en, this message translates to:
  /// **'Set tempo…'**
  String get trackerFlowSetTempoCmd;

  /// No description provided for @trackerFlowSetLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop pattern…'**
  String get trackerFlowSetLoop;

  /// No description provided for @trackerFlowRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String trackerFlowRemove(String label);

  /// No description provided for @trackerFlowPickOrder.
  ///
  /// In en, this message translates to:
  /// **'Jump to which order?'**
  String get trackerFlowPickOrder;

  /// No description provided for @trackerFlowPickRow.
  ///
  /// In en, this message translates to:
  /// **'Break to which row?'**
  String get trackerFlowPickRow;

  /// No description provided for @trackerFlowPickSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed (ticks per row)'**
  String get trackerFlowPickSpeed;

  /// No description provided for @trackerFlowPickTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo (BPM)'**
  String get trackerFlowPickTempo;

  /// No description provided for @trackerFlowPickLoop.
  ///
  /// In en, this message translates to:
  /// **'Repeat count (0 = mark loop start)'**
  String get trackerFlowPickLoop;

  /// No description provided for @trackerFlowApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get trackerFlowApply;

  /// No description provided for @trackerOpenWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Open in Score Workshop'**
  String get trackerOpenWorkshop;

  /// No description provided for @trackerMenuOpenLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open and Library'**
  String get trackerMenuOpenLibrary;

  /// No description provided for @trackerMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get trackerMenuEdit;

  /// No description provided for @trackerMenuPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get trackerMenuPlayback;

  /// No description provided for @trackerMenuView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get trackerMenuView;

  /// No description provided for @trackerMenuSaveExport.
  ///
  /// In en, this message translates to:
  /// **'Save and Export'**
  String get trackerMenuSaveExport;

  /// No description provided for @trackerMenuShareSend.
  ///
  /// In en, this message translates to:
  /// **'Share and Send'**
  String get trackerMenuShareSend;

  /// No description provided for @trackerSavedSong.
  ///
  /// In en, this message translates to:
  /// **'Saved to the Song Book'**
  String get trackerSavedSong;

  /// No description provided for @trackerSaveEmpty.
  ///
  /// In en, this message translates to:
  /// **'Place some notes first'**
  String get trackerSaveEmpty;

  /// No description provided for @trackerBorrowEmpty.
  ///
  /// In en, this message translates to:
  /// **'That module has no samples to borrow.'**
  String get trackerBorrowEmpty;

  /// No description provided for @trackerFxAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced effects'**
  String get trackerFxAdvanced;

  /// No description provided for @trackerFxCustomise.
  ///
  /// In en, this message translates to:
  /// **'Customise these'**
  String get trackerFxCustomise;

  /// No description provided for @trackerFxCustomiseHint.
  ///
  /// In en, this message translates to:
  /// **'Turn the chosen effects into a full chain you can tweak, reorder and automate — the same effects the Audio Editor uses.'**
  String get trackerFxCustomiseHint;

  /// No description provided for @trackerChangeEffect.
  ///
  /// In en, this message translates to:
  /// **'Channel effect'**
  String get trackerChangeEffect;

  /// No description provided for @trackerFxNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get trackerFxNone;

  /// No description provided for @trackerFxDelay.
  ///
  /// In en, this message translates to:
  /// **'Echo'**
  String get trackerFxDelay;

  /// No description provided for @trackerFxChorus.
  ///
  /// In en, this message translates to:
  /// **'Chorus'**
  String get trackerFxChorus;

  /// No description provided for @trackerFxFlanger.
  ///
  /// In en, this message translates to:
  /// **'Flanger'**
  String get trackerFxFlanger;

  /// No description provided for @trackerFxReverb.
  ///
  /// In en, this message translates to:
  /// **'Reverb'**
  String get trackerFxReverb;

  /// No description provided for @trackerFxRingMod.
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get trackerFxRingMod;

  /// No description provided for @trackerFxCrunch.
  ///
  /// In en, this message translates to:
  /// **'Crunch'**
  String get trackerFxCrunch;

  /// No description provided for @trackerSfxrZap.
  ///
  /// In en, this message translates to:
  /// **'Zap'**
  String get trackerSfxrZap;

  /// No description provided for @trackerSfxrBlip.
  ///
  /// In en, this message translates to:
  /// **'Blip'**
  String get trackerSfxrBlip;

  /// No description provided for @trackerSfxrLaser.
  ///
  /// In en, this message translates to:
  /// **'Laser'**
  String get trackerSfxrLaser;

  /// No description provided for @trackerSfxrCoin.
  ///
  /// In en, this message translates to:
  /// **'Coin'**
  String get trackerSfxrCoin;

  /// No description provided for @trackerSfxrBell.
  ///
  /// In en, this message translates to:
  /// **'Bell'**
  String get trackerSfxrBell;

  /// No description provided for @trackerSfxrExplosion.
  ///
  /// In en, this message translates to:
  /// **'Boom'**
  String get trackerSfxrExplosion;

  /// No description provided for @trackerRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get trackerRecord;

  /// No description provided for @trackerRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get trackerRecording;

  /// No description provided for @trackerRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use the microphone.'**
  String get trackerRecordFailed;

  /// No description provided for @trackerRecordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Pick a voice, then record 2 seconds!'**
  String get trackerRecordPrompt;

  /// No description provided for @trackerVoiceNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get trackerVoiceNormal;

  /// No description provided for @trackerVoiceChipmunk.
  ///
  /// In en, this message translates to:
  /// **'Chipmunk'**
  String get trackerVoiceChipmunk;

  /// No description provided for @trackerVoiceMonster.
  ///
  /// In en, this message translates to:
  /// **'Monster'**
  String get trackerVoiceMonster;

  /// No description provided for @trackerVoiceDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get trackerVoiceDeep;

  /// No description provided for @trackerVoiceRobot.
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get trackerVoiceRobot;

  /// No description provided for @trackerVoiceAlien.
  ///
  /// In en, this message translates to:
  /// **'Alien'**
  String get trackerVoiceAlien;

  /// No description provided for @trackerVoiceCyborg.
  ///
  /// In en, this message translates to:
  /// **'Cyborg'**
  String get trackerVoiceCyborg;

  /// No description provided for @trackerVoiceRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get trackerVoiceRadio;

  /// No description provided for @trackerVoiceDemon.
  ///
  /// In en, this message translates to:
  /// **'Demon'**
  String get trackerVoiceDemon;

  /// No description provided for @trackerSpeedSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get trackerSpeedSlow;

  /// No description provided for @trackerSpeedNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get trackerSpeedNormal;

  /// No description provided for @trackerSpeedFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get trackerSpeedFast;

  /// No description provided for @trackerAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracker · Advanced'**
  String get trackerAdvancedTitle;

  /// No description provided for @trackerOpenAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced Tracker'**
  String get trackerOpenAdvanced;

  /// No description provided for @trackerModeToAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced mode'**
  String get trackerModeToAdvanced;

  /// No description provided for @trackerModeToBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner mode'**
  String get trackerModeToBeginner;

  /// No description provided for @trackerLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get trackerLength;

  /// No description provided for @trackerAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add track'**
  String get trackerAddTrack;

  /// No description provided for @trackerRemoveTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove this track'**
  String get trackerRemoveTrack;

  /// No description provided for @trackerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get trackerPlay;

  /// No description provided for @trackerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get trackerPause;

  /// No description provided for @trackerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get trackerStop;

  /// No description provided for @trackerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get trackerBack;

  /// No description provided for @trackerForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get trackerForward;

  /// No description provided for @trackerLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get trackerLoop;

  /// No description provided for @trackerPickNote.
  ///
  /// In en, this message translates to:
  /// **'Pick a note'**
  String get trackerPickNote;

  /// No description provided for @trackerOctave.
  ///
  /// In en, this message translates to:
  /// **'Octave'**
  String get trackerOctave;

  /// No description provided for @trackerEditStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get trackerEditStep;

  /// No description provided for @trackerPatternNew.
  ///
  /// In en, this message translates to:
  /// **'New pattern'**
  String get trackerPatternNew;

  /// No description provided for @trackerPatternClone.
  ///
  /// In en, this message translates to:
  /// **'Clone pattern'**
  String get trackerPatternClone;

  /// No description provided for @trackerRenamePattern.
  ///
  /// In en, this message translates to:
  /// **'Rename section'**
  String get trackerRenamePattern;

  /// No description provided for @trackerRenamePatternHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Intro, Verse, Chorus'**
  String get trackerRenamePatternHint;

  /// No description provided for @trackerTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get trackerTempo;

  /// No description provided for @trackerSwingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get trackerSwingOff;

  /// No description provided for @trackerSwingHelp.
  ///
  /// In en, this message translates to:
  /// **'Groove: delays every off-beat step for a shuffle feel (0 = straight)'**
  String get trackerSwingHelp;

  /// No description provided for @trackerCustomLength.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get trackerCustomLength;

  /// No description provided for @trackerCustomLengthPrompt.
  ///
  /// In en, this message translates to:
  /// **'Rows (e.g. 64, 128, 256)'**
  String get trackerCustomLengthPrompt;

  /// No description provided for @trackerEditStepHelp.
  ///
  /// In en, this message translates to:
  /// **'Rows the cursor jumps down after each note'**
  String get trackerEditStepHelp;

  /// No description provided for @trackerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get trackerCancel;

  /// No description provided for @trackerOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get trackerOk;

  /// No description provided for @trackerEntryPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano keys'**
  String get trackerEntryPiano;

  /// No description provided for @trackerEntryNames.
  ///
  /// In en, this message translates to:
  /// **'Note names'**
  String get trackerEntryNames;

  /// No description provided for @trackerKeyHelp.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get trackerKeyHelp;

  /// No description provided for @trackerShowKeys.
  ///
  /// In en, this message translates to:
  /// **'Show key hints'**
  String get trackerShowKeys;

  /// No description provided for @trackerRecordLive.
  ///
  /// In en, this message translates to:
  /// **'Live record (jam into the pattern)'**
  String get trackerRecordLive;

  /// No description provided for @trackerInterpolate.
  ///
  /// In en, this message translates to:
  /// **'Interpolate volumes'**
  String get trackerInterpolate;

  /// No description provided for @trackerInterpNotes.
  ///
  /// In en, this message translates to:
  /// **'Interpolate notes (run)'**
  String get trackerInterpNotes;

  /// No description provided for @trackerChord.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get trackerChord;

  /// No description provided for @trackerChordRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get trackerChordRoot;

  /// No description provided for @trackerChordAcross.
  ///
  /// In en, this message translates to:
  /// **'Across tracks'**
  String get trackerChordAcross;

  /// No description provided for @trackerChordArp.
  ///
  /// In en, this message translates to:
  /// **'Arpeggio (down)'**
  String get trackerChordArp;

  /// No description provided for @trackerBlockFillVoice.
  ///
  /// In en, this message translates to:
  /// **'Fill voice across block'**
  String get trackerBlockFillVoice;

  /// No description provided for @trackerBlockFillVoiceHelp.
  ///
  /// In en, this message translates to:
  /// **'Block menu — fills each column from its top voice'**
  String get trackerBlockFillVoiceHelp;

  /// No description provided for @trackerInstColumn.
  ///
  /// In en, this message translates to:
  /// **'Instrument column'**
  String get trackerInstColumn;

  /// No description provided for @trackerInstColumnHelp.
  ///
  /// In en, this message translates to:
  /// **'Tab to it, type a pool number (Backspace = channel default)'**
  String get trackerInstColumnHelp;

  /// No description provided for @trackerField.
  ///
  /// In en, this message translates to:
  /// **'Column (note / vol / fx)'**
  String get trackerField;

  /// No description provided for @trackerPlayFromCursor.
  ///
  /// In en, this message translates to:
  /// **'Play from cursor'**
  String get trackerPlayFromCursor;

  /// No description provided for @trackerMetronome.
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get trackerMetronome;

  /// No description provided for @trackerQuantize.
  ///
  /// In en, this message translates to:
  /// **'Quantize (snap to beat)'**
  String get trackerQuantize;

  /// No description provided for @trackerFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow the playhead'**
  String get trackerFollow;

  /// No description provided for @trackerScope.
  ///
  /// In en, this message translates to:
  /// **'Toggle the oscilloscope'**
  String get trackerScope;

  /// No description provided for @trackerLoadDemo.
  ///
  /// In en, this message translates to:
  /// **'Load a demo song'**
  String get trackerLoadDemo;

  /// No description provided for @trackerZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get trackerZoomIn;

  /// No description provided for @trackerZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get trackerZoomOut;

  /// No description provided for @trackerClassicSkin.
  ///
  /// In en, this message translates to:
  /// **'Classic tracker look'**
  String get trackerClassicSkin;

  /// No description provided for @trackerInsertRow.
  ///
  /// In en, this message translates to:
  /// **'Insert row (at cursor)'**
  String get trackerInsertRow;

  /// No description provided for @trackerDeleteRow.
  ///
  /// In en, this message translates to:
  /// **'Delete row (at cursor)'**
  String get trackerDeleteRow;

  /// No description provided for @trackerFxHelp.
  ///
  /// In en, this message translates to:
  /// **'In the fx column, type: command + 2 hex digits'**
  String get trackerFxHelp;

  /// No description provided for @trackerFxPitch.
  ///
  /// In en, this message translates to:
  /// **'arpeggio · porta up/down · tone-porta · vibrato'**
  String get trackerFxPitch;

  /// No description provided for @trackerFxTremVolSet.
  ///
  /// In en, this message translates to:
  /// **'tremolo · volume slide · set volume'**
  String get trackerFxTremVolSet;

  /// No description provided for @trackerFxFlow.
  ///
  /// In en, this message translates to:
  /// **'jump · pattern break · speed/tempo · extended'**
  String get trackerFxFlow;

  /// No description provided for @trackerOrderMoveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move slot left'**
  String get trackerOrderMoveLeft;

  /// No description provided for @trackerOrderMoveRight.
  ///
  /// In en, this message translates to:
  /// **'Move slot right'**
  String get trackerOrderMoveRight;

  /// No description provided for @trackerOrderInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert a copy'**
  String get trackerOrderInsert;

  /// No description provided for @trackerOrderPrevPat.
  ///
  /// In en, this message translates to:
  /// **'Slot → previous pattern'**
  String get trackerOrderPrevPat;

  /// No description provided for @trackerOrderNextPat.
  ///
  /// In en, this message translates to:
  /// **'Slot → next pattern'**
  String get trackerOrderNextPat;

  /// No description provided for @trackerClearCell.
  ///
  /// In en, this message translates to:
  /// **'Clear cell'**
  String get trackerClearCell;

  /// No description provided for @trackerClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Erase the whole pattern? This can\'t be undone.'**
  String get trackerClearConfirm;

  /// No description provided for @trackerCursor.
  ///
  /// In en, this message translates to:
  /// **'Move cursor'**
  String get trackerCursor;

  /// Label for the instrument assigned to a multi-sample zone.
  ///
  /// In en, this message translates to:
  /// **'Zone instrument'**
  String get trackerZoneInstrument;

  /// Button to replace a multi-sample zone's instrument with any instrument.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get trackerZoneReplaceInstrument;

  /// Title of the dialog that picks an instrument for a multi-sample zone.
  ///
  /// In en, this message translates to:
  /// **'Assign instrument to zone'**
  String get trackerZoneInstrumentPickerTitle;

  /// Label for a multi-sample zone's velocity (note volume) window.
  ///
  /// In en, this message translates to:
  /// **'Velocity range'**
  String get trackerZoneVelocityRange;

  /// Shown when a zone answers for every velocity (no split).
  ///
  /// In en, this message translates to:
  /// **'Full range (all velocities)'**
  String get trackerZoneVelocityFull;

  /// Shown when a multi-sample zone is a synth/procedural instrument, not a sample.
  ///
  /// In en, this message translates to:
  /// **'This zone is procedural'**
  String get trackerZoneProcedural;

  /// Hint explaining how to change a procedural multi-sample zone.
  ///
  /// In en, this message translates to:
  /// **'Use Replace to assign a sample or another voice.'**
  String get trackerZoneProceduralHint;

  /// No description provided for @trackerFxColumn.
  ///
  /// In en, this message translates to:
  /// **'Effect column (MOD)'**
  String get trackerFxColumn;

  /// No description provided for @trackerMixer.
  ///
  /// In en, this message translates to:
  /// **'Tracks & mixer'**
  String get trackerMixer;

  /// No description provided for @trackerGain.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get trackerGain;

  /// No description provided for @trackerPan.
  ///
  /// In en, this message translates to:
  /// **'Pan (left ↔ right)'**
  String get trackerPan;

  /// No description provided for @trackerEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Volume shape (envelope)'**
  String get trackerEnvelope;

  /// No description provided for @trackerEnvCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get trackerEnvCustom;

  /// No description provided for @trackerEnvVolCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom volume envelope'**
  String get trackerEnvVolCustom;

  /// No description provided for @trackerEnvPanCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom pan envelope'**
  String get trackerEnvPanCustom;

  /// No description provided for @trackerEnvAddPoint.
  ///
  /// In en, this message translates to:
  /// **'Add point'**
  String get trackerEnvAddPoint;

  /// No description provided for @trackerEnvFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat (no shape)'**
  String get trackerEnvFlat;

  /// No description provided for @trackerEnvFadeIn.
  ///
  /// In en, this message translates to:
  /// **'Fade in'**
  String get trackerEnvFadeIn;

  /// No description provided for @trackerEnvFadeOut.
  ///
  /// In en, this message translates to:
  /// **'Fade out'**
  String get trackerEnvFadeOut;

  /// No description provided for @trackerEnvPluck.
  ///
  /// In en, this message translates to:
  /// **'Pluck (quick decay)'**
  String get trackerEnvPluck;

  /// No description provided for @trackerEnvSwell.
  ///
  /// In en, this message translates to:
  /// **'Swell'**
  String get trackerEnvSwell;

  /// No description provided for @trackerAutoPan.
  ///
  /// In en, this message translates to:
  /// **'Auto-pan'**
  String get trackerAutoPan;

  /// No description provided for @trackerPanOff.
  ///
  /// In en, this message translates to:
  /// **'Off (fixed)'**
  String get trackerPanOff;

  /// No description provided for @trackerPanLR.
  ///
  /// In en, this message translates to:
  /// **'Left → right'**
  String get trackerPanLR;

  /// No description provided for @trackerPanRL.
  ///
  /// In en, this message translates to:
  /// **'Right → left'**
  String get trackerPanRL;

  /// No description provided for @trackerPanPingPong.
  ///
  /// In en, this message translates to:
  /// **'Ping-pong'**
  String get trackerPanPingPong;

  /// No description provided for @trackerInstruments.
  ///
  /// In en, this message translates to:
  /// **'Instrument for new notes'**
  String get trackerInstruments;

  /// No description provided for @trackerInstrumentDefault.
  ///
  /// In en, this message translates to:
  /// **'Channel default'**
  String get trackerInstrumentDefault;

  /// No description provided for @trackerLongPressToHear.
  ///
  /// In en, this message translates to:
  /// **'Long-press a voice to hear it'**
  String get trackerLongPressToHear;

  /// No description provided for @trackerRecordSample.
  ///
  /// In en, this message translates to:
  /// **'Record sample'**
  String get trackerRecordSample;

  /// No description provided for @trackerSampleTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim silence'**
  String get trackerSampleTrim;

  /// No description provided for @trackerSampleTrimDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles to trim the sample'**
  String get trackerSampleTrimDrag;

  /// No description provided for @trackerSampleNormalize.
  ///
  /// In en, this message translates to:
  /// **'Normalize'**
  String get trackerSampleNormalize;

  /// No description provided for @trackerSampleReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get trackerSampleReverse;

  /// No description provided for @trackerSampleSustain.
  ///
  /// In en, this message translates to:
  /// **'Sustain'**
  String get trackerSampleSustain;

  /// No description provided for @trackerAssignSample.
  ///
  /// In en, this message translates to:
  /// **'Use for this track'**
  String get trackerAssignSample;

  /// No description provided for @trackerLoadWav.
  ///
  /// In en, this message translates to:
  /// **'Load WAV file…'**
  String get trackerLoadWav;

  /// No description provided for @trackerMySamples.
  ///
  /// In en, this message translates to:
  /// **'From My Samples'**
  String get trackerMySamples;

  /// No description provided for @trackerFreeSounds.
  ///
  /// In en, this message translates to:
  /// **'Browse free sounds…'**
  String get trackerFreeSounds;

  /// No description provided for @trackerStarterBeat.
  ///
  /// In en, this message translates to:
  /// **'Add a starter beat'**
  String get trackerStarterBeat;

  /// No description provided for @trackerLoadSoundFont.
  ///
  /// In en, this message translates to:
  /// **'Load SoundFont…'**
  String get trackerLoadSoundFont;

  /// No description provided for @trackerMyInstruments.
  ///
  /// In en, this message translates to:
  /// **'My Instruments'**
  String get trackerMyInstruments;

  /// No description provided for @trackerSoundLibrary.
  ///
  /// In en, this message translates to:
  /// **'Sound library'**
  String get trackerSoundLibrary;

  /// No description provided for @trackerAddFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Add from library…'**
  String get trackerAddFromLibrary;

  /// No description provided for @trackerLibTonal.
  ///
  /// In en, this message translates to:
  /// **'Tonal'**
  String get trackerLibTonal;

  /// No description provided for @trackerLibPlucked.
  ///
  /// In en, this message translates to:
  /// **'Plucked'**
  String get trackerLibPlucked;

  /// No description provided for @trackerLibChiptune.
  ///
  /// In en, this message translates to:
  /// **'Chiptune'**
  String get trackerLibChiptune;

  /// No description provided for @trackerLibDrum.
  ///
  /// In en, this message translates to:
  /// **'Drum'**
  String get trackerLibDrum;

  /// No description provided for @trackerLibRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get trackerLibRecorded;

  /// No description provided for @trackerLibPercussion.
  ///
  /// In en, this message translates to:
  /// **'Percussion (CC0)'**
  String get trackerLibPercussion;

  /// No description provided for @trackerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get trackerRemove;

  /// No description provided for @trackerShareSong.
  ///
  /// In en, this message translates to:
  /// **'Share song (token)'**
  String get trackerShareSong;

  /// No description provided for @trackerLoadSong.
  ///
  /// In en, this message translates to:
  /// **'Load song (token)'**
  String get trackerLoadSong;

  /// No description provided for @trackerSongCopied.
  ///
  /// In en, this message translates to:
  /// **'Song token copied to clipboard'**
  String get trackerSongCopied;

  /// No description provided for @trackerCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get trackerCopy;

  /// No description provided for @trackerClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get trackerClose;

  /// No description provided for @trackerPasteToken.
  ///
  /// In en, this message translates to:
  /// **'Paste a song token (CBS1.…)'**
  String get trackerPasteToken;

  /// No description provided for @trackerLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get trackerLoad;

  /// No description provided for @trackerTokenInvalid.
  ///
  /// In en, this message translates to:
  /// **'That\'s not a valid song token.'**
  String get trackerTokenInvalid;

  /// No description provided for @trackerModArchive.
  ///
  /// In en, this message translates to:
  /// **'Browse The Mod Archive…'**
  String get trackerModArchive;

  /// No description provided for @modArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'The Mod Archive'**
  String get modArchiveTitle;

  /// No description provided for @modArchiveKeyPrompt.
  ///
  /// In en, this message translates to:
  /// **'This browses only the CC0 / Public-Domain modules and needs your own free API key from modarchive.org.'**
  String get modArchiveKeyPrompt;

  /// No description provided for @modArchiveKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get modArchiveKeyLabel;

  /// No description provided for @modArchiveGetKey.
  ///
  /// In en, this message translates to:
  /// **'Get a key'**
  String get modArchiveGetKey;

  /// No description provided for @modArchiveSaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get modArchiveSaveKey;

  /// No description provided for @trackerPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get trackerPreview;

  /// No description provided for @trackerCopyInstrument.
  ///
  /// In en, this message translates to:
  /// **'Copy instrument to…'**
  String get trackerCopyInstrument;

  /// No description provided for @trackerBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get trackerBlock;

  /// No description provided for @trackerBlockMark.
  ///
  /// In en, this message translates to:
  /// **'Mark (tap cells to select)'**
  String get trackerBlockMark;

  /// No description provided for @trackerBlockTrack.
  ///
  /// In en, this message translates to:
  /// **'Select track'**
  String get trackerBlockTrack;

  /// No description provided for @trackerBlockPattern.
  ///
  /// In en, this message translates to:
  /// **'Select pattern'**
  String get trackerBlockPattern;

  /// No description provided for @trackerBlockCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get trackerBlockCopy;

  /// No description provided for @trackerBlockCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get trackerBlockCut;

  /// No description provided for @trackerBlockPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste (overwrite)'**
  String get trackerBlockPaste;

  /// No description provided for @trackerBlockPasteMix.
  ///
  /// In en, this message translates to:
  /// **'Paste-mix (fill gaps)'**
  String get trackerBlockPasteMix;

  /// No description provided for @trackerBlockTransUp.
  ///
  /// In en, this message translates to:
  /// **'Transpose +1'**
  String get trackerBlockTransUp;

  /// No description provided for @trackerBlockTransDown.
  ///
  /// In en, this message translates to:
  /// **'Transpose −1'**
  String get trackerBlockTransDown;

  /// No description provided for @trackerBlockOctUp.
  ///
  /// In en, this message translates to:
  /// **'Transpose +octave'**
  String get trackerBlockOctUp;

  /// No description provided for @trackerBlockOctDown.
  ///
  /// In en, this message translates to:
  /// **'Transpose −octave'**
  String get trackerBlockOctDown;

  /// No description provided for @trackerBlockClear.
  ///
  /// In en, this message translates to:
  /// **'Clear block'**
  String get trackerBlockClear;

  /// No description provided for @trackerBlockUnmark.
  ///
  /// In en, this message translates to:
  /// **'Unmark'**
  String get trackerBlockUnmark;

  /// No description provided for @trackerTutGrid.
  ///
  /// In en, this message translates to:
  /// **'This is a pattern grid: time runs top-to-bottom in rows, and each column is a track. Tap a cell to move the edit cursor, then play a note into it.'**
  String get trackerTutGrid;

  /// No description provided for @trackerTutKeys.
  ///
  /// In en, this message translates to:
  /// **'Type notes on your computer keyboard. \'Piano keys\' uses the classic tracker layout (Z–M is one octave, Q–I the next). \'Note names\' lets you type a letter then an octave digit, e.g. F then 2 = F2. The ⓘ button lists every shortcut. On a touch screen, use the piano at the bottom.'**
  String get trackerTutKeys;

  /// No description provided for @trackerTutStep.
  ///
  /// In en, this message translates to:
  /// **'\'Step\' is how many rows the cursor jumps down after each note — set it to your beat (e.g. 4) to enter notes quickly, or 0 to stay on one row.'**
  String get trackerTutStep;

  /// No description provided for @trackerTutTransport.
  ///
  /// In en, this message translates to:
  /// **'Use the top row to play, pause, stop or record notes. Swipe across the middle of the row to find Tempo and Length. Length sets the number of rows in a pattern.'**
  String get trackerTutTransport;

  /// No description provided for @trackerTutArrange.
  ///
  /// In en, this message translates to:
  /// **'Open Pattern to create sections and add them to the song in order. Try A, B, A, then tap Play song.'**
  String get trackerTutArrange;

  /// No description provided for @trackerTutTracks.
  ///
  /// In en, this message translates to:
  /// **'Give each track an instrument. Tap M to mute it or S to hear it alone. On a phone, open More actions (⋮) and choose Edit to add a track or Open and Library to import a module.'**
  String get trackerTutTracks;

  /// No description provided for @myMelodyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Write your melody — tap the staff or an instrument!'**
  String get myMelodyPrompt;

  /// No description provided for @inputStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get inputStaff;

  /// No description provided for @inputPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get inputPiano;

  /// No description provided for @inputGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get inputGuitar;

  /// No description provided for @inputCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get inputCello;

  /// No description provided for @myMelodyFull.
  ///
  /// In en, this message translates to:
  /// **'Your melody is full — play it!'**
  String get myMelodyFull;

  /// No description provided for @myMelodyPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get myMelodyPlay;

  /// No description provided for @myMelodyUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get myMelodyUndo;

  /// No description provided for @myMelodyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get myMelodyClear;

  /// No description provided for @myMelodySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get myMelodySave;

  /// No description provided for @myMelodySaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your melody'**
  String get myMelodySaveTitle;

  /// No description provided for @myMelodyDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My melody'**
  String get myMelodyDefaultName;

  /// No description provided for @myMelodySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to the Song Book!'**
  String get myMelodySaved;

  /// No description provided for @moduleSongs.
  ///
  /// In en, this message translates to:
  /// **'Song Book'**
  String get moduleSongs;

  /// No description provided for @moduleSongsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real songs — read, listen, sing along'**
  String get moduleSongsSubtitle;

  /// No description provided for @gameSongBook.
  ///
  /// In en, this message translates to:
  /// **'Song Book'**
  String get gameSongBook;

  /// No description provided for @gameSongBookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Full songs with lyrics and a play-along cursor'**
  String get gameSongBookSubtitle;

  /// No description provided for @songStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get songStop;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import songs'**
  String get importTitle;

  /// No description provided for @importTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get importTitleField;

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Paste MusicXML (from MuseScore & co.) or ChordPro (lyrics with [C] chords) here — or pick a simple MIDI file below.'**
  String get importHint;

  /// No description provided for @importAsMusicXml.
  ///
  /// In en, this message translates to:
  /// **'Import as MusicXML'**
  String get importAsMusicXml;

  /// No description provided for @importAsAbc.
  ///
  /// In en, this message translates to:
  /// **'Import as ABC'**
  String get importAsAbc;

  /// No description provided for @importAsChordPro.
  ///
  /// In en, this message translates to:
  /// **'Import as ChordPro'**
  String get importAsChordPro;

  /// No description provided for @importMidiFile.
  ///
  /// In en, this message translates to:
  /// **'Pick a MIDI file…'**
  String get importMidiFile;

  /// No description provided for @importMusicXmlFile.
  ///
  /// In en, this message translates to:
  /// **'Pick a MusicXML file…'**
  String get importMusicXmlFile;

  /// No description provided for @importMusicFile.
  ///
  /// In en, this message translates to:
  /// **'Import a file (MusicXML/MXL/ABC/MEI/kern/MIDI)…'**
  String get importMusicFile;

  /// No description provided for @importJamsFile.
  ///
  /// In en, this message translates to:
  /// **'Import a JAMS file (chords or melody)…'**
  String get importJamsFile;

  /// No description provided for @importScanPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get importScanPhoto;

  /// No description provided for @importScanImage.
  ///
  /// In en, this message translates to:
  /// **'From an image'**
  String get importScanImage;

  /// No description provided for @importScanModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the reader?'**
  String get importScanModelTitle;

  /// No description provided for @importScanModelBody.
  ///
  /// In en, this message translates to:
  /// **'Reading sheet music from a picture needs a one-time download (~24 MB). It\'s saved for next time.'**
  String get importScanModelBody;

  /// No description provided for @importScanModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get importScanModelDownload;

  /// No description provided for @importScanCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get importScanCancel;

  /// No description provided for @importScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the sheet music. Try a clearer, straight-on photo.'**
  String get importScanFailed;

  /// No description provided for @songEditCopy.
  ///
  /// In en, this message translates to:
  /// **'Edit a copy'**
  String get songEditCopy;

  /// No description provided for @songCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy of {title}'**
  String songCopyTitle(String title);

  /// No description provided for @songTeachingCatalog.
  ///
  /// In en, this message translates to:
  /// **'Browse teaching scores'**
  String get songTeachingCatalog;

  /// No description provided for @songEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit in Workshop'**
  String get songEdit;

  /// No description provided for @songRescan.
  ///
  /// In en, this message translates to:
  /// **'Re-run recognition'**
  String get songRescan;

  /// No description provided for @songRescanDone.
  ///
  /// In en, this message translates to:
  /// **'Re-recognised from the saved scan.'**
  String get songRescanDone;

  /// No description provided for @songRescanNoImage.
  ///
  /// In en, this message translates to:
  /// **'The saved scan is no longer available.'**
  String get songRescanNoImage;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Imported!'**
  String get importDone;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importFailed(String error);

  /// No description provided for @importedSongs.
  ///
  /// In en, this message translates to:
  /// **'My imported songs'**
  String get importedSongs;

  /// No description provided for @chordSheets.
  ///
  /// In en, this message translates to:
  /// **'Chord sheets'**
  String get chordSheets;

  /// No description provided for @songbooksTitle.
  ///
  /// In en, this message translates to:
  /// **'My songbooks'**
  String get songbooksTitle;

  /// No description provided for @songbookNew.
  ///
  /// In en, this message translates to:
  /// **'New songbook'**
  String get songbookNew;

  /// No description provided for @songbookNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Name the songbook'**
  String get songbookNameTitle;

  /// No description provided for @songbookDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My songbook'**
  String get songbookDefaultName;

  /// No description provided for @songbookRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get songbookRename;

  /// No description provided for @songbookDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete songbook'**
  String get songbookDelete;

  /// No description provided for @songbookAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get songbookAddSongs;

  /// No description provided for @songbookBuiltinSongs.
  ///
  /// In en, this message translates to:
  /// **'Children\'s songs'**
  String get songbookBuiltinSongs;

  /// No description provided for @songbookEnsembleSongs.
  ///
  /// In en, this message translates to:
  /// **'For several voices'**
  String get songbookEnsembleSongs;

  /// No description provided for @ensembleVoiceCount.
  ///
  /// In en, this message translates to:
  /// **'For {count} voices'**
  String ensembleVoiceCount(int count);

  /// No description provided for @songbookEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs yet — tap Add songs.'**
  String get songbookEmpty;

  /// No description provided for @songbookNoImports.
  ///
  /// In en, this message translates to:
  /// **'Import or compose a song first, then add it here.'**
  String get songbookNoImports;

  /// No description provided for @songbookRemoveFromBook.
  ///
  /// In en, this message translates to:
  /// **'Remove from songbook'**
  String get songbookRemoveFromBook;

  /// No description provided for @songbookSongCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{empty} =1{1 song} other{{count} songs}}'**
  String songbookSongCount(int count);

  /// No description provided for @gameTuneQuiz.
  ///
  /// In en, this message translates to:
  /// **'Name That Tune'**
  String get gameTuneQuiz;

  /// No description provided for @gameTuneQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recognize the song from its opening'**
  String get gameTuneQuizSubtitle;

  /// No description provided for @tuneQuizPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Which song starts like this?'**
  String get tuneQuizPrompt;

  /// No description provided for @moduleKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Piano Corner'**
  String get moduleKeyboard;

  /// No description provided for @moduleKeyboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find your way around the piano keys'**
  String get moduleKeyboardSubtitle;

  /// No description provided for @gameKeyFind.
  ///
  /// In en, this message translates to:
  /// **'Find the Key'**
  String get gameKeyFind;

  /// No description provided for @gameKeyFindBass.
  ///
  /// In en, this message translates to:
  /// **'Find the Key (Bass)'**
  String get gameKeyFindBass;

  /// No description provided for @gameKeyFindSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From the staff note to the piano key'**
  String get gameKeyFindSubtitle;

  /// No description provided for @keyFindPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the key for this note!'**
  String get keyFindPrompt;

  /// No description provided for @gameKeyName.
  ///
  /// In en, this message translates to:
  /// **'Key Quiz'**
  String get gameKeyName;

  /// No description provided for @gameKeyNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which key is marked?'**
  String get gameKeyNameSubtitle;

  /// No description provided for @keyNamePrompt.
  ///
  /// In en, this message translates to:
  /// **'What is the marked key called?'**
  String get keyNamePrompt;

  /// No description provided for @gameKeyEar.
  ///
  /// In en, this message translates to:
  /// **'Echo Keys'**
  String get gameKeyEar;

  /// No description provided for @gameKeyEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play back what you hear'**
  String get gameKeyEarSubtitle;

  /// No description provided for @keyEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'First you hear C, then the mystery note — tap it!'**
  String get keyEarPrompt;

  /// No description provided for @gameKeyMelody.
  ///
  /// In en, this message translates to:
  /// **'Play the Melody'**
  String get gameKeyMelody;

  /// No description provided for @gameKeyMelodySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the staff, play the keys'**
  String get gameKeyMelodySubtitle;

  /// No description provided for @keyMelodyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Play these notes in order!'**
  String get keyMelodyPrompt;

  /// No description provided for @gameKeyChord.
  ///
  /// In en, this message translates to:
  /// **'Chord Grip'**
  String get gameKeyChord;

  /// No description provided for @gameKeyChordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grab all three chord notes'**
  String get gameKeyChordSubtitle;

  /// No description provided for @gameGrandStaffRead.
  ///
  /// In en, this message translates to:
  /// **'Grand Staff'**
  String get gameGrandStaffRead;

  /// No description provided for @gameGrandStaffReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read notes on both clefs at once'**
  String get gameGrandStaffReadSubtitle;

  /// No description provided for @keyChordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Play the {name} major chord — tap all three keys!'**
  String keyChordPrompt(String name);

  /// No description provided for @celloFingerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which finger plays it on the {string} string?'**
  String celloFingerPrompt(String string);

  /// No description provided for @whatIsThisNote.
  ///
  /// In en, this message translates to:
  /// **'What is this note called?'**
  String get whatIsThisNote;

  /// No description provided for @hintButton.
  ///
  /// In en, this message translates to:
  /// **'Need a hint?'**
  String get hintButton;

  /// No description provided for @readingHintSame.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name} — a landmark note!'**
  String readingHintSame(String name);

  /// No description provided for @readingHintStepUp.
  ///
  /// In en, this message translates to:
  /// **'One step up from {name}'**
  String readingHintStepUp(String name);

  /// No description provided for @readingHintStepDown.
  ///
  /// In en, this message translates to:
  /// **'One step down from {name}'**
  String readingHintStepDown(String name);

  /// No description provided for @readingHintSkipUp.
  ///
  /// In en, this message translates to:
  /// **'A skip up from {name}'**
  String readingHintSkipUp(String name);

  /// No description provided for @readingHintSkipDown.
  ///
  /// In en, this message translates to:
  /// **'A skip down from {name}'**
  String readingHintSkipDown(String name);

  /// No description provided for @readingHintFarUp.
  ///
  /// In en, this message translates to:
  /// **'{count} steps up from {name}'**
  String readingHintFarUp(int count, String name);

  /// No description provided for @readingHintFarDown.
  ///
  /// In en, this message translates to:
  /// **'{count} steps down from {name}'**
  String readingHintFarDown(int count, String name);

  /// No description provided for @noteNameC.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get noteNameC;

  /// No description provided for @noteNameD.
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get noteNameD;

  /// No description provided for @noteNameE.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get noteNameE;

  /// No description provided for @noteNameF.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get noteNameF;

  /// No description provided for @noteNameG.
  ///
  /// In en, this message translates to:
  /// **'G'**
  String get noteNameG;

  /// No description provided for @noteNameA.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get noteNameA;

  /// No description provided for @noteNameB.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get noteNameB;

  /// No description provided for @gamePlaceNoteTreble.
  ///
  /// In en, this message translates to:
  /// **'Place the Note (Treble)'**
  String get gamePlaceNoteTreble;

  /// No description provided for @gamePlaceNoteBass.
  ///
  /// In en, this message translates to:
  /// **'Place the Note (Bass)'**
  String get gamePlaceNoteBass;

  /// No description provided for @gamePlaceNoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the right line or space'**
  String get gamePlaceNoteSubtitle;

  /// No description provided for @placeNotePrompt.
  ///
  /// In en, this message translates to:
  /// **'Place the note {name}!'**
  String placeNotePrompt(String name);

  /// No description provided for @gameMeasureFill.
  ///
  /// In en, this message translates to:
  /// **'Measure Filler'**
  String get gameMeasureFill;

  /// No description provided for @gameMeasureFillSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Complete the measure so it adds up'**
  String get gameMeasureFillSubtitle;

  /// No description provided for @measureFillPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which note completes the measure?'**
  String get measureFillPrompt;

  /// No description provided for @gameScaleDetective.
  ///
  /// In en, this message translates to:
  /// **'Scale Detective'**
  String get gameScaleDetective;

  /// No description provided for @gameScaleDetectiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the note that doesn\'t belong'**
  String get gameScaleDetectiveSubtitle;

  /// No description provided for @gameInScale.
  ///
  /// In en, this message translates to:
  /// **'In the Scale?'**
  String get gameInScale;

  /// No description provided for @gameInScaleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Does the note belong to C major? Swipe or tap'**
  String get gameInScaleSubtitle;

  /// No description provided for @inScalePrompt.
  ///
  /// In en, this message translates to:
  /// **'Is this note in the C major scale?'**
  String get inScalePrompt;

  /// No description provided for @inScaleLabel.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get inScaleLabel;

  /// No description provided for @notInScaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get notInScaleLabel;

  /// No description provided for @scaleDetectivePrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the wrong note in the {name} major scale!'**
  String scaleDetectivePrompt(String name);

  /// No description provided for @scaleDetectivePromptMinor.
  ///
  /// In en, this message translates to:
  /// **'Tap the wrong note in the {name} minor scale!'**
  String scaleDetectivePromptMinor(String name);

  /// No description provided for @gameChordQuiz.
  ///
  /// In en, this message translates to:
  /// **'Chord Quiz'**
  String get gameChordQuiz;

  /// No description provided for @gameChordQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the chord on the staff'**
  String get gameChordQuizSubtitle;

  /// No description provided for @chordQuizPrompt.
  ///
  /// In en, this message translates to:
  /// **'What chord is this?'**
  String get chordQuizPrompt;

  /// No description provided for @majorChordName.
  ///
  /// In en, this message translates to:
  /// **'{name} major'**
  String majorChordName(String name);

  /// No description provided for @gameRomanNumeral.
  ///
  /// In en, this message translates to:
  /// **'Roman Numerals'**
  String get gameRomanNumeral;

  /// No description provided for @gameRomanNumeralSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which scale-degree chord is this? (I, IV, V …)'**
  String get gameRomanNumeralSubtitle;

  /// No description provided for @romanNumeralPrompt.
  ///
  /// In en, this message translates to:
  /// **'In {key} — which chord is this?'**
  String romanNumeralPrompt(String key);

  /// No description provided for @romanNumeralReplay.
  ///
  /// In en, this message translates to:
  /// **'Hear the chord again'**
  String get romanNumeralReplay;

  /// No description provided for @gameHarmonyQuiz.
  ///
  /// In en, this message translates to:
  /// **'Function Quiz'**
  String get gameHarmonyQuiz;

  /// No description provided for @gameHarmonyQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tonic, subdominant or dominant?'**
  String get gameHarmonyQuizSubtitle;

  /// No description provided for @gameSpotParallels.
  ///
  /// In en, this message translates to:
  /// **'Spot the Parallels'**
  String get gameSpotParallels;

  /// No description provided for @gameSpotParallelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clean voice-leading, or forbidden parallels?'**
  String get gameSpotParallelsSubtitle;

  /// No description provided for @spotParallelsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Between these two chords — is the voice-leading clean, or does it slip into parallels?'**
  String get spotParallelsPrompt;

  /// No description provided for @spotParallelsListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get spotParallelsListen;

  /// No description provided for @spotParallelsClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get spotParallelsClean;

  /// No description provided for @spotParallelsParallel.
  ///
  /// In en, this message translates to:
  /// **'Parallels!'**
  String get spotParallelsParallel;

  /// No description provided for @harmonyPrompt.
  ///
  /// In en, this message translates to:
  /// **'What is this chord\'s function in {key}?'**
  String harmonyPrompt(String key);

  /// No description provided for @keyMajorName.
  ///
  /// In en, this message translates to:
  /// **'{name} major'**
  String keyMajorName(String name);

  /// No description provided for @harmonicTonic.
  ///
  /// In en, this message translates to:
  /// **'Tonic'**
  String get harmonicTonic;

  /// No description provided for @harmonicSubdominant.
  ///
  /// In en, this message translates to:
  /// **'Subdominant'**
  String get harmonicSubdominant;

  /// No description provided for @harmonicDominant.
  ///
  /// In en, this message translates to:
  /// **'Dominant'**
  String get harmonicDominant;

  /// No description provided for @gameFunctionEar.
  ///
  /// In en, this message translates to:
  /// **'Hear the Function'**
  String get gameFunctionEar;

  /// No description provided for @gameFunctionEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen for tonic, subdominant or dominant'**
  String get gameFunctionEarSubtitle;

  /// No description provided for @functionEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen to the home chords in {key}, then name the last one'**
  String functionEarPrompt(String key);

  /// No description provided for @functionEarReplayHint.
  ///
  /// In en, this message translates to:
  /// **'Hear the key, then the chord again'**
  String get functionEarReplayHint;

  /// No description provided for @functionEarTargetAgain.
  ///
  /// In en, this message translates to:
  /// **'Just the chord'**
  String get functionEarTargetAgain;

  /// No description provided for @gameEchoSequence.
  ///
  /// In en, this message translates to:
  /// **'Sound Echo'**
  String get gameEchoSequence;

  /// No description provided for @gameEchoSequenceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Watch, listen, then repeat the tune'**
  String get gameEchoSequenceSubtitle;

  /// No description provided for @echoWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch and listen…'**
  String get echoWatch;

  /// No description provided for @echoRepeat.
  ///
  /// In en, this message translates to:
  /// **'Your turn — repeat it!'**
  String get echoRepeat;

  /// No description provided for @echoLength.
  ///
  /// In en, this message translates to:
  /// **'Length: {count}'**
  String echoLength(int count);

  /// No description provided for @gameMajorMinorEar.
  ///
  /// In en, this message translates to:
  /// **'Major or Minor?'**
  String get gameMajorMinorEar;

  /// No description provided for @gameMajorMinorEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen closely and decide'**
  String get gameMajorMinorEarSubtitle;

  /// No description provided for @gameModulation.
  ///
  /// In en, this message translates to:
  /// **'Key Change?'**
  String get gameModulation;

  /// No description provided for @gameModulationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Does the tune move to a new key?'**
  String get gameModulationSubtitle;

  /// No description provided for @modulationPrompt.
  ///
  /// In en, this message translates to:
  /// **'Does it stay in one key, or change key?'**
  String get modulationPrompt;

  /// No description provided for @modulationSame.
  ///
  /// In en, this message translates to:
  /// **'Same key'**
  String get modulationSame;

  /// No description provided for @modulationChanged.
  ///
  /// In en, this message translates to:
  /// **'Key changed'**
  String get modulationChanged;

  /// No description provided for @primerModulationTitle.
  ///
  /// In en, this message translates to:
  /// **'Same key, or a new one?'**
  String get primerModulationTitle;

  /// No description provided for @primerModulationStay.
  ///
  /// In en, this message translates to:
  /// **'A tune has a home note. Here it climbs and comes back to the same home both times — it stays in one key.'**
  String get primerModulationStay;

  /// No description provided for @primerModulationMove.
  ///
  /// In en, this message translates to:
  /// **'This time the second half is lifted higher, landing on a new home note. The music has changed key — that is modulation.'**
  String get primerModulationMove;

  /// No description provided for @listenMajorMinorPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Does it sound major or minor?'**
  String get listenMajorMinorPrompt;

  /// No description provided for @listenAgain.
  ///
  /// In en, this message translates to:
  /// **'Hear it again'**
  String get listenAgain;

  /// No description provided for @majorLabel.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get majorLabel;

  /// No description provided for @minorLabel.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get minorLabel;

  /// No description provided for @diminishedLabel.
  ///
  /// In en, this message translates to:
  /// **'Diminished'**
  String get diminishedLabel;

  /// No description provided for @augmentedLabel.
  ///
  /// In en, this message translates to:
  /// **'Augmented'**
  String get augmentedLabel;

  /// No description provided for @gameMajorMinorSort.
  ///
  /// In en, this message translates to:
  /// **'Major or Minor?'**
  String get gameMajorMinorSort;

  /// No description provided for @gameMajorMinorSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read each triad and sort it by quality'**
  String get gameMajorMinorSortSubtitle;

  /// No description provided for @majorMinorSortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Drag each chord into its basket'**
  String get majorMinorSortPrompt;

  /// No description provided for @listenChordQualityPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Which chord quality is it?'**
  String get listenChordQualityPrompt;

  /// No description provided for @gameIntervalEar.
  ///
  /// In en, this message translates to:
  /// **'Interval Detective'**
  String get gameIntervalEar;

  /// No description provided for @gameIntervalEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How far apart are two notes?'**
  String get gameIntervalEarSubtitle;

  /// No description provided for @listenIntervalPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! What interval is this?'**
  String get listenIntervalPrompt;

  /// No description provided for @intervalSecond.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get intervalSecond;

  /// No description provided for @intervalThird.
  ///
  /// In en, this message translates to:
  /// **'Third'**
  String get intervalThird;

  /// No description provided for @intervalFourth.
  ///
  /// In en, this message translates to:
  /// **'Fourth'**
  String get intervalFourth;

  /// No description provided for @intervalFifth.
  ///
  /// In en, this message translates to:
  /// **'Fifth'**
  String get intervalFifth;

  /// No description provided for @intervalSixth.
  ///
  /// In en, this message translates to:
  /// **'Sixth'**
  String get intervalSixth;

  /// No description provided for @intervalOctave.
  ///
  /// In en, this message translates to:
  /// **'Octave'**
  String get intervalOctave;

  /// No description provided for @gameTriadSeventh.
  ///
  /// In en, this message translates to:
  /// **'Triad or Seventh?'**
  String get gameTriadSeventh;

  /// No description provided for @gameTriadSeventhSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hear a chord — three notes, or four with a seventh?'**
  String get gameTriadSeventhSubtitle;

  /// No description provided for @triadSeventhPrompt.
  ///
  /// In en, this message translates to:
  /// **'Triad or seventh chord?'**
  String get triadSeventhPrompt;

  /// No description provided for @triadLabel.
  ///
  /// In en, this message translates to:
  /// **'Triad'**
  String get triadLabel;

  /// No description provided for @seventhLabel.
  ///
  /// In en, this message translates to:
  /// **'Seventh'**
  String get seventhLabel;

  /// No description provided for @gameSeventhEar.
  ///
  /// In en, this message translates to:
  /// **'Which Seventh?'**
  String get gameSeventhEar;

  /// No description provided for @gameSeventhEarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the flavour of a seventh chord'**
  String get gameSeventhEarSubtitle;

  /// No description provided for @seventhEarPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen. What kind of seventh chord is it?'**
  String get seventhEarPrompt;

  /// No description provided for @seventhMajorLabel.
  ///
  /// In en, this message translates to:
  /// **'Major 7'**
  String get seventhMajorLabel;

  /// No description provided for @seventhDominantLabel.
  ///
  /// In en, this message translates to:
  /// **'Dominant 7'**
  String get seventhDominantLabel;

  /// No description provided for @seventhMinorLabel.
  ///
  /// In en, this message translates to:
  /// **'Minor 7'**
  String get seventhMinorLabel;

  /// No description provided for @seventhHalfDimLabel.
  ///
  /// In en, this message translates to:
  /// **'Half-diminished'**
  String get seventhHalfDimLabel;

  /// No description provided for @gameSingInterval.
  ///
  /// In en, this message translates to:
  /// **'Sing the Interval'**
  String get gameSingInterval;

  /// No description provided for @gameSingIntervalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hear an interval, sing the top note back'**
  String get gameSingIntervalSubtitle;

  /// No description provided for @singIntervalPrompt.
  ///
  /// In en, this message translates to:
  /// **'Sing the top note — a {interval} up!'**
  String singIntervalPrompt(String interval);

  /// No description provided for @gameTriadBuilder.
  ///
  /// In en, this message translates to:
  /// **'Triad Builder'**
  String get gameTriadBuilder;

  /// No description provided for @gameTriadBuilderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stack the chord on the staff'**
  String get gameTriadBuilderSubtitle;

  /// No description provided for @triadBuilderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Build the {name} major triad!'**
  String triadBuilderPrompt(String name);

  /// No description provided for @gameScaleBuilder.
  ///
  /// In en, this message translates to:
  /// **'Scale Builder'**
  String get gameScaleBuilder;

  /// No description provided for @gameScaleBuilderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build the scale step by step'**
  String get gameScaleBuilderSubtitle;

  /// No description provided for @scaleBuilderPromptMinor.
  ///
  /// In en, this message translates to:
  /// **'Build the {name} minor scale — tap the next note!'**
  String scaleBuilderPromptMinor(String name);

  /// No description provided for @scaleBuilderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Build the {name} major scale — tap the next note!'**
  String scaleBuilderPrompt(String name);

  /// No description provided for @gameCadenceWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Cadence Workshop'**
  String get gameCadenceWorkshop;

  /// No description provided for @gameCadenceWorkshopSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build T–S–D–T cadences'**
  String get gameCadenceWorkshopSubtitle;

  /// No description provided for @cadencePrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the {function} in {key}!'**
  String cadencePrompt(String function, String key);

  /// No description provided for @gameRhythmTap.
  ///
  /// In en, this message translates to:
  /// **'Rhythm Echo'**
  String get gameRhythmTap;

  /// No description provided for @gameRhythmTapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen and tap it back'**
  String get gameRhythmTapSubtitle;

  /// No description provided for @rhythmTapPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the rhythm — hold the long notes!'**
  String get rhythmTapPrompt;

  /// No description provided for @tapHere.
  ///
  /// In en, this message translates to:
  /// **'Tap here!'**
  String get tapHere;

  /// No description provided for @rhythmTapHold.
  ///
  /// In en, this message translates to:
  /// **'Holding…'**
  String get rhythmTapHold;

  /// No description provided for @gameBeatCount.
  ///
  /// In en, this message translates to:
  /// **'Count the Beats'**
  String get gameBeatCount;

  /// No description provided for @gameBeatCountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dots and ties add up — how long is it?'**
  String get gameBeatCountSubtitle;

  /// No description provided for @gameBeatSort.
  ///
  /// In en, this message translates to:
  /// **'Sort the Beats'**
  String get gameBeatSort;

  /// No description provided for @gameBeatSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drag each note to its beat bucket'**
  String get gameBeatSortSubtitle;

  /// No description provided for @beatSortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Drag each note into the right bucket!'**
  String get beatSortPrompt;

  /// No description provided for @beatCountPrompt.
  ///
  /// In en, this message translates to:
  /// **'How many beats does this last? (♩ = 1)'**
  String get beatCountPrompt;

  /// No description provided for @gameMeterDetective.
  ///
  /// In en, this message translates to:
  /// **'Meter Detective'**
  String get gameMeterDetective;

  /// No description provided for @gameMeterDetectiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'March or waltz? Feel the beat'**
  String get gameMeterDetectiveSubtitle;

  /// No description provided for @meterDetectivePrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! How many beats per measure?'**
  String get meterDetectivePrompt;

  /// No description provided for @gameMelodyEcho.
  ///
  /// In en, this message translates to:
  /// **'Melody Echo'**
  String get gameMelodyEcho;

  /// No description provided for @gameMelodyEchoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the melody you heard'**
  String get gameMelodyEchoSubtitle;

  /// No description provided for @melodyEchoPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Which melody did you hear?'**
  String get melodyEchoPrompt;

  /// No description provided for @gameMelodyDictation.
  ///
  /// In en, this message translates to:
  /// **'Melody Dictation'**
  String get gameMelodyDictation;

  /// No description provided for @gameMelodyDictationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hear it, then write it on the staff'**
  String get gameMelodyDictationSubtitle;

  /// No description provided for @gameNoteMemory.
  ///
  /// In en, this message translates to:
  /// **'Note Match'**
  String get gameNoteMemory;

  /// No description provided for @gameNoteMemorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Memory game: match notes to their names'**
  String get gameNoteMemorySubtitle;

  /// No description provided for @gameNoteOrder.
  ///
  /// In en, this message translates to:
  /// **'Note Order'**
  String get gameNoteOrder;

  /// No description provided for @gameNoteOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the notes from lowest to highest'**
  String get gameNoteOrderSubtitle;

  /// No description provided for @gameValueOrder.
  ///
  /// In en, this message translates to:
  /// **'Longest First'**
  String get gameValueOrder;

  /// No description provided for @gameTempoOrder.
  ///
  /// In en, this message translates to:
  /// **'Slow to Fast'**
  String get gameTempoOrder;

  /// No description provided for @gameTempoOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Put the tempo words in order from slowest to fastest'**
  String get gameTempoOrderSubtitle;

  /// No description provided for @tempoOrderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the tempo words from slowest to fastest!'**
  String get tempoOrderPrompt;

  /// No description provided for @tempoOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Largo is the slowest, Presto is the fastest.'**
  String get tempoOrderHint;

  /// No description provided for @gameDynamicsOrder.
  ///
  /// In en, this message translates to:
  /// **'Soft to Loud'**
  String get gameDynamicsOrder;

  /// No description provided for @gameDynamicsOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Put the dynamic marks in order from softest to loudest'**
  String get gameDynamicsOrderSubtitle;

  /// No description provided for @dynamicsOrderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the dynamics from softest to loudest!'**
  String get dynamicsOrderPrompt;

  /// No description provided for @dynamicsOrderHint.
  ///
  /// In en, this message translates to:
  /// **'pp is the softest, ff is the loudest.'**
  String get dynamicsOrderHint;

  /// No description provided for @gameValueOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Order the note values by length'**
  String get gameValueOrderSubtitle;

  /// No description provided for @gameOddOneOut.
  ///
  /// In en, this message translates to:
  /// **'Odd One Out'**
  String get gameOddOneOut;

  /// No description provided for @gameOddOneOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two notes share a name — tap the odd one'**
  String get gameOddOneOutSubtitle;

  /// No description provided for @oddOneOutPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which note is the odd one out?'**
  String get oddOneOutPrompt;

  /// No description provided for @oddOneOutHint.
  ///
  /// In en, this message translates to:
  /// **'Two notes have the same letter name. Tap the different one!'**
  String get oddOneOutHint;

  /// No description provided for @gameNoteWhack.
  ///
  /// In en, this message translates to:
  /// **'Note Whack'**
  String get gameNoteWhack;

  /// No description provided for @gameNoteWhackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Whack the notes with the called name'**
  String get gameNoteWhackSubtitle;

  /// No description provided for @noteWhackPrompt.
  ///
  /// In en, this message translates to:
  /// **'Whack:'**
  String get noteWhackPrompt;

  /// No description provided for @noteWhackHint.
  ///
  /// In en, this message translates to:
  /// **'Tap every note that matches — a wrong whack costs a heart!'**
  String get noteWhackHint;

  /// No description provided for @gameCharades.
  ///
  /// In en, this message translates to:
  /// **'Fast or Loud?'**
  String get gameCharades;

  /// No description provided for @gameCharadesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the tempo or the dynamics you hear'**
  String get gameCharadesSubtitle;

  /// No description provided for @charadesTempoPrompt.
  ///
  /// In en, this message translates to:
  /// **'How fast is it?'**
  String get charadesTempoPrompt;

  /// No description provided for @charadesDynamicsPrompt.
  ///
  /// In en, this message translates to:
  /// **'How loud is it?'**
  String get charadesDynamicsPrompt;

  /// No description provided for @gameIntervalLadder.
  ///
  /// In en, this message translates to:
  /// **'Interval Ladder'**
  String get gameIntervalLadder;

  /// No description provided for @gameIntervalLadderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Climb the interval from the base note'**
  String get gameIntervalLadderSubtitle;

  /// No description provided for @intervalLadderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the note the arrow points to!'**
  String get intervalLadderPrompt;

  /// No description provided for @intervalLadderHint.
  ///
  /// In en, this message translates to:
  /// **'▲ up, ▼ down. The number is the interval (3 = a third).'**
  String get intervalLadderHint;

  /// No description provided for @gameStaffRunner.
  ///
  /// In en, this message translates to:
  /// **'Staff Runner'**
  String get gameStaffRunner;

  /// No description provided for @gameStaffRunnerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name notes before the timer runs out'**
  String get gameStaffRunnerSubtitle;

  /// No description provided for @gameChordGripHero.
  ///
  /// In en, this message translates to:
  /// **'Chord Grip Hero'**
  String get gameChordGripHero;

  /// No description provided for @gameChordGripHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Press all the chord keys before it lands'**
  String get gameChordGripHeroSubtitle;

  /// No description provided for @chordGripHint.
  ///
  /// In en, this message translates to:
  /// **'Press every glowing key!'**
  String get chordGripHint;

  /// No description provided for @gameNoteSnake.
  ///
  /// In en, this message translates to:
  /// **'Note Snake'**
  String get gameNoteSnake;

  /// No description provided for @gameNoteSnakeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Steer the snake to eat the matching note'**
  String get gameNoteSnakeSubtitle;

  /// No description provided for @noteSnakePrompt.
  ///
  /// In en, this message translates to:
  /// **'Eat this note:'**
  String get noteSnakePrompt;

  /// No description provided for @recitalTitle.
  ///
  /// In en, this message translates to:
  /// **'Recital'**
  String get recitalTitle;

  /// No description provided for @recitalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Play a recital'**
  String get recitalTooltip;

  /// No description provided for @recitalStart.
  ///
  /// In en, this message translates to:
  /// **'Start a recital'**
  String get recitalStart;

  /// No description provided for @recitalIntro.
  ///
  /// In en, this message translates to:
  /// **'Play a handful of games in a row as a showcase, then take a bow.'**
  String get recitalIntro;

  /// No description provided for @recitalProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} pieces performed'**
  String recitalProgress(int done, int total);

  /// No description provided for @recitalCurtainCall.
  ///
  /// In en, this message translates to:
  /// **'Bravo!'**
  String get recitalCurtainCall;

  /// No description provided for @recitalDone.
  ///
  /// In en, this message translates to:
  /// **'Take a bow'**
  String get recitalDone;

  /// No description provided for @gameStrumToy.
  ///
  /// In en, this message translates to:
  /// **'Strum Toy'**
  String get gameStrumToy;

  /// No description provided for @gameStrumToySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a chord and strum a free jam'**
  String get gameStrumToySubtitle;

  /// No description provided for @strumToyHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe across the strings to strum, or tap one to pluck.'**
  String get strumToyHint;

  /// No description provided for @gameNameThatChord.
  ///
  /// In en, this message translates to:
  /// **'Name That Chord'**
  String get gameNameThatChord;

  /// No description provided for @gameNameThatChordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read or hear a chord, pick its symbol'**
  String get gameNameThatChordSubtitle;

  /// No description provided for @nameThatChordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which chord is this?'**
  String get nameThatChordPrompt;

  /// No description provided for @gameChordChart.
  ///
  /// In en, this message translates to:
  /// **'Chord Chart'**
  String get gameChordChart;

  /// No description provided for @gameChordChartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the chord symbol, find its notation'**
  String get gameChordChartSubtitle;

  /// No description provided for @chordChartPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which notation is this chord symbol?'**
  String get chordChartPrompt;

  /// No description provided for @curriculumTitle.
  ///
  /// In en, this message translates to:
  /// **'Topics by level'**
  String get curriculumTitle;

  /// No description provided for @curriculumTooltip.
  ///
  /// In en, this message translates to:
  /// **'Topics by level'**
  String get curriculumTooltip;

  /// No description provided for @curSchoolYears.
  ///
  /// In en, this message translates to:
  /// **'By level'**
  String get curSchoolYears;

  /// No description provided for @curLevelGrades12.
  ///
  /// In en, this message translates to:
  /// **'Level 1'**
  String get curLevelGrades12;

  /// No description provided for @curLevelGrades34.
  ///
  /// In en, this message translates to:
  /// **'Level 2'**
  String get curLevelGrades34;

  /// No description provided for @curLevelGrades56.
  ///
  /// In en, this message translates to:
  /// **'Level 3'**
  String get curLevelGrades56;

  /// No description provided for @curLevelGrades78.
  ///
  /// In en, this message translates to:
  /// **'Level 4'**
  String get curLevelGrades78;

  /// No description provided for @curLevelGrades910.
  ///
  /// In en, this message translates to:
  /// **'Level 5'**
  String get curLevelGrades910;

  /// No description provided for @curTopicNoteReading.
  ///
  /// In en, this message translates to:
  /// **'Note reading'**
  String get curTopicNoteReading;

  /// No description provided for @curTopicNoteValues.
  ///
  /// In en, this message translates to:
  /// **'Note values & rhythm'**
  String get curTopicNoteValues;

  /// No description provided for @curTopicMeter.
  ///
  /// In en, this message translates to:
  /// **'Time & metre'**
  String get curTopicMeter;

  /// No description provided for @curTopicDynamics.
  ///
  /// In en, this message translates to:
  /// **'Dynamics & tempo'**
  String get curTopicDynamics;

  /// No description provided for @curTopicScales.
  ///
  /// In en, this message translates to:
  /// **'Scales & keys'**
  String get curTopicScales;

  /// No description provided for @curTopicIntervals.
  ///
  /// In en, this message translates to:
  /// **'Intervals'**
  String get curTopicIntervals;

  /// No description provided for @curTopicChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get curTopicChords;

  /// No description provided for @curTopicHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony & cadences'**
  String get curTopicHarmony;

  /// No description provided for @curTopicTransposition.
  ///
  /// In en, this message translates to:
  /// **'Transposition'**
  String get curTopicTransposition;

  /// No description provided for @curTopicEar.
  ///
  /// In en, this message translates to:
  /// **'Ear training'**
  String get curTopicEar;

  /// No description provided for @curTopicSightReading.
  ///
  /// In en, this message translates to:
  /// **'Sight-reading'**
  String get curTopicSightReading;

  /// No description provided for @curReadiness.
  ///
  /// In en, this message translates to:
  /// **'{pct}% ready'**
  String curReadiness(int pct);

  /// No description provided for @curPracticeLevel.
  ///
  /// In en, this message translates to:
  /// **'Practise this level'**
  String get curPracticeLevel;

  /// No description provided for @curContinueHere.
  ///
  /// In en, this message translates to:
  /// **'Continue here'**
  String get curContinueHere;

  /// No description provided for @homeContinueTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get homeContinueTitle;

  /// No description provided for @homeContinueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{level} · next up: {topic}'**
  String homeContinueSubtitle(String level, String topic);

  /// No description provided for @curPractiseWeakest.
  ///
  /// In en, this message translates to:
  /// **'Practise your weakest topic'**
  String get curPractiseWeakest;

  /// No description provided for @curTopicsHeader.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get curTopicsHeader;

  /// No description provided for @curGuideNote.
  ///
  /// In en, this message translates to:
  /// **'A practice guide — topics arranged by level, distilled from public school curricula.'**
  String get curGuideNote;

  /// No description provided for @curNoGames.
  ///
  /// In en, this message translates to:
  /// **'No games for this topic yet'**
  String get curNoGames;

  /// No description provided for @gameChordBuilder.
  ///
  /// In en, this message translates to:
  /// **'Chord Builder'**
  String get gameChordBuilder;

  /// No description provided for @gameChordBuilderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build the named chord — any voicing counts'**
  String get gameChordBuilderSubtitle;

  /// No description provided for @chordBuilderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Build a {chord} chord'**
  String chordBuilderPrompt(String chord);

  /// No description provided for @chordBuilderHint.
  ///
  /// In en, this message translates to:
  /// **'Tap three notes onto the staff. Any octave or inversion works.'**
  String get chordBuilderHint;

  /// No description provided for @chordBuilderClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get chordBuilderClear;

  /// No description provided for @chordBuilderCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get chordBuilderCheck;

  /// No description provided for @moduleTranspose.
  ///
  /// In en, this message translates to:
  /// **'Transposing'**
  String get moduleTranspose;

  /// No description provided for @moduleTransposeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Written vs concert pitch'**
  String get moduleTransposeSubtitle;

  /// No description provided for @gameConcertPitch.
  ///
  /// In en, this message translates to:
  /// **'Concert Pitch'**
  String get gameConcertPitch;

  /// No description provided for @gameConcertPitchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the note that really sounds'**
  String get gameConcertPitchSubtitle;

  /// No description provided for @concertPitchPrompt.
  ///
  /// In en, this message translates to:
  /// **'A {instrument} reads this note. What sounds?'**
  String concertPitchPrompt(String instrument);

  /// No description provided for @concertPitchHint.
  ///
  /// In en, this message translates to:
  /// **'A transposing instrument sounds a different note than written.'**
  String get concertPitchHint;

  /// No description provided for @concertInstrumentBb.
  ///
  /// In en, this message translates to:
  /// **'B♭ Trumpet'**
  String get concertInstrumentBb;

  /// No description provided for @concertInstrumentEb.
  ///
  /// In en, this message translates to:
  /// **'E♭ Alto Sax'**
  String get concertInstrumentEb;

  /// No description provided for @concertInstrumentF.
  ///
  /// In en, this message translates to:
  /// **'F Horn'**
  String get concertInstrumentF;

  /// No description provided for @gameTransposeWrite.
  ///
  /// In en, this message translates to:
  /// **'Write It for the Instrument'**
  String get gameTransposeWrite;

  /// No description provided for @gameTransposeWriteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the note the instrument must read'**
  String get gameTransposeWriteSubtitle;

  /// No description provided for @transposeWritePrompt.
  ///
  /// In en, this message translates to:
  /// **'What note does a {instrument} read to sound this?'**
  String transposeWritePrompt(String instrument);

  /// No description provided for @transposeWriteHint.
  ///
  /// In en, this message translates to:
  /// **'A transposing instrument reads a different note than sounds.'**
  String get transposeWriteHint;

  /// No description provided for @gameBowing.
  ///
  /// In en, this message translates to:
  /// **'Bowing'**
  String get gameBowing;

  /// No description provided for @gameBowingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the up-bow and down-bow marks'**
  String get gameBowingSubtitle;

  /// No description provided for @bowingPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which bow stroke is marked?'**
  String get bowingPrompt;

  /// No description provided for @bowDown.
  ///
  /// In en, this message translates to:
  /// **'Down-bow'**
  String get bowDown;

  /// No description provided for @bowUp.
  ///
  /// In en, this message translates to:
  /// **'Up-bow'**
  String get bowUp;

  /// No description provided for @gameWhichBeat.
  ///
  /// In en, this message translates to:
  /// **'Which Beat?'**
  String get gameWhichBeat;

  /// No description provided for @gameWhichBeatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the beat the coloured note starts on'**
  String get gameWhichBeatSubtitle;

  /// No description provided for @whichBeatPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which beat does the coloured note fall on?'**
  String get whichBeatPrompt;

  /// No description provided for @gameStrongBeat.
  ///
  /// In en, this message translates to:
  /// **'Strong Beat?'**
  String get gameStrongBeat;

  /// No description provided for @gameStrongBeatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Is the marked beat strong or weak?'**
  String get gameStrongBeatSubtitle;

  /// No description provided for @strongBeatPrompt.
  ///
  /// In en, this message translates to:
  /// **'Beat {beat}: is it a strong or a weak beat?'**
  String strongBeatPrompt(int beat);

  /// No description provided for @strongBeatStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get strongBeatStrong;

  /// No description provided for @strongBeatWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get strongBeatWeak;

  /// No description provided for @strongBeatReplay.
  ///
  /// In en, this message translates to:
  /// **'Hear the beats again'**
  String get strongBeatReplay;

  /// No description provided for @workshopExportAbc.
  ///
  /// In en, this message translates to:
  /// **'Export ABC'**
  String get workshopExportAbc;

  /// No description provided for @workshopCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get workshopCopy;

  /// No description provided for @workshopCopied.
  ///
  /// In en, this message translates to:
  /// **'ABC copied to clipboard'**
  String get workshopCopied;

  /// No description provided for @gameTimeSignature.
  ///
  /// In en, this message translates to:
  /// **'Time Signatures'**
  String get gameTimeSignature;

  /// No description provided for @gameTimeSignatureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the signature (incl. C and cut time)'**
  String get gameTimeSignatureSubtitle;

  /// No description provided for @timeSignaturePrompt.
  ///
  /// In en, this message translates to:
  /// **'How many beats are in one bar?'**
  String get timeSignaturePrompt;

  /// No description provided for @gameDuet.
  ///
  /// In en, this message translates to:
  /// **'Duet'**
  String get gameDuet;

  /// No description provided for @gameDuetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the highlighted part in a two-staff score'**
  String get gameDuetSubtitle;

  /// No description provided for @duetPrompt.
  ///
  /// In en, this message translates to:
  /// **'Name the highlighted note'**
  String get duetPrompt;

  /// No description provided for @gameReadVoice.
  ///
  /// In en, this message translates to:
  /// **'Read the Voice'**
  String get gameReadVoice;

  /// No description provided for @gameReadVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow one voice in a chord (Soprano to Bass)'**
  String get gameReadVoiceSubtitle;

  /// No description provided for @readVoicePrompt.
  ///
  /// In en, this message translates to:
  /// **'Which note does the {voice} sing?'**
  String readVoicePrompt(String voice);

  /// No description provided for @readVoiceHear.
  ///
  /// In en, this message translates to:
  /// **'Hear this voice'**
  String get readVoiceHear;

  /// No description provided for @voiceSoprano.
  ///
  /// In en, this message translates to:
  /// **'Soprano'**
  String get voiceSoprano;

  /// No description provided for @voiceAlto.
  ///
  /// In en, this message translates to:
  /// **'Alto'**
  String get voiceAlto;

  /// No description provided for @voiceTenor.
  ///
  /// In en, this message translates to:
  /// **'Tenor'**
  String get voiceTenor;

  /// No description provided for @voiceBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get voiceBass;

  /// No description provided for @gameWhichVoice.
  ///
  /// In en, this message translates to:
  /// **'Which Voice?'**
  String get gameWhichVoice;

  /// No description provided for @gameWhichVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The highlighted note — Soprano, Alto, Tenor or Bass?'**
  String get gameWhichVoiceSubtitle;

  /// No description provided for @whichVoicePrompt.
  ///
  /// In en, this message translates to:
  /// **'Which voice sings the highlighted note?'**
  String get whichVoicePrompt;

  /// No description provided for @gameHearVoice.
  ///
  /// In en, this message translates to:
  /// **'Hear the Voice'**
  String get gameHearVoice;

  /// No description provided for @gameHearVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen — which voice do you hear alone?'**
  String get gameHearVoiceSubtitle;

  /// No description provided for @hearVoicePrompt.
  ///
  /// In en, this message translates to:
  /// **'The chord plays, then one voice. Which voice was it?'**
  String get hearVoicePrompt;

  /// No description provided for @gameSpacingRead.
  ///
  /// In en, this message translates to:
  /// **'Close or Open?'**
  String get gameSpacingRead;

  /// No description provided for @gameSpacingReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the SATB spacing — bunched or spread out?'**
  String get gameSpacingReadSubtitle;

  /// No description provided for @spacingReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are the upper voices close or open?'**
  String get spacingReadPrompt;

  /// No description provided for @spacingClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get spacingClose;

  /// No description provided for @spacingOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get spacingOpen;

  /// No description provided for @hearVoiceReplay.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get hearVoiceReplay;

  /// No description provided for @gamePerformIt.
  ///
  /// In en, this message translates to:
  /// **'Perform It'**
  String get gamePerformIt;

  /// No description provided for @gamePerformItSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play or sing the note you see'**
  String get gamePerformItSubtitle;

  /// No description provided for @performItPrompt.
  ///
  /// In en, this message translates to:
  /// **'Play or sing this note!'**
  String get performItPrompt;

  /// No description provided for @performItOnTarget.
  ///
  /// In en, this message translates to:
  /// **'Got it!'**
  String get performItOnTarget;

  /// No description provided for @performItSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get performItSkip;

  /// No description provided for @gameSingBack.
  ///
  /// In en, this message translates to:
  /// **'Sing Back'**
  String get gameSingBack;

  /// No description provided for @gameSingBackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hear a note, then sing it back'**
  String get gameSingBackSubtitle;

  /// No description provided for @singBackPrompt.
  ///
  /// In en, this message translates to:
  /// **'Sing the note you heard!'**
  String get singBackPrompt;

  /// No description provided for @singBackListen.
  ///
  /// In en, this message translates to:
  /// **'Hear it again'**
  String get singBackListen;

  /// No description provided for @gameCelloPlayIt.
  ///
  /// In en, this message translates to:
  /// **'Play It'**
  String get gameCelloPlayIt;

  /// No description provided for @gameCelloPlayItSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play the note on your real cello — the mic listens'**
  String get gameCelloPlayItSubtitle;

  /// No description provided for @celloPlayItPrompt.
  ///
  /// In en, this message translates to:
  /// **'Play this note on your cello!'**
  String get celloPlayItPrompt;

  /// No description provided for @celloPlayItOpenString.
  ///
  /// In en, this message translates to:
  /// **'{string} string — open'**
  String celloPlayItOpenString(String string);

  /// No description provided for @celloPlayItFingered.
  ///
  /// In en, this message translates to:
  /// **'{string} string — finger {finger}'**
  String celloPlayItFingered(String string, int finger);

  /// No description provided for @moduleDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get moduleDrums;

  /// No description provided for @moduleDrumsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read and play rhythms'**
  String get moduleDrumsSubtitle;

  /// No description provided for @gameDrumRead.
  ///
  /// In en, this message translates to:
  /// **'Drum Read'**
  String get gameDrumRead;

  /// No description provided for @gameDrumReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the rhythm and tap it on the drum'**
  String get gameDrumReadSubtitle;

  /// No description provided for @drumReadHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the drum on each note, in time with the click.'**
  String get drumReadHint;

  /// No description provided for @drumReadGo.
  ///
  /// In en, this message translates to:
  /// **'Play!'**
  String get drumReadGo;

  /// No description provided for @beatsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 beat} other{{count} beats}}'**
  String beatsCount(int count);

  /// No description provided for @clefBass.
  ///
  /// In en, this message translates to:
  /// **'Bass clef'**
  String get clefBass;

  /// No description provided for @clefTenor.
  ///
  /// In en, this message translates to:
  /// **'Tenor clef'**
  String get clefTenor;

  /// No description provided for @gameLineSpace.
  ///
  /// In en, this message translates to:
  /// **'Line or Space?'**
  String get gameLineSpace;

  /// No description provided for @gameLineSpaceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe: is the note on a line or in a space?'**
  String get gameLineSpaceSubtitle;

  /// No description provided for @gameFallingNotes.
  ///
  /// In en, this message translates to:
  /// **'Falling Notes'**
  String get gameFallingNotes;

  /// No description provided for @gameFallingNotesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the notes before they land!'**
  String get gameFallingNotesSubtitle;

  /// No description provided for @gameConnectLine.
  ///
  /// In en, this message translates to:
  /// **'Connect the Notes'**
  String get gameConnectLine;

  /// No description provided for @gameConnectLineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Draw a line from each note to its name'**
  String get gameConnectLineSubtitle;

  /// No description provided for @connectLinePrompt.
  ///
  /// In en, this message translates to:
  /// **'Connect each note to its name!'**
  String get connectLinePrompt;

  /// No description provided for @gameLedgerLeap.
  ///
  /// In en, this message translates to:
  /// **'Ledger Leap'**
  String get gameLedgerLeap;

  /// No description provided for @gameLedgerLeapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count the little helper lines above or below the staff'**
  String get gameLedgerLeapSubtitle;

  /// No description provided for @ledgerLeapPrompt.
  ///
  /// In en, this message translates to:
  /// **'How many ledger lines?'**
  String get ledgerLeapPrompt;

  /// No description provided for @gameFallingKeys.
  ///
  /// In en, this message translates to:
  /// **'Falling Keys'**
  String get gameFallingKeys;

  /// No description provided for @gameFallingKeysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play each falling note on the piano before it lands!'**
  String get gameFallingKeysSubtitle;

  /// No description provided for @gameConnectSymbols.
  ///
  /// In en, this message translates to:
  /// **'Connect the Symbols'**
  String get gameConnectSymbols;

  /// No description provided for @gameConnectSymbolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Draw a line from each note value to its name'**
  String get gameConnectSymbolsSubtitle;

  /// No description provided for @connectSymbolsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Connect each symbol to its name!'**
  String get connectSymbolsPrompt;

  /// No description provided for @gameConnectIntervals.
  ///
  /// In en, this message translates to:
  /// **'Connect the Steps'**
  String get gameConnectIntervals;

  /// No description provided for @gameConnectIntervalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count the note-names in each interval and match it to its number'**
  String get gameConnectIntervalsSubtitle;

  /// No description provided for @connectIntervalsPrompt.
  ///
  /// In en, this message translates to:
  /// **'How far apart? Connect each interval to its number!'**
  String get connectIntervalsPrompt;

  /// No description provided for @gameConnectDynamics.
  ///
  /// In en, this message translates to:
  /// **'Connect the Dynamics'**
  String get gameConnectDynamics;

  /// No description provided for @gameConnectDynamicsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each dynamic mark to how loud it means (pp = very soft)'**
  String get gameConnectDynamicsSubtitle;

  /// No description provided for @connectDynamicsPrompt.
  ///
  /// In en, this message translates to:
  /// **'How loud? Connect each mark to its meaning!'**
  String get connectDynamicsPrompt;

  /// No description provided for @dynVerySoft.
  ///
  /// In en, this message translates to:
  /// **'very soft'**
  String get dynVerySoft;

  /// No description provided for @dynSoft.
  ///
  /// In en, this message translates to:
  /// **'soft'**
  String get dynSoft;

  /// No description provided for @dynMediumSoft.
  ///
  /// In en, this message translates to:
  /// **'medium soft'**
  String get dynMediumSoft;

  /// No description provided for @dynMediumLoud.
  ///
  /// In en, this message translates to:
  /// **'medium loud'**
  String get dynMediumLoud;

  /// No description provided for @dynLoud.
  ///
  /// In en, this message translates to:
  /// **'loud'**
  String get dynLoud;

  /// No description provided for @dynVeryLoud.
  ///
  /// In en, this message translates to:
  /// **'very loud'**
  String get dynVeryLoud;

  /// No description provided for @gameConnectRests.
  ///
  /// In en, this message translates to:
  /// **'Connect the Rests'**
  String get gameConnectRests;

  /// No description provided for @gameConnectRestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each rest to the note it lasts as long as'**
  String get gameConnectRestsSubtitle;

  /// No description provided for @connectRestsPrompt.
  ///
  /// In en, this message translates to:
  /// **'How long is the silence? Connect each rest to its note!'**
  String get connectRestsPrompt;

  /// No description provided for @gameConnectTempo.
  ///
  /// In en, this message translates to:
  /// **'Connect the Tempo Words'**
  String get gameConnectTempo;

  /// No description provided for @gameConnectTempoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each Italian tempo word to its meaning (Largo = very slow)'**
  String get gameConnectTempoSubtitle;

  /// No description provided for @connectTempoPrompt.
  ///
  /// In en, this message translates to:
  /// **'How fast? Connect each tempo word to its meaning!'**
  String get connectTempoPrompt;

  /// No description provided for @tempoVerySlow.
  ///
  /// In en, this message translates to:
  /// **'very slow'**
  String get tempoVerySlow;

  /// No description provided for @tempoSlow.
  ///
  /// In en, this message translates to:
  /// **'slow'**
  String get tempoSlow;

  /// No description provided for @tempoWalking.
  ///
  /// In en, this message translates to:
  /// **'walking pace'**
  String get tempoWalking;

  /// No description provided for @tempoModerate.
  ///
  /// In en, this message translates to:
  /// **'moderate'**
  String get tempoModerate;

  /// No description provided for @tempoFast.
  ///
  /// In en, this message translates to:
  /// **'fast'**
  String get tempoFast;

  /// No description provided for @tempoLively.
  ///
  /// In en, this message translates to:
  /// **'lively'**
  String get tempoLively;

  /// No description provided for @tempoVeryFast.
  ///
  /// In en, this message translates to:
  /// **'very fast'**
  String get tempoVeryFast;

  /// No description provided for @explainTitle.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get explainTitle;

  /// No description provided for @explainNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get explainNext;

  /// No description provided for @explainClose.
  ///
  /// In en, this message translates to:
  /// **'Close explanation'**
  String get explainClose;

  /// Typical speed of a tempo term in the answer explanation
  ///
  /// In en, this message translates to:
  /// **'about {bpm} beats per minute'**
  String explainBpm(int bpm);

  /// No description provided for @explainAxisSoft.
  ///
  /// In en, this message translates to:
  /// **'soft'**
  String get explainAxisSoft;

  /// No description provided for @explainAxisLoud.
  ///
  /// In en, this message translates to:
  /// **'loud'**
  String get explainAxisLoud;

  /// No description provided for @explainAxisSlow.
  ///
  /// In en, this message translates to:
  /// **'slow'**
  String get explainAxisSlow;

  /// No description provided for @explainAxisFast.
  ///
  /// In en, this message translates to:
  /// **'fast'**
  String get explainAxisFast;

  /// No description provided for @termPpMeaning.
  ///
  /// In en, this message translates to:
  /// **'very soft'**
  String get termPpMeaning;

  /// No description provided for @termPpInfo.
  ///
  /// In en, this message translates to:
  /// **'Play very gently – almost like a whisper.'**
  String get termPpInfo;

  /// No description provided for @termPMeaning.
  ///
  /// In en, this message translates to:
  /// **'soft'**
  String get termPMeaning;

  /// No description provided for @termPInfo.
  ///
  /// In en, this message translates to:
  /// **'Play quietly and calmly.'**
  String get termPInfo;

  /// No description provided for @termMpMeaning.
  ///
  /// In en, this message translates to:
  /// **'medium soft'**
  String get termMpMeaning;

  /// No description provided for @termMpInfo.
  ///
  /// In en, this message translates to:
  /// **'“Mezzo” means “half”: a little louder than piano, but still quiet.'**
  String get termMpInfo;

  /// No description provided for @termMfMeaning.
  ///
  /// In en, this message translates to:
  /// **'medium loud'**
  String get termMfMeaning;

  /// No description provided for @termMfInfo.
  ///
  /// In en, this message translates to:
  /// **'“Mezzo” means “half”: a little softer than forte – a middle loudness.'**
  String get termMfInfo;

  /// No description provided for @termFMeaning.
  ///
  /// In en, this message translates to:
  /// **'loud'**
  String get termFMeaning;

  /// No description provided for @termFInfo.
  ///
  /// In en, this message translates to:
  /// **'Play strongly and loudly.'**
  String get termFInfo;

  /// No description provided for @termFfMeaning.
  ///
  /// In en, this message translates to:
  /// **'very loud'**
  String get termFfMeaning;

  /// No description provided for @termFfInfo.
  ///
  /// In en, this message translates to:
  /// **'Play with full power – very loudly.'**
  String get termFfInfo;

  /// No description provided for @termCrescMeaning.
  ///
  /// In en, this message translates to:
  /// **'getting louder'**
  String get termCrescMeaning;

  /// No description provided for @termCrescInfo.
  ///
  /// In en, this message translates to:
  /// **'The music grows louder little by little. The hairpin opens up: <'**
  String get termCrescInfo;

  /// No description provided for @termDimMeaning.
  ///
  /// In en, this message translates to:
  /// **'getting softer'**
  String get termDimMeaning;

  /// No description provided for @termDimInfo.
  ///
  /// In en, this message translates to:
  /// **'The music fades little by little. The hairpin closes: > (Decrescendo means the same.)'**
  String get termDimInfo;

  /// No description provided for @termLargoMeaning.
  ///
  /// In en, this message translates to:
  /// **'broad, very slow'**
  String get termLargoMeaning;

  /// No description provided for @termLargoInfo.
  ///
  /// In en, this message translates to:
  /// **'Slow and stately – every note gets plenty of time.'**
  String get termLargoInfo;

  /// No description provided for @termAdagioMeaning.
  ///
  /// In en, this message translates to:
  /// **'slow'**
  String get termAdagioMeaning;

  /// No description provided for @termAdagioInfo.
  ///
  /// In en, this message translates to:
  /// **'Calm and unhurried – “adagio” means roughly “at ease”.'**
  String get termAdagioInfo;

  /// No description provided for @termAndanteMeaning.
  ///
  /// In en, this message translates to:
  /// **'walking pace'**
  String get termAndanteMeaning;

  /// No description provided for @termAndanteInfo.
  ///
  /// In en, this message translates to:
  /// **'About as fast as a relaxed walk.'**
  String get termAndanteInfo;

  /// No description provided for @termModeratoMeaning.
  ///
  /// In en, this message translates to:
  /// **'moderate'**
  String get termModeratoMeaning;

  /// No description provided for @termModeratoInfo.
  ///
  /// In en, this message translates to:
  /// **'Neither slow nor fast – a middle speed.'**
  String get termModeratoInfo;

  /// No description provided for @termAllegroMeaning.
  ///
  /// In en, this message translates to:
  /// **'fast, cheerful'**
  String get termAllegroMeaning;

  /// No description provided for @termAllegroInfo.
  ///
  /// In en, this message translates to:
  /// **'Quick and bright – “allegro” really means “cheerful”.'**
  String get termAllegroInfo;

  /// No description provided for @termVivaceMeaning.
  ///
  /// In en, this message translates to:
  /// **'lively'**
  String get termVivaceMeaning;

  /// No description provided for @termVivaceInfo.
  ///
  /// In en, this message translates to:
  /// **'Lively and spirited, usually a bit faster than Allegro.'**
  String get termVivaceInfo;

  /// No description provided for @termPrestoMeaning.
  ///
  /// In en, this message translates to:
  /// **'very fast'**
  String get termPrestoMeaning;

  /// No description provided for @termPrestoInfo.
  ///
  /// In en, this message translates to:
  /// **'Very fast and nimble.'**
  String get termPrestoInfo;

  /// No description provided for @termAccelMeaning.
  ///
  /// In en, this message translates to:
  /// **'getting faster'**
  String get termAccelMeaning;

  /// No description provided for @termAccelInfo.
  ///
  /// In en, this message translates to:
  /// **'The tempo speeds up little by little – the beats move closer together.'**
  String get termAccelInfo;

  /// No description provided for @termRitMeaning.
  ///
  /// In en, this message translates to:
  /// **'getting slower'**
  String get termRitMeaning;

  /// No description provided for @termRitInfo.
  ///
  /// In en, this message translates to:
  /// **'The tempo slows down little by little – often near the end of a piece.'**
  String get termRitInfo;

  /// No description provided for @termStaccatoMeaning.
  ///
  /// In en, this message translates to:
  /// **'short, detached'**
  String get termStaccatoMeaning;

  /// No description provided for @termStaccatoInfo.
  ///
  /// In en, this message translates to:
  /// **'A dot on the note: play it short, with a little gap after it.'**
  String get termStaccatoInfo;

  /// No description provided for @termLegatoMeaning.
  ///
  /// In en, this message translates to:
  /// **'smooth, connected'**
  String get termLegatoMeaning;

  /// No description provided for @termLegatoInfo.
  ///
  /// In en, this message translates to:
  /// **'The notes flow into each other with no gaps – often shown by a slur.'**
  String get termLegatoInfo;

  /// No description provided for @termTenutoMeaning.
  ///
  /// In en, this message translates to:
  /// **'held'**
  String get termTenutoMeaning;

  /// No description provided for @termTenutoInfo.
  ///
  /// In en, this message translates to:
  /// **'A short line: hold the note for its whole length.'**
  String get termTenutoInfo;

  /// No description provided for @termAccentMeaning.
  ///
  /// In en, this message translates to:
  /// **'stressed'**
  String get termAccentMeaning;

  /// No description provided for @termAccentInfo.
  ///
  /// In en, this message translates to:
  /// **'A wedge >: play this note stronger than the others.'**
  String get termAccentInfo;

  /// No description provided for @termMarcatoMeaning.
  ///
  /// In en, this message translates to:
  /// **'strongly stressed'**
  String get termMarcatoMeaning;

  /// No description provided for @termMarcatoInfo.
  ///
  /// In en, this message translates to:
  /// **'A little roof ^: an even stronger stress than an accent.'**
  String get termMarcatoInfo;

  /// No description provided for @gameConnectBeats.
  ///
  /// In en, this message translates to:
  /// **'Connect the Beats'**
  String get gameConnectBeats;

  /// No description provided for @gameConnectBeatsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each note to how many beats it lasts in 4/4 time'**
  String get gameConnectBeatsSubtitle;

  /// No description provided for @connectBeatsPrompt.
  ///
  /// In en, this message translates to:
  /// **'How many beats? Connect each note to its count (in 4/4)!'**
  String get connectBeatsPrompt;

  /// No description provided for @gameConnectDegrees.
  ///
  /// In en, this message translates to:
  /// **'Connect the Scale Degrees'**
  String get gameConnectDegrees;

  /// No description provided for @gameConnectDegreesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each degree number to its name (1 = Tonic, 5 = Dominant)'**
  String get gameConnectDegreesSubtitle;

  /// No description provided for @connectDegreesPrompt.
  ///
  /// In en, this message translates to:
  /// **'Match each scale-degree number to its name — tap to hear it!'**
  String get connectDegreesPrompt;

  /// No description provided for @degreeTonic.
  ///
  /// In en, this message translates to:
  /// **'Tonic'**
  String get degreeTonic;

  /// No description provided for @degreeSupertonic.
  ///
  /// In en, this message translates to:
  /// **'Supertonic'**
  String get degreeSupertonic;

  /// No description provided for @degreeMediant.
  ///
  /// In en, this message translates to:
  /// **'Mediant'**
  String get degreeMediant;

  /// No description provided for @degreeSubdominant.
  ///
  /// In en, this message translates to:
  /// **'Subdominant'**
  String get degreeSubdominant;

  /// No description provided for @degreeDominant.
  ///
  /// In en, this message translates to:
  /// **'Dominant'**
  String get degreeDominant;

  /// No description provided for @degreeSubmediant.
  ///
  /// In en, this message translates to:
  /// **'Submediant'**
  String get degreeSubmediant;

  /// No description provided for @degreeLeadingTone.
  ///
  /// In en, this message translates to:
  /// **'Leading tone'**
  String get degreeLeadingTone;

  /// No description provided for @gameConnectTime.
  ///
  /// In en, this message translates to:
  /// **'Connect the Time Signatures'**
  String get gameConnectTime;

  /// No description provided for @gameConnectTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each time signature to what its numbers mean'**
  String get gameConnectTimeSubtitle;

  /// No description provided for @connectTimePrompt.
  ///
  /// In en, this message translates to:
  /// **'What do the numbers mean? Connect each time signature to its beats!'**
  String get connectTimePrompt;

  /// No description provided for @timeSigMeaning44.
  ///
  /// In en, this message translates to:
  /// **'Four quarter beats'**
  String get timeSigMeaning44;

  /// No description provided for @timeSigMeaning34.
  ///
  /// In en, this message translates to:
  /// **'Three quarter beats'**
  String get timeSigMeaning34;

  /// No description provided for @timeSigMeaning24.
  ///
  /// In en, this message translates to:
  /// **'Two quarter beats'**
  String get timeSigMeaning24;

  /// No description provided for @timeSigMeaning68.
  ///
  /// In en, this message translates to:
  /// **'Six eighth beats'**
  String get timeSigMeaning68;

  /// No description provided for @timeSigMeaning22.
  ///
  /// In en, this message translates to:
  /// **'Two half beats'**
  String get timeSigMeaning22;

  /// No description provided for @timeSigMeaning98.
  ///
  /// In en, this message translates to:
  /// **'Nine eighth beats'**
  String get timeSigMeaning98;

  /// No description provided for @timeSigMeaning128.
  ///
  /// In en, this message translates to:
  /// **'Twelve eighth beats'**
  String get timeSigMeaning128;

  /// No description provided for @timeSigMeaning54.
  ///
  /// In en, this message translates to:
  /// **'Five quarter beats'**
  String get timeSigMeaning54;

  /// No description provided for @gameConnectKeysig.
  ///
  /// In en, this message translates to:
  /// **'Connect the Key Signatures'**
  String get gameConnectKeysig;

  /// No description provided for @gameConnectKeysigSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each key signature to how many sharps or flats it has'**
  String get gameConnectKeysigSubtitle;

  /// No description provided for @connectKeysigPrompt.
  ///
  /// In en, this message translates to:
  /// **'How many sharps or flats? Connect each key signature to its count!'**
  String get connectKeysigPrompt;

  /// No description provided for @keySigNone.
  ///
  /// In en, this message translates to:
  /// **'No sharps or flats'**
  String get keySigNone;

  /// No description provided for @keySigSharps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sharp} other{{count} sharps}}'**
  String keySigSharps(int count);

  /// No description provided for @keySigFlats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flat} other{{count} flats}}'**
  String keySigFlats(int count);

  /// No description provided for @gameConnectRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Connect the Road Signs'**
  String get gameConnectRoadmap;

  /// No description provided for @gameConnectRoadmapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each navigation sign to what it tells you to do'**
  String get gameConnectRoadmapSubtitle;

  /// No description provided for @connectRoadmapPrompt.
  ///
  /// In en, this message translates to:
  /// **'Read the map! Connect each road sign to what it means.'**
  String get connectRoadmapPrompt;

  /// No description provided for @roadmapDaCapo.
  ///
  /// In en, this message translates to:
  /// **'Go back to the beginning'**
  String get roadmapDaCapo;

  /// No description provided for @roadmapDalSegno.
  ///
  /// In en, this message translates to:
  /// **'Go back to the Segno sign'**
  String get roadmapDalSegno;

  /// No description provided for @roadmapFine.
  ///
  /// In en, this message translates to:
  /// **'The end — stop here'**
  String get roadmapFine;

  /// No description provided for @roadmapCoda.
  ///
  /// In en, this message translates to:
  /// **'Jump to the ending section'**
  String get roadmapCoda;

  /// No description provided for @roadmapSegno.
  ///
  /// In en, this message translates to:
  /// **'The sign you jump back to'**
  String get roadmapSegno;

  /// No description provided for @roadmapAlFine.
  ///
  /// In en, this message translates to:
  /// **'…keep going until Fine'**
  String get roadmapAlFine;

  /// No description provided for @roadmapAlCoda.
  ///
  /// In en, this message translates to:
  /// **'…then jump to the Coda'**
  String get roadmapAlCoda;

  /// No description provided for @beatCount4.
  ///
  /// In en, this message translates to:
  /// **'4 beats'**
  String get beatCount4;

  /// No description provided for @beatCount2.
  ///
  /// In en, this message translates to:
  /// **'2 beats'**
  String get beatCount2;

  /// No description provided for @beatCount1.
  ///
  /// In en, this message translates to:
  /// **'1 beat'**
  String get beatCount1;

  /// No description provided for @beatCountHalf.
  ///
  /// In en, this message translates to:
  /// **'½ beat'**
  String get beatCountHalf;

  /// No description provided for @beatCountQuarter.
  ///
  /// In en, this message translates to:
  /// **'¼ beat'**
  String get beatCountQuarter;

  /// No description provided for @gameCommandCaller.
  ///
  /// In en, this message translates to:
  /// **'Follow the Conductor'**
  String get gameCommandCaller;

  /// No description provided for @gameCommandCallerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Do the move the conductor calls!'**
  String get gameCommandCallerSubtitle;

  /// No description provided for @commandCallerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap, hold, or swipe — before the bar runs out!'**
  String get commandCallerHint;

  /// No description provided for @conductorPrompt.
  ///
  /// In en, this message translates to:
  /// **'Follow the conductor\'s beat!'**
  String get conductorPrompt;

  /// No description provided for @commandTap.
  ///
  /// In en, this message translates to:
  /// **'Tap!'**
  String get commandTap;

  /// No description provided for @commandHold.
  ///
  /// In en, this message translates to:
  /// **'Hold!'**
  String get commandHold;

  /// No description provided for @commandSwipeLeft.
  ///
  /// In en, this message translates to:
  /// **'Swipe left!'**
  String get commandSwipeLeft;

  /// No description provided for @commandSwipeRight.
  ///
  /// In en, this message translates to:
  /// **'Swipe right!'**
  String get commandSwipeRight;

  /// No description provided for @commandSwipeUp.
  ///
  /// In en, this message translates to:
  /// **'Swipe up!'**
  String get commandSwipeUp;

  /// No description provided for @commandSwipeDown.
  ///
  /// In en, this message translates to:
  /// **'Swipe down!'**
  String get commandSwipeDown;

  /// No description provided for @gameKeySignature.
  ///
  /// In en, this message translates to:
  /// **'Key Detective'**
  String get gameKeySignature;

  /// No description provided for @gameKeySignatureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the sharps or flats — name the key'**
  String get gameKeySignatureSubtitle;

  /// No description provided for @keySignaturePrompt.
  ///
  /// In en, this message translates to:
  /// **'Which major key is this?'**
  String get keySignaturePrompt;

  /// No description provided for @keyMajorLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} major'**
  String keyMajorLabel(String name);

  /// No description provided for @gameBeatRunner.
  ///
  /// In en, this message translates to:
  /// **'Beat Runner'**
  String get gameBeatRunner;

  /// No description provided for @gameBeatRunnerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap in time as the beats reach the line!'**
  String get gameBeatRunnerSubtitle;

  /// No description provided for @beatRunnerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap on the beat!'**
  String get beatRunnerHint;

  /// No description provided for @beatPerfect.
  ///
  /// In en, this message translates to:
  /// **'Perfect!'**
  String get beatPerfect;

  /// No description provided for @beatGood.
  ///
  /// In en, this message translates to:
  /// **'Good!'**
  String get beatGood;

  /// No description provided for @beatMiss.
  ///
  /// In en, this message translates to:
  /// **'Miss'**
  String get beatMiss;

  /// No description provided for @fallingSpeedUp.
  ///
  /// In en, this message translates to:
  /// **'Speed up!'**
  String get fallingSpeedUp;

  /// No description provided for @fallingMultiplier.
  ///
  /// In en, this message translates to:
  /// **'×{mult}'**
  String fallingMultiplier(int mult);

  /// No description provided for @lineSpacePrompt.
  ///
  /// In en, this message translates to:
  /// **'Swipe ← Line   or   Space →'**
  String get lineSpacePrompt;

  /// No description provided for @lineLabel.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get lineLabel;

  /// No description provided for @spaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get spaceLabel;

  /// No description provided for @noteOrderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the notes from lowest to highest!'**
  String get noteOrderPrompt;

  /// No description provided for @noteOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Each note plays when you tap it.'**
  String get noteOrderHint;

  /// No description provided for @valueOrderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the notes from longest to shortest!'**
  String get valueOrderPrompt;

  /// No description provided for @valueOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Each value plays its length when you tap it.'**
  String get valueOrderHint;

  /// No description provided for @noteMemoryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Find the pairs: a note and its name!'**
  String get noteMemoryPrompt;

  /// No description provided for @noteMemoryMoves.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 move} other{{count} moves}}'**
  String noteMemoryMoves(int count);

  /// No description provided for @melodyDictationPrompt.
  ///
  /// In en, this message translates to:
  /// **'The first note is given — add the ones you hear'**
  String get melodyDictationPrompt;

  /// No description provided for @dictationUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get dictationUndo;

  /// No description provided for @whatIsThisSymbol.
  ///
  /// In en, this message translates to:
  /// **'What is this symbol called?'**
  String get whatIsThisSymbol;

  /// No description provided for @hearLength.
  ///
  /// In en, this message translates to:
  /// **'Hear the length'**
  String get hearLength;

  /// No description provided for @countAlong.
  ///
  /// In en, this message translates to:
  /// **'Count along'**
  String get countAlong;

  /// No description provided for @halfBeat.
  ///
  /// In en, this message translates to:
  /// **'½ beat'**
  String get halfBeat;

  /// No description provided for @quarterBeat.
  ///
  /// In en, this message translates to:
  /// **'¼ beat'**
  String get quarterBeat;

  /// No description provided for @symbolLength.
  ///
  /// In en, this message translates to:
  /// **'{name} lasts {length}'**
  String symbolLength(String name, String length);

  /// No description provided for @symbolLengthRest.
  ///
  /// In en, this message translates to:
  /// **'{name}: {length} of silence'**
  String symbolLengthRest(String name, String length);

  /// No description provided for @roundOf.
  ///
  /// In en, this message translates to:
  /// **'Round {current} of {total}'**
  String roundOf(int current, int total);

  /// No description provided for @feedbackCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get feedbackCorrect;

  /// No description provided for @feedbackTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Oops — try again!'**
  String get feedbackTryAgain;

  /// No description provided for @resultScore.
  ///
  /// In en, this message translates to:
  /// **'Score: {score}'**
  String resultScore(int score);

  /// No description provided for @resultTime.
  ///
  /// In en, this message translates to:
  /// **'Your time: {time}'**
  String resultTime(String time);

  /// No description provided for @resultBest.
  ///
  /// In en, this message translates to:
  /// **'Best: {time}'**
  String resultBest(String time);

  /// No description provided for @resultNewBest.
  ///
  /// In en, this message translates to:
  /// **'New best time! 🎉'**
  String get resultNewBest;

  /// No description provided for @learnersTitle.
  ///
  /// In en, this message translates to:
  /// **'Learners'**
  String get learnersTitle;

  /// No description provided for @learnerDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Player 1'**
  String get learnerDefaultName;

  /// No description provided for @learnerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a learner'**
  String get learnerAdd;

  /// No description provided for @learnerNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get learnerNameHint;

  /// No description provided for @learnerRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get learnerRename;

  /// No description provided for @learnerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get learnerDelete;

  /// No description provided for @learnerDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} with all their progress, songs and saved projects? This cannot be undone.'**
  String learnerDeleteConfirm(String name);

  /// No description provided for @learnerBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up progress'**
  String get learnerBackup;

  /// No description provided for @learnerBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save {name}’s stars, review data, songs and projects to a file'**
  String learnerBackupSubtitle(String name);

  /// No description provided for @learnerRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get learnerRestore;

  /// No description provided for @learnerRestoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adds the backup as a new learner — nothing is overwritten'**
  String get learnerRestoreSubtitle;

  /// No description provided for @learnerRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored {name}'**
  String learnerRestored(String name);

  /// No description provided for @learnerRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'That file is not a CometBeat progress backup'**
  String get learnerRestoreFailed;

  /// No description provided for @learnerStorageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not access learner data. Check your storage and try again.'**
  String get learnerStorageFailed;

  /// No description provided for @learnerBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get learnerBackupSaved;

  /// No description provided for @learnerSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is playing?'**
  String get learnerSwitchTitle;

  /// No description provided for @a11yPianoKey.
  ///
  /// In en, this message translates to:
  /// **'Piano key {n}'**
  String a11yPianoKey(int n);

  /// No description provided for @a11yFretCell.
  ///
  /// In en, this message translates to:
  /// **'String {string}, fret {fret}'**
  String a11yFretCell(int string, int fret);

  /// No description provided for @dawTrackFx.
  ///
  /// In en, this message translates to:
  /// **'Track FX'**
  String get dawTrackFx;

  /// No description provided for @dawCopyChainToSelectedTracks.
  ///
  /// In en, this message translates to:
  /// **'Copy chain to selected tracks'**
  String get dawCopyChainToSelectedTracks;

  /// No description provided for @dawCopyChainToAllTracks.
  ///
  /// In en, this message translates to:
  /// **'Copy chain to all tracks'**
  String get dawCopyChainToAllTracks;

  /// No description provided for @dawApplyPresetToSelectedTracks.
  ///
  /// In en, this message translates to:
  /// **'Apply preset to selected tracks'**
  String get dawApplyPresetToSelectedTracks;

  /// No description provided for @dawAddEffectToSelectedTracks.
  ///
  /// In en, this message translates to:
  /// **'Add effect to selected tracks'**
  String get dawAddEffectToSelectedTracks;

  /// No description provided for @dawApplyPreset.
  ///
  /// In en, this message translates to:
  /// **'Apply preset'**
  String get dawApplyPreset;

  /// No description provided for @dawAddEffect.
  ///
  /// In en, this message translates to:
  /// **'Add effect'**
  String get dawAddEffect;

  /// No description provided for @dawNoTrackEffects.
  ///
  /// In en, this message translates to:
  /// **'No track effects'**
  String get dawNoTrackEffects;

  /// No description provided for @dawSavedChains.
  ///
  /// In en, this message translates to:
  /// **'Saved chains'**
  String get dawSavedChains;

  /// No description provided for @dawCopyChain.
  ///
  /// In en, this message translates to:
  /// **'Copy chain'**
  String get dawCopyChain;

  /// No description provided for @dawPasteChain.
  ///
  /// In en, this message translates to:
  /// **'Paste chain'**
  String get dawPasteChain;

  /// No description provided for @dawStretchQuality.
  ///
  /// In en, this message translates to:
  /// **'Stretch quality'**
  String get dawStretchQuality;

  /// No description provided for @dawClipTempoQuestion.
  ///
  /// In en, this message translates to:
  /// **'What tempo is this clip in?'**
  String get dawClipTempoQuestion;

  /// No description provided for @dawMasterFx.
  ///
  /// In en, this message translates to:
  /// **'Master FX'**
  String get dawMasterFx;

  /// No description provided for @dawOutputBus.
  ///
  /// In en, this message translates to:
  /// **'Output bus'**
  String get dawOutputBus;

  /// No description provided for @dawNoMasterEffects.
  ///
  /// In en, this message translates to:
  /// **'No master effects'**
  String get dawNoMasterEffects;

  /// No description provided for @dawBuses.
  ///
  /// In en, this message translates to:
  /// **'Buses'**
  String get dawBuses;

  /// No description provided for @dawAddBus.
  ///
  /// In en, this message translates to:
  /// **'Add bus'**
  String get dawAddBus;

  /// No description provided for @dawRouteSelectedToMaster.
  ///
  /// In en, this message translates to:
  /// **'Route selected to Master'**
  String get dawRouteSelectedToMaster;

  /// No description provided for @dawNoBuses.
  ///
  /// In en, this message translates to:
  /// **'No buses'**
  String get dawNoBuses;

  /// No description provided for @dawMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get dawMaster;

  /// No description provided for @dawRenameBus.
  ///
  /// In en, this message translates to:
  /// **'Rename bus'**
  String get dawRenameBus;

  /// No description provided for @dawBusName.
  ///
  /// In en, this message translates to:
  /// **'Bus name'**
  String get dawBusName;

  /// No description provided for @dawRouteSelectedToBus.
  ///
  /// In en, this message translates to:
  /// **'Route selected tracks to this bus'**
  String get dawRouteSelectedToBus;

  /// No description provided for @dawRemoveBus.
  ///
  /// In en, this message translates to:
  /// **'Remove bus'**
  String get dawRemoveBus;

  /// No description provided for @dawNoBusEffects.
  ///
  /// In en, this message translates to:
  /// **'No bus effects'**
  String get dawNoBusEffects;

  /// No description provided for @dawRangeGain.
  ///
  /// In en, this message translates to:
  /// **'Range Gain'**
  String get dawRangeGain;

  /// No description provided for @dawTrackAutomation.
  ///
  /// In en, this message translates to:
  /// **'Track Automation'**
  String get dawTrackAutomation;

  /// No description provided for @dawMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get dawMoveUp;

  /// No description provided for @dawMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get dawMoveDown;

  /// No description provided for @dawRemoveEffect.
  ///
  /// In en, this message translates to:
  /// **'Remove effect'**
  String get dawRemoveEffect;

  /// No description provided for @dawTakes.
  ///
  /// In en, this message translates to:
  /// **'Takes'**
  String get dawTakes;

  /// No description provided for @dawStackAsTake.
  ///
  /// In en, this message translates to:
  /// **'Stack in as another take'**
  String get dawStackAsTake;

  /// No description provided for @dawStackAsTakeHint.
  ///
  /// In en, this message translates to:
  /// **'Moves it in — undoable'**
  String get dawStackAsTakeHint;

  /// No description provided for @dawClipGainLabel.
  ///
  /// In en, this message translates to:
  /// **'clip gain'**
  String get dawClipGainLabel;

  /// No description provided for @dawRemovePoint.
  ///
  /// In en, this message translates to:
  /// **'Remove point'**
  String get dawRemovePoint;

  /// No description provided for @dawCurve.
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get dawCurve;

  /// No description provided for @dawAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get dawAuto;

  /// No description provided for @dawEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get dawEdit;

  /// No description provided for @dawExportMix.
  ///
  /// In en, this message translates to:
  /// **'Mix'**
  String get dawExportMix;

  /// No description provided for @dawExportStems.
  ///
  /// In en, this message translates to:
  /// **'Stems'**
  String get dawExportStems;

  /// No description provided for @dawExportNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (MusicXML, MIDI, PDF…)'**
  String get dawExportNotes;

  /// No description provided for @dawExportProjectFile.
  ///
  /// In en, this message translates to:
  /// **'Project file'**
  String get dawExportProjectFile;

  /// No description provided for @dawExportMixTitle.
  ///
  /// In en, this message translates to:
  /// **'Export mix'**
  String get dawExportMixTitle;

  /// No description provided for @dawWholeLength.
  ///
  /// In en, this message translates to:
  /// **'Whole length'**
  String get dawWholeLength;

  /// No description provided for @dawMarkedRange.
  ///
  /// In en, this message translates to:
  /// **'Marked range'**
  String get dawMarkedRange;

  /// No description provided for @dawNormalizePeak.
  ///
  /// In en, this message translates to:
  /// **'Normalize peak'**
  String get dawNormalizePeak;

  /// No description provided for @dawChooseFormat.
  ///
  /// In en, this message translates to:
  /// **'Choose format'**
  String get dawChooseFormat;

  /// No description provided for @dawClipFx.
  ///
  /// In en, this message translates to:
  /// **'Clip FX'**
  String get dawClipFx;

  /// No description provided for @dawCopyFxToSelectedClips.
  ///
  /// In en, this message translates to:
  /// **'Copy FX to selected clips'**
  String get dawCopyFxToSelectedClips;

  /// No description provided for @dawApplyPresetToSelectedClips.
  ///
  /// In en, this message translates to:
  /// **'Apply preset to selected clips'**
  String get dawApplyPresetToSelectedClips;

  /// No description provided for @dawAddEffectToSelectedClips.
  ///
  /// In en, this message translates to:
  /// **'Add effect to selected clips'**
  String get dawAddEffectToSelectedClips;

  /// No description provided for @dawClipEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Clip envelope'**
  String get dawClipEnvelope;

  /// No description provided for @dawCrossfadeNext.
  ///
  /// In en, this message translates to:
  /// **'Crossfade next'**
  String get dawCrossfadeNext;

  /// No description provided for @dawTranscribeToNotation.
  ///
  /// In en, this message translates to:
  /// **'Transcribe → notation'**
  String get dawTranscribeToNotation;

  /// No description provided for @dawTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing the audio…'**
  String get dawTranscribing;

  /// No description provided for @dawTranscribedClipAdded.
  ///
  /// In en, this message translates to:
  /// **'Added a notation clip transcribed from the audio.'**
  String get dawTranscribedClipAdded;

  /// No description provided for @dawLoudness.
  ///
  /// In en, this message translates to:
  /// **'Loudness'**
  String get dawLoudness;

  /// No description provided for @dawMarkIn.
  ///
  /// In en, this message translates to:
  /// **'Mark In'**
  String get dawMarkIn;

  /// No description provided for @dawMarkOut.
  ///
  /// In en, this message translates to:
  /// **'Mark Out'**
  String get dawMarkOut;

  /// No description provided for @dawPreset.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get dawPreset;

  /// No description provided for @dawTrackAuto.
  ///
  /// In en, this message translates to:
  /// **'Track Auto'**
  String get dawTrackAuto;

  /// No description provided for @dawRangeFade.
  ///
  /// In en, this message translates to:
  /// **'Range Fade'**
  String get dawRangeFade;

  /// No description provided for @dawUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get dawUnmute;

  /// No description provided for @dawRangeMute.
  ///
  /// In en, this message translates to:
  /// **'Range Mute'**
  String get dawRangeMute;

  /// No description provided for @dawRippleDelete.
  ///
  /// In en, this message translates to:
  /// **'Ripple delete'**
  String get dawRippleDelete;

  /// No description provided for @dawRippleInsert.
  ///
  /// In en, this message translates to:
  /// **'Ripple insert'**
  String get dawRippleInsert;

  /// No description provided for @dawConversionLossy.
  ///
  /// In en, this message translates to:
  /// **'This conversion loses something'**
  String get dawConversionLossy;

  /// No description provided for @instrEdTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Instrument'**
  String get instrEdTitle;

  /// No description provided for @instrEdAdditiveVoice.
  ///
  /// In en, this message translates to:
  /// **'Additive voice'**
  String get instrEdAdditiveVoice;

  /// No description provided for @instrEdMidiKey.
  ///
  /// In en, this message translates to:
  /// **'MIDI key'**
  String get instrEdMidiKey;

  /// No description provided for @instrEdNoZones.
  ///
  /// In en, this message translates to:
  /// **'No mapped zones'**
  String get instrEdNoZones;

  /// No description provided for @instrEdMappedNote.
  ///
  /// In en, this message translates to:
  /// **'Mapped Note'**
  String get instrEdMappedNote;

  /// No description provided for @instrEdAddMapping.
  ///
  /// In en, this message translates to:
  /// **'Add key mapping'**
  String get instrEdAddMapping;

  /// No description provided for @instrEdRemap.
  ///
  /// In en, this message translates to:
  /// **'Remap selected key'**
  String get instrEdRemap;

  /// No description provided for @instrEdRemoveMapping.
  ///
  /// In en, this message translates to:
  /// **'Remove key mapping'**
  String get instrEdRemoveMapping;

  /// No description provided for @instrEdLoopEditor.
  ///
  /// In en, this message translates to:
  /// **'Loop Editor'**
  String get instrEdLoopEditor;

  /// No description provided for @instrEdPingPongLoop.
  ///
  /// In en, this message translates to:
  /// **'Ping-Pong Loop'**
  String get instrEdPingPongLoop;

  /// No description provided for @instrEdPingPongLoopHint.
  ///
  /// In en, this message translates to:
  /// **'Bounces forward and backward'**
  String get instrEdPingPongLoopHint;

  /// No description provided for @instrEdSustainLoopEditor.
  ///
  /// In en, this message translates to:
  /// **'Sustain Loop Editor'**
  String get instrEdSustainLoopEditor;

  /// No description provided for @instrEdPingPongSustain.
  ///
  /// In en, this message translates to:
  /// **'Ping-Pong Sustain'**
  String get instrEdPingPongSustain;

  /// No description provided for @instrEdPingPongSustainHint.
  ///
  /// In en, this message translates to:
  /// **'Bounces while the note is held'**
  String get instrEdPingPongSustainHint;

  /// No description provided for @instrEdBaseNote.
  ///
  /// In en, this message translates to:
  /// **'Base Note (Tuning)'**
  String get instrEdBaseNote;

  /// No description provided for @instrEdSampleVolume.
  ///
  /// In en, this message translates to:
  /// **'Sample Volume'**
  String get instrEdSampleVolume;

  /// No description provided for @instrEdVolumeEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Native Volume Envelope'**
  String get instrEdVolumeEnvelope;

  /// No description provided for @instrEdEditVolumeEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Edit native volume envelope'**
  String get instrEdEditVolumeEnvelope;

  /// No description provided for @instrEdPanEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Native Pan Envelope'**
  String get instrEdPanEnvelope;

  /// No description provided for @instrEdEditPanEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Edit native pan envelope'**
  String get instrEdEditPanEnvelope;

  /// No description provided for @instrEdPitchEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Native Pitch Envelope'**
  String get instrEdPitchEnvelope;

  /// No description provided for @instrEdEditPitchEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Edit native pitch envelope'**
  String get instrEdEditPitchEnvelope;

  /// No description provided for @instrEdNewNoteAction.
  ///
  /// In en, this message translates to:
  /// **'New Note Action'**
  String get instrEdNewNoteAction;

  /// No description provided for @instrEdActionCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get instrEdActionCut;

  /// No description provided for @instrEdActionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get instrEdActionContinue;

  /// No description provided for @instrEdActionNoteOff.
  ///
  /// In en, this message translates to:
  /// **'Note Off'**
  String get instrEdActionNoteOff;

  /// No description provided for @instrEdActionFade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get instrEdActionFade;

  /// No description provided for @instrEdDuplicateCheck.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Check'**
  String get instrEdDuplicateCheck;

  /// No description provided for @instrEdNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get instrEdNone;

  /// No description provided for @instrEdDupNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get instrEdDupNote;

  /// No description provided for @instrEdDupSample.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get instrEdDupSample;

  /// No description provided for @instrEdDuplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Action'**
  String get instrEdDuplicateAction;

  /// No description provided for @instrEdFadeout.
  ///
  /// In en, this message translates to:
  /// **'Fadeout'**
  String get instrEdFadeout;

  /// No description provided for @instrEdSustainPoint.
  ///
  /// In en, this message translates to:
  /// **'Sustain point'**
  String get instrEdSustainPoint;

  /// No description provided for @instrEdLoopStart.
  ///
  /// In en, this message translates to:
  /// **'Loop start'**
  String get instrEdLoopStart;

  /// No description provided for @instrEdLoopEnd.
  ///
  /// In en, this message translates to:
  /// **'Loop end'**
  String get instrEdLoopEnd;

  /// No description provided for @instrEdMacros.
  ///
  /// In en, this message translates to:
  /// **'Instrument Macros'**
  String get instrEdMacros;

  /// No description provided for @instrEdAddMacro.
  ///
  /// In en, this message translates to:
  /// **'Add macro'**
  String get instrEdAddMacro;

  /// No description provided for @instrEdNoMacros.
  ///
  /// In en, this message translates to:
  /// **'No macros — add one to modulate the note per tick.'**
  String get instrEdNoMacros;

  /// No description provided for @instrEdEditMacro.
  ///
  /// In en, this message translates to:
  /// **'Edit macro'**
  String get instrEdEditMacro;

  /// No description provided for @instrEdRemoveMacro.
  ///
  /// In en, this message translates to:
  /// **'Remove macro'**
  String get instrEdRemoveMacro;

  /// No description provided for @instrEdSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get instrEdSteps;

  /// No description provided for @instrEdTo.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get instrEdTo;

  /// No description provided for @instrEdReleaseAt.
  ///
  /// In en, this message translates to:
  /// **'Release at'**
  String get instrEdReleaseAt;

  /// No description provided for @dawExportMixDetail.
  ///
  /// In en, this message translates to:
  /// **'Everything, as one file'**
  String get dawExportMixDetail;

  /// No description provided for @dawExportStemsDetail.
  ///
  /// In en, this message translates to:
  /// **'One file per lane'**
  String get dawExportStemsDetail;

  /// No description provided for @dawExportProjectDetail.
  ///
  /// In en, this message translates to:
  /// **'Reopen and keep editing'**
  String get dawExportProjectDetail;

  /// No description provided for @tabArticulateTechniques.
  ///
  /// In en, this message translates to:
  /// **'Articulate techniques'**
  String get tabArticulateTechniques;

  /// No description provided for @tabLoopBar.
  ///
  /// In en, this message translates to:
  /// **'Loop bar'**
  String get tabLoopBar;

  /// No description provided for @tabSpeedTrainer.
  ///
  /// In en, this message translates to:
  /// **'Speed trainer'**
  String get tabSpeedTrainer;

  /// No description provided for @tabNoStaff.
  ///
  /// In en, this message translates to:
  /// **'No staff'**
  String get tabNoStaff;

  /// No description provided for @tabGrandStaff.
  ///
  /// In en, this message translates to:
  /// **'Grand staff'**
  String get tabGrandStaff;

  /// No description provided for @tabInstrumentDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get tabInstrumentDefault;

  /// No description provided for @tabMeter.
  ///
  /// In en, this message translates to:
  /// **'Meter'**
  String get tabMeter;

  /// No description provided for @tabTriplet.
  ///
  /// In en, this message translates to:
  /// **'Triplet'**
  String get tabTriplet;

  /// No description provided for @tabBuildChord.
  ///
  /// In en, this message translates to:
  /// **'Build a chord'**
  String get tabBuildChord;

  /// No description provided for @trackerBeatsAndBars.
  ///
  /// In en, this message translates to:
  /// **'Beats and bars'**
  String get trackerBeatsAndBars;

  /// No description provided for @trackerFollowPattern.
  ///
  /// In en, this message translates to:
  /// **'Follow the pattern'**
  String get trackerFollowPattern;

  /// No description provided for @trackerPianoRollHint.
  ///
  /// In en, this message translates to:
  /// **'Higher notes to the right; time runs downward.'**
  String get trackerPianoRollHint;

  /// No description provided for @trackerOverviewHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to jump there. Press and drag a block to move it.'**
  String get trackerOverviewHint;

  /// No description provided for @exportSoundFile.
  ///
  /// In en, this message translates to:
  /// **'Sound file'**
  String get exportSoundFile;

  /// No description provided for @exportSongRenderedDetail.
  ///
  /// In en, this message translates to:
  /// **'The whole song, rendered'**
  String get exportSongRenderedDetail;

  /// No description provided for @exportTrackerModule.
  ///
  /// In en, this message translates to:
  /// **'Tracker module'**
  String get exportTrackerModule;

  /// No description provided for @exportTrackerModuleDetail.
  ///
  /// In en, this message translates to:
  /// **'.mod · .xm · .it · .s3m — what other trackers read'**
  String get exportTrackerModuleDetail;

  /// No description provided for @exportForNotationPrograms.
  ///
  /// In en, this message translates to:
  /// **'For notation programs'**
  String get exportForNotationPrograms;

  /// No description provided for @trackerSongOverview.
  ///
  /// In en, this message translates to:
  /// **'Song overview'**
  String get trackerSongOverview;

  /// No description provided for @trackerPianoRoll.
  ///
  /// In en, this message translates to:
  /// **'Piano roll'**
  String get trackerPianoRoll;

  /// No description provided for @audioExportFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get audioExportFormat;

  /// No description provided for @audioExportSampleRate.
  ///
  /// In en, this message translates to:
  /// **'Sample rate'**
  String get audioExportSampleRate;

  /// No description provided for @audioExportConversion.
  ///
  /// In en, this message translates to:
  /// **'Conversion'**
  String get audioExportConversion;

  /// No description provided for @audioExportBitDepth.
  ///
  /// In en, this message translates to:
  /// **'Bit depth'**
  String get audioExportBitDepth;

  /// No description provided for @audioExportDither.
  ///
  /// In en, this message translates to:
  /// **'Dither'**
  String get audioExportDither;

  /// No description provided for @audioExportDitherHint.
  ///
  /// In en, this message translates to:
  /// **'Smoother fades (adds a faint noise floor)'**
  String get audioExportDitherHint;

  /// No description provided for @audioExportBitrate.
  ///
  /// In en, this message translates to:
  /// **'Bitrate'**
  String get audioExportBitrate;

  /// No description provided for @audioExportMp3Encoder.
  ///
  /// In en, this message translates to:
  /// **'MP3 encoder'**
  String get audioExportMp3Encoder;

  /// No description provided for @audioExportAction.
  ///
  /// In en, this message translates to:
  /// **'Export {format}'**
  String audioExportAction(String format);

  /// No description provided for @audioExportQualityFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get audioExportQualityFast;

  /// No description provided for @audioExportQualityGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get audioExportQualityGood;

  /// No description provided for @audioExportQualityBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get audioExportQualityBest;

  /// No description provided for @audioExportEncoderBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get audioExportEncoderBuiltIn;

  /// No description provided for @audioExportEncoderNative.
  ///
  /// In en, this message translates to:
  /// **'Native (faster)'**
  String get audioExportEncoderNative;

  /// No description provided for @exportLoopRenderedDetail.
  ///
  /// In en, this message translates to:
  /// **'The loop, rendered'**
  String get exportLoopRenderedDetail;

  /// No description provided for @exportShareCodeDetail.
  ///
  /// In en, this message translates to:
  /// **'A short code someone else can paste in'**
  String get exportShareCodeDetail;

  /// No description provided for @errorLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Error log'**
  String get errorLogTitle;

  /// No description provided for @errorLogCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing recorded} =1{1 error recorded} other{{count} errors recorded}}'**
  String errorLogCount(int count);

  /// No description provided for @errorLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No errors recorded on this device.'**
  String get errorLogEmpty;

  /// No description provided for @errorLogCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get errorLogCopy;

  /// No description provided for @errorLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Error log copied'**
  String get errorLogCopied;

  /// No description provided for @errorLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the log'**
  String get errorLogClear;

  /// No description provided for @soundfontDownloadGm.
  ///
  /// In en, this message translates to:
  /// **'Download General MIDI'**
  String get soundfontDownloadGm;

  /// No description provided for @soundfontLoad.
  ///
  /// In en, this message translates to:
  /// **'Load SoundFont'**
  String get soundfontLoad;

  /// No description provided for @soundfontWebHint.
  ///
  /// In en, this message translates to:
  /// **'General MIDI downloads need the installed app. On the web, choose a local .sf2 or .sf3 file.'**
  String get soundfontWebHint;

  /// No description provided for @soundfontOpenHint.
  ///
  /// In en, this message translates to:
  /// **'Open a .sf2 or .sf3 SoundFont to browse its instruments.'**
  String get soundfontOpenHint;

  /// No description provided for @soundfontChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose SoundFont file…'**
  String get soundfontChooseFile;

  /// No description provided for @soundfontDownloadGmEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Download General MIDI…'**
  String get soundfontDownloadGmEllipsis;

  /// No description provided for @soundfontSearch.
  ///
  /// In en, this message translates to:
  /// **'Search instruments'**
  String get soundfontSearch;

  /// No description provided for @soundfontChangeFile.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get soundfontChangeFile;

  /// No description provided for @soundfontUse.
  ///
  /// In en, this message translates to:
  /// **'Use this sound'**
  String get soundfontUse;

  /// No description provided for @fxRackEmpty.
  ///
  /// In en, this message translates to:
  /// **'No effects — the sound passes through unchanged.'**
  String get fxRackEmpty;

  /// No description provided for @fxRackMoveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get fxRackMoveEarlier;

  /// No description provided for @fxRackMoveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get fxRackMoveLater;

  /// No description provided for @keymapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No keyboard shortcuts on this screen yet.'**
  String get keymapEmpty;

  /// No description provided for @trackerNoNotesOnChannel.
  ///
  /// In en, this message translates to:
  /// **'No notes on this channel yet.'**
  String get trackerNoNotesOnChannel;

  /// No description provided for @exportNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet.'**
  String get exportNothingYet;

  /// No description provided for @dawPartN.
  ///
  /// In en, this message translates to:
  /// **'Part {n}'**
  String dawPartN(int n);

  /// No description provided for @dawSummaryWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole length: {summary}'**
  String dawSummaryWhole(String summary);

  /// No description provided for @dawSummaryTrack.
  ///
  /// In en, this message translates to:
  /// **'This track: {summary}'**
  String dawSummaryTrack(String summary);

  /// No description provided for @dawSummaryRange.
  ///
  /// In en, this message translates to:
  /// **'Marked range: {summary}'**
  String dawSummaryRange(String summary);

  /// No description provided for @dawDurationValue.
  ///
  /// In en, this message translates to:
  /// **'Duration {value}'**
  String dawDurationValue(String value);

  /// No description provided for @dawPeakValue.
  ///
  /// In en, this message translates to:
  /// **'Peak {value}'**
  String dawPeakValue(String value);

  /// No description provided for @dawExportPeakValue.
  ///
  /// In en, this message translates to:
  /// **'Export peak {value}'**
  String dawExportPeakValue(String value);

  /// No description provided for @dawWidthPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% wide'**
  String dawWidthPercent(int percent);

  /// No description provided for @dawNSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String dawNSelected(int count);

  /// No description provided for @dawTranscribeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not transcribe: {error}'**
  String dawTranscribeFailed(String error);

  /// No description provided for @dawFadeInCurve.
  ///
  /// In en, this message translates to:
  /// **'Fade In {curve}'**
  String dawFadeInCurve(String curve);

  /// No description provided for @dawFadeOutCurve.
  ///
  /// In en, this message translates to:
  /// **'Fade Out {curve}'**
  String dawFadeOutCurve(String curve);

  /// No description provided for @dawRoutedToBusN.
  ///
  /// In en, this message translates to:
  /// **'Routed to Bus {n}'**
  String dawRoutedToBusN(int n);

  /// No description provided for @dawRoutedTo.
  ///
  /// In en, this message translates to:
  /// **'Routed to {bus}'**
  String dawRoutedTo(String bus);

  /// No description provided for @dawBusSends.
  ///
  /// In en, this message translates to:
  /// **'{count} bus sends'**
  String dawBusSends(int count);

  /// No description provided for @dawBusN.
  ///
  /// In en, this message translates to:
  /// **'Bus {n}'**
  String dawBusN(int n);

  /// No description provided for @dawTrackCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tracks'**
  String dawTrackCount(int count);

  /// No description provided for @dawStartPercent.
  ///
  /// In en, this message translates to:
  /// **'Start {percent}%'**
  String dawStartPercent(int percent);

  /// No description provided for @dawEndPercent.
  ///
  /// In en, this message translates to:
  /// **'End {percent}%'**
  String dawEndPercent(int percent);

  /// No description provided for @dawTakeN.
  ///
  /// In en, this message translates to:
  /// **'Take {n}'**
  String dawTakeN(int n);

  /// No description provided for @dawEditAutomation.
  ///
  /// In en, this message translates to:
  /// **'Edit {label} automation'**
  String dawEditAutomation(String label);

  /// No description provided for @dawPointCount.
  ///
  /// In en, this message translates to:
  /// **'{count} points'**
  String dawPointCount(int count);

  /// No description provided for @dawPointN.
  ///
  /// In en, this message translates to:
  /// **'Point {n}'**
  String dawPointN(int n);

  /// No description provided for @dawAutomate.
  ///
  /// In en, this message translates to:
  /// **'Automate {label}'**
  String dawAutomate(String label);

  /// No description provided for @instrEdDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get instrEdDisabled;

  /// No description provided for @instrEdRemovePointN.
  ///
  /// In en, this message translates to:
  /// **'Remove point {n}'**
  String instrEdRemovePointN(int n);

  /// No description provided for @instrEdStepCount.
  ///
  /// In en, this message translates to:
  /// **'{count} steps'**
  String instrEdStepCount(int count);

  /// No description provided for @instrEdMacroTitle.
  ///
  /// In en, this message translates to:
  /// **'{target} macro'**
  String instrEdMacroTitle(String target);

  /// No description provided for @instrEdMacroRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Range {lo}…{hi} · drag a bar to set its value'**
  String instrEdMacroRangeHint(int lo, int hi);

  /// No description provided for @a11yStepCell.
  ///
  /// In en, this message translates to:
  /// **'{row}, step {step}'**
  String a11yStepCell(String row, int step);

  /// No description provided for @studioModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Studio tools'**
  String get studioModeLabel;

  /// No description provided for @studioModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the score workshop, tracker, tab editor, Loop Studio, audio editor and projects on the home screen. For older kids and grown-ups.'**
  String get studioModeSubtitle;

  /// No description provided for @showTimerLabel.
  ///
  /// In en, this message translates to:
  /// **'Show your time'**
  String get showTimerLabel;

  /// No description provided for @answerExplanationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Explain answers'**
  String get answerExplanationsLabel;

  /// No description provided for @answerExplanationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'After an answer, show a short \"Good to know\" card (e.g. mezzoforte = medium loud). Off: rounds move on faster.'**
  String get answerExplanationsSubtitle;

  /// No description provided for @soundOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get soundOnLabel;

  /// No description provided for @soundOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes, chords and sound effects (the microphone still works)'**
  String get soundOnSubtitle;

  /// No description provided for @narrationOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get narrationOnLabel;

  /// No description provided for @narrationOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak lesson and how-to text out loud'**
  String get narrationOnSubtitle;

  /// No description provided for @muteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mute sound'**
  String get muteTooltip;

  /// No description provided for @unmuteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Turn sound on'**
  String get unmuteTooltip;

  /// No description provided for @howToPlayTooltip.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get howToPlayTooltip;

  /// No description provided for @tutorialNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tutorialNext;

  /// No description provided for @tutorialGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it!'**
  String get tutorialGotIt;

  /// No description provided for @tutorialListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get tutorialListen;

  /// No description provided for @tutorialTryCorrect.
  ///
  /// In en, this message translates to:
  /// **'That\'s right! 🎉'**
  String get tutorialTryCorrect;

  /// No description provided for @tutorialTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Not quite — try again!'**
  String get tutorialTryAgain;

  /// No description provided for @tutorialTryHint.
  ///
  /// In en, this message translates to:
  /// **'Here it is — tap the green one!'**
  String get tutorialTryHint;

  /// No description provided for @primerReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading notes'**
  String get primerReadingTitle;

  /// No description provided for @primerReadingStaff.
  ///
  /// In en, this message translates to:
  /// **'Music is written on five lines called a staff. Notes sit on the lines and in the spaces between them.'**
  String get primerReadingStaff;

  /// No description provided for @primerReadingHigher.
  ///
  /// In en, this message translates to:
  /// **'The higher a note sits on the staff, the higher it sounds. Tap Listen and hear these notes climb!'**
  String get primerReadingHigher;

  /// No description provided for @primerReadingNames.
  ///
  /// In en, this message translates to:
  /// **'Every note has a letter name: A B C D E F G. This one is E — tap Listen to hear it.'**
  String get primerReadingNames;

  /// No description provided for @primerReadingTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: what letter name is this note?'**
  String get primerReadingTry;

  /// No description provided for @primerValuesTitle.
  ///
  /// In en, this message translates to:
  /// **'How long is a note?'**
  String get primerValuesTitle;

  /// No description provided for @primerValuesWhole.
  ///
  /// In en, this message translates to:
  /// **'A note\'s shape shows how LONG to hold it. This open oval with no stem is a whole note — a long sound (4 beats).'**
  String get primerValuesWhole;

  /// No description provided for @primerValuesQuarter.
  ///
  /// In en, this message translates to:
  /// **'A filled note with a stem is a quarter note — one short beat. Four quarter notes last as long as one whole note.'**
  String get primerValuesQuarter;

  /// No description provided for @primerValuesRest.
  ///
  /// In en, this message translates to:
  /// **'A rest is a beat of SILENCE. Count it in your head, but don\'t play. Tap Listen to hear a beat of rest.'**
  String get primerValuesRest;

  /// No description provided for @primerValuesTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many beats does this whole note last?'**
  String get primerValuesTry;

  /// No description provided for @primerMeasuresTitle.
  ///
  /// In en, this message translates to:
  /// **'Filling a measure'**
  String get primerMeasuresTitle;

  /// No description provided for @primerMeasuresBars.
  ///
  /// In en, this message translates to:
  /// **'Music is split into measures (bars) by barlines. A time signature like 4/4 means each measure holds 4 beats.'**
  String get primerMeasuresBars;

  /// No description provided for @primerMeasuresFill.
  ///
  /// In en, this message translates to:
  /// **'Fill each measure so the beats add up. Four quarter notes make 4 beats — one full 4/4 measure.'**
  String get primerMeasuresFill;

  /// No description provided for @primerMeasuresHalf.
  ///
  /// In en, this message translates to:
  /// **'A half note lasts 2 beats, so two half notes also fill a 4/4 measure.'**
  String get primerMeasuresHalf;

  /// No description provided for @primerMeasuresTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many beats fill this 4/4 measure?'**
  String get primerMeasuresTry;

  /// No description provided for @primerScalesTitle.
  ///
  /// In en, this message translates to:
  /// **'What is a scale?'**
  String get primerScalesTitle;

  /// No description provided for @primerScalesLadder.
  ///
  /// In en, this message translates to:
  /// **'A scale is a ladder of notes climbing step by step. This is C major: C D E F G A B C.'**
  String get primerScalesLadder;

  /// No description provided for @primerScalesMajor.
  ///
  /// In en, this message translates to:
  /// **'A major scale sounds bright and cheerful. Listen to C major climb up.'**
  String get primerScalesMajor;

  /// No description provided for @primerScalesMinor.
  ///
  /// In en, this message translates to:
  /// **'A minor scale sounds darker, a little sad. Listen to A minor.'**
  String get primerScalesMinor;

  /// No description provided for @primerScalesTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many different notes does a major scale have before it repeats?'**
  String get primerScalesTry;

  /// No description provided for @primerIntervalsTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: count the steps from C up to E (C-D-E). What number is it?'**
  String get primerIntervalsTry;

  /// No description provided for @primerChordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Building a chord'**
  String get primerChordsTitle;

  /// No description provided for @primerChordsStack.
  ///
  /// In en, this message translates to:
  /// **'A chord is notes played at the SAME time. Stack three notes a gap apart and you get a triad — here, C E G.'**
  String get primerChordsStack;

  /// No description provided for @primerChordsColour.
  ///
  /// In en, this message translates to:
  /// **'A major triad sounds bright; a minor triad sounds softer and sadder. Listen to both.'**
  String get primerChordsColour;

  /// No description provided for @primerChordsArpeggio.
  ///
  /// In en, this message translates to:
  /// **'You can also play a chord one note at a time, bottom to top — that\'s an arpeggio.'**
  String get primerChordsArpeggio;

  /// No description provided for @primerChordsTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many notes build a triad (a basic chord)?'**
  String get primerChordsTry;

  /// No description provided for @primerHarmonyTitle.
  ///
  /// In en, this message translates to:
  /// **'Chords have jobs'**
  String get primerHarmonyTitle;

  /// No description provided for @primerHarmonyHome.
  ///
  /// In en, this message translates to:
  /// **'One chord feels like HOME — settled and finished. We call it the Tonic. Listen: this is C major, home base.'**
  String get primerHarmonyHome;

  /// No description provided for @primerHarmonyPull.
  ///
  /// In en, this message translates to:
  /// **'Other chords pull AWAY and want to return home. The Dominant tugs the hardest — hear how it leans right back to home.'**
  String get primerHarmonyPull;

  /// No description provided for @primerHarmonyCadence.
  ///
  /// In en, this message translates to:
  /// **'When chords travel home → away → home, that little journey to a resting point is a cadence. Listen to the whole trip.'**
  String get primerHarmonyCadence;

  /// No description provided for @primerCompositionTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a melody'**
  String get primerCompositionTitle;

  /// No description provided for @primerCompositionJourney.
  ///
  /// In en, this message translates to:
  /// **'A melody is a little journey of notes — some step up, some come down. Hum along as it rises and falls!'**
  String get primerCompositionJourney;

  /// No description provided for @primerCompositionQuestion.
  ///
  /// In en, this message translates to:
  /// **'A tune can ask a QUESTION — it stops high up in the air, sounding unfinished, as if it\'s waiting.'**
  String get primerCompositionQuestion;

  /// No description provided for @primerCompositionAnswer.
  ///
  /// In en, this message translates to:
  /// **'…then it gives an ANSWER, coming back down to rest at home. A question and its answer make a phrase.'**
  String get primerCompositionAnswer;

  /// No description provided for @primerCelloTitle.
  ///
  /// In en, this message translates to:
  /// **'Your four strings'**
  String get primerCelloTitle;

  /// No description provided for @primerCelloStrings.
  ///
  /// In en, this message translates to:
  /// **'The cello has four strings. From low to high they are C, G, D, A — the lowest string is the thickest.'**
  String get primerCelloStrings;

  /// No description provided for @primerCelloBass.
  ///
  /// In en, this message translates to:
  /// **'Cello notes live on the bass clef, the staff for low sounds. This deep note is C, your thickest string.'**
  String get primerCelloBass;

  /// No description provided for @primerCelloFinger.
  ///
  /// In en, this message translates to:
  /// **'Press a finger onto a string to shorten it and the note gets higher. The tuner listens and shows if you\'re spot on.'**
  String get primerCelloFinger;

  /// No description provided for @primerGuitarTitle.
  ///
  /// In en, this message translates to:
  /// **'Six strings and tab'**
  String get primerGuitarTitle;

  /// No description provided for @primerGuitarStrings.
  ///
  /// In en, this message translates to:
  /// **'A guitar has six strings. From low (thick) to high (thin): E, A, D, G, B, E — yes, an E at each end!'**
  String get primerGuitarStrings;

  /// No description provided for @primerGuitarTab.
  ///
  /// In en, this message translates to:
  /// **'Guitar can be written as tab: six lines, one per string. A number is the fret to press; 0 means play the open string.'**
  String get primerGuitarTab;

  /// No description provided for @primerGuitarPlay.
  ///
  /// In en, this message translates to:
  /// **'Play the note shown, or strum along. The thinner the string, the higher it sings — from low E up to high E.'**
  String get primerGuitarPlay;

  /// No description provided for @primerSongsTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow the tune'**
  String get primerSongsTitle;

  /// No description provided for @primerSongsPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a song you know. The screen shows its tune as a line of notes, read left to right.'**
  String get primerSongsPick;

  /// No description provided for @primerSongsMarker.
  ///
  /// In en, this message translates to:
  /// **'A marker slides along the tune. Sing or play each note as it reaches the line — like following a bouncing ball.'**
  String get primerSongsMarker;

  /// No description provided for @primerKeyboardTitle.
  ///
  /// In en, this message translates to:
  /// **'The piano keys'**
  String get primerKeyboardTitle;

  /// No description provided for @primerKeyboardWhite.
  ///
  /// In en, this message translates to:
  /// **'The white keys are named A B C D E F G, repeating up the whole piano. The black keys sit in little groups of two and three.'**
  String get primerKeyboardWhite;

  /// No description provided for @primerKeyboardFindC.
  ///
  /// In en, this message translates to:
  /// **'Find C: it\'s the white key just to the LEFT of every group of TWO black keys. From C, climb up C D E F G A B C.'**
  String get primerKeyboardFindC;

  /// No description provided for @primerKeyboardHands.
  ///
  /// In en, this message translates to:
  /// **'Piano music uses two staves at once: the top staff for your right hand, the bottom staff for your left. Hear both together.'**
  String get primerKeyboardHands;

  /// No description provided for @primerTransposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Read one note, hear another'**
  String get primerTransposeTitle;

  /// No description provided for @primerTransposeSame.
  ///
  /// In en, this message translates to:
  /// **'Most instruments sound the note they read. Read a C, hear a C — simple.'**
  String get primerTransposeSame;

  /// No description provided for @primerTransposeShift.
  ///
  /// In en, this message translates to:
  /// **'But some are ‘transposing’: a trumpet in B♭ reads a C yet a B♭ comes out — a little lower. This game does that swap for you.'**
  String get primerTransposeShift;

  /// No description provided for @primerDrumsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading drums'**
  String get primerDrumsTitle;

  /// No description provided for @primerDrumsWhat.
  ///
  /// In en, this message translates to:
  /// **'Drums don\'t play high and low tunes — a drum just goes THUMP or TSS. So drum music shows WHICH drum and WHEN, not a pitch.'**
  String get primerDrumsWhat;

  /// No description provided for @primerDrumsLines.
  ///
  /// In en, this message translates to:
  /// **'Each line and space is a different drum: low down is the bass drum you kick, higher up are the snare and cymbals. Read left to right and play the beat.'**
  String get primerDrumsLines;

  /// No description provided for @primerBassTitle.
  ///
  /// In en, this message translates to:
  /// **'The bass clef'**
  String get primerBassTitle;

  /// No description provided for @primerBassClef.
  ///
  /// In en, this message translates to:
  /// **'This low staff is the bass clef (the F-clef). A cello or a left hand reads here. Its lines and spaces spell different notes than the treble clef.'**
  String get primerBassClef;

  /// No description provided for @primerBassMiddleC.
  ///
  /// In en, this message translates to:
  /// **'Middle C — the note in the middle of the piano — sits just above the bass staff, on its own little ledger line.'**
  String get primerBassMiddleC;

  /// No description provided for @primerLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Ledger lines'**
  String get primerLedgerTitle;

  /// No description provided for @primerLedgerMiddleC.
  ///
  /// In en, this message translates to:
  /// **'When a note won\'t fit on the five lines, we add a tiny extra line just for it — a ledger line. Middle C hangs on one, right below the treble staff.'**
  String get primerLedgerMiddleC;

  /// No description provided for @primerLedgerHigh.
  ///
  /// In en, this message translates to:
  /// **'The higher a note climbs above the staff, the more ledger lines it needs. Count them like the rungs of a ladder.'**
  String get primerLedgerHigh;

  /// No description provided for @primerAccidentalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharps and flats'**
  String get primerAccidentalsTitle;

  /// No description provided for @primerAccidentalsSharp.
  ///
  /// In en, this message translates to:
  /// **'A sharp ♯ in front of a note lifts it up by the smallest step, a semitone. C♯ is a hair higher than C.'**
  String get primerAccidentalsSharp;

  /// No description provided for @primerAccidentalsFlat.
  ///
  /// In en, this message translates to:
  /// **'A flat ♭ lowers a note by a semitone. D♭ is the very same key as C♯ — it just leans down from D.'**
  String get primerAccidentalsFlat;

  /// No description provided for @primerAccidentalsTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: which sign RAISES a note?'**
  String get primerAccidentalsTry;

  /// No description provided for @primerSpacingTitle.
  ///
  /// In en, this message translates to:
  /// **'Close and open'**
  String get primerSpacingTitle;

  /// No description provided for @primerSpacingClose.
  ///
  /// In en, this message translates to:
  /// **'In CLOSE position the top three voices are bunched together — the highest and the tenor sit within one octave.'**
  String get primerSpacingClose;

  /// No description provided for @primerSpacingOpen.
  ///
  /// In en, this message translates to:
  /// **'In OPEN position the top voices are spread out — the highest note is more than an octave above the tenor.'**
  String get primerSpacingOpen;

  /// No description provided for @primerSpacingTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: are these upper voices close or open?'**
  String get primerSpacingTry;

  /// No description provided for @primerStepSkipTitle.
  ///
  /// In en, this message translates to:
  /// **'Steps and skips'**
  String get primerStepSkipTitle;

  /// No description provided for @primerStepSkipStep.
  ///
  /// In en, this message translates to:
  /// **'A STEP moves to the next-door note — a line to the space touching it, one letter along: C to D.'**
  String get primerStepSkipStep;

  /// No description provided for @primerStepSkipSkip.
  ///
  /// In en, this message translates to:
  /// **'A SKIP jumps over one — a line straight to the next line: C to E. Skips sound bouncier than steps.'**
  String get primerStepSkipSkip;

  /// No description provided for @primerStepSkipTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: is this a step or a skip?'**
  String get primerStepSkipTry;

  /// No description provided for @primerIntervalsTitle.
  ///
  /// In en, this message translates to:
  /// **'How far apart?'**
  String get primerIntervalsTitle;

  /// No description provided for @primerIntervalsCount.
  ///
  /// In en, this message translates to:
  /// **'The distance between two notes is an interval. Count the letters including both ends: C to E is C-D-E — a 3rd.'**
  String get primerIntervalsCount;

  /// No description provided for @primerIntervalsWide.
  ///
  /// In en, this message translates to:
  /// **'The wider the gap, the bigger the number. C up to G is a 5th: C-D-E-F-G.'**
  String get primerIntervalsWide;

  /// No description provided for @primerIntervalsEar.
  ///
  /// In en, this message translates to:
  /// **'Narrow intervals sound close and gentle; wide ones sound open and bold. Listen to a small gap, then a big one.'**
  String get primerIntervalsEar;

  /// No description provided for @primerIntervalsSong.
  ///
  /// In en, this message translates to:
  /// **'You already know intervals from songs! A cuckoos call — “Kuck-uck” — is a falling minor 3rd. “Alle meine Entchen” starts with a major 2nd going up.'**
  String get primerIntervalsSong;

  /// No description provided for @primerKeySigTitle.
  ///
  /// In en, this message translates to:
  /// **'Key signatures'**
  String get primerKeySigTitle;

  /// No description provided for @primerKeySigWhat.
  ///
  /// In en, this message translates to:
  /// **'Instead of marking every sharp, we write them once at the very start — a key signature. It applies to the whole piece. This is G major: one sharp, F♯.'**
  String get primerKeySigWhat;

  /// No description provided for @primerKeySigCompare.
  ///
  /// In en, this message translates to:
  /// **'C major has no sharps or flats at all. Listen to C major — every note is a plain white key.'**
  String get primerKeySigCompare;

  /// No description provided for @primerKeySigTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many sharps does C major have?'**
  String get primerKeySigTry;

  /// No description provided for @primerTimeSigTitle.
  ///
  /// In en, this message translates to:
  /// **'Time signatures'**
  String get primerTimeSigTitle;

  /// No description provided for @primerTimeSigFour.
  ///
  /// In en, this message translates to:
  /// **'The two numbers at the start are the time signature. The top number is how many beats fill each measure — 4 means a steady four.'**
  String get primerTimeSigFour;

  /// No description provided for @primerTimeSigThree.
  ///
  /// In en, this message translates to:
  /// **'Change the top number to 3 and each measure has three beats — the gentle swing of a waltz. Count 1-2-3, 1-2-3.'**
  String get primerTimeSigThree;

  /// No description provided for @primerTimeSigTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many beats are in a 3/4 measure?'**
  String get primerTimeSigTry;

  /// No description provided for @primerChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Chord symbols'**
  String get primerChartTitle;

  /// No description provided for @primerChartMajor.
  ///
  /// In en, this message translates to:
  /// **'Above a tune you\'ll see chord symbols. A plain letter means a major chord: ‘C’ tells you to play a C major chord.'**
  String get primerChartMajor;

  /// No description provided for @primerChartMinor.
  ///
  /// In en, this message translates to:
  /// **'A small ‘m’ after the letter means minor: ‘Am’ is A minor — the same family, but a softer, sadder colour.'**
  String get primerChartMinor;

  /// No description provided for @primerUpbeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting on the upbeat'**
  String get primerUpbeatTitle;

  /// No description provided for @primerUpbeatDownbeat.
  ///
  /// In en, this message translates to:
  /// **'Most tunes start on beat 1 — the strong downbeat. Count ‘1-2-3-4’ and begin on the 1.'**
  String get primerUpbeatDownbeat;

  /// No description provided for @primerUpbeatUpbeat.
  ///
  /// In en, this message translates to:
  /// **'An upbeat (or pickup) starts with a note or two BEFORE the first barline, leading into beat 1. Listen — the tune leans in.'**
  String get primerUpbeatUpbeat;

  /// No description provided for @primerEnharmonicTitle.
  ///
  /// In en, this message translates to:
  /// **'The same note, two names'**
  String get primerEnharmonicTitle;

  /// No description provided for @primerEnharmonicSame.
  ///
  /// In en, this message translates to:
  /// **'This piano key can be written as F♯ or G♭ — the very same sound, spelled two ways. They are ‘enharmonic’ twins.'**
  String get primerEnharmonicSame;

  /// No description provided for @primerEnharmonicTwins.
  ///
  /// In en, this message translates to:
  /// **'So F♯ and G♭ sound identical. Other twins: C♯=D♭, D♯=E♭, G♯=A♭, A♯=B♭.'**
  String get primerEnharmonicTwins;

  /// No description provided for @primerEnharmonicTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: do F♯ and G♭ sound the same or different?'**
  String get primerEnharmonicTry;

  /// No description provided for @primerExpressionTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast or slow, loud or soft'**
  String get primerExpressionTitle;

  /// No description provided for @primerExpressionTempo.
  ///
  /// In en, this message translates to:
  /// **'Expression is HOW you play. One part is the speed (tempo): listen to this phrase slow, then fast.'**
  String get primerExpressionTempo;

  /// No description provided for @primerExpressionDynamics.
  ///
  /// In en, this message translates to:
  /// **'The other part is how loud (dynamics): the same phrase soft (p), then loud (f). Charades asks you to name what you heard.'**
  String get primerExpressionDynamics;

  /// No description provided for @primerRoadmapTitle.
  ///
  /// In en, this message translates to:
  /// **'Musical road signs'**
  String get primerRoadmapTitle;

  /// No description provided for @primerRoadmapDaCapo.
  ///
  /// In en, this message translates to:
  /// **'Some signs tell you where to go. Da Capo (D.C.) means \"from the top\" — jump back to the very beginning and play again.'**
  String get primerRoadmapDaCapo;

  /// No description provided for @primerRoadmapCoda.
  ///
  /// In en, this message translates to:
  /// **'Fine marks the end. Dal Segno (D.S.) jumps back to the sign, and a Coda is a special ending section you leap to. Match each sign to what it does!'**
  String get primerRoadmapCoda;

  /// No description provided for @primerTempoTitle.
  ///
  /// In en, this message translates to:
  /// **'How fast? Tempo words'**
  String get primerTempoTitle;

  /// No description provided for @primerTempoSlow.
  ///
  /// In en, this message translates to:
  /// **'At the top of a piece an Italian word gives the speed. Largo is very slow, Adagio is slow. Listen — these four notes are Adagio.'**
  String get primerTempoSlow;

  /// No description provided for @primerTempoFast.
  ///
  /// In en, this message translates to:
  /// **'Allegro is fast, Presto very fast. The same four notes, just quicker — listen to the difference.'**
  String get primerTempoFast;

  /// No description provided for @primerDynamicsTitle.
  ///
  /// In en, this message translates to:
  /// **'How loud? p and f'**
  String get primerDynamicsTitle;

  /// No description provided for @primerDynamicsSoft.
  ///
  /// In en, this message translates to:
  /// **'Dynamics tell you how loud to play. p (piano) means soft — and pp (pianissimo) is very soft. Listen: this is piano.'**
  String get primerDynamicsSoft;

  /// No description provided for @primerDynamicsLoud.
  ///
  /// In en, this message translates to:
  /// **'f (forte) means loud, and ff (fortissimo) very loud. The same notes again — now forte.'**
  String get primerDynamicsLoud;

  /// No description provided for @primerDottedTitle.
  ///
  /// In en, this message translates to:
  /// **'The dot that adds half'**
  String get primerDottedTitle;

  /// No description provided for @primerDottedPlain.
  ///
  /// In en, this message translates to:
  /// **'A half note lasts 2 beats. Count ‘1-2’ while it rings.'**
  String get primerDottedPlain;

  /// No description provided for @primerDottedDotted.
  ///
  /// In en, this message translates to:
  /// **'A dot after a note adds HALF its value again: 2 beats + 1 = a dotted half note of 3 beats. Count ‘1-2-3’.'**
  String get primerDottedDotted;

  /// No description provided for @primerRestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Silence has length'**
  String get primerRestsTitle;

  /// No description provided for @primerRestsSilence.
  ///
  /// In en, this message translates to:
  /// **'A rest is silence — and you count it, just like a note. Here it goes play, rest, play, rest — one beat each.'**
  String get primerRestsSilence;

  /// No description provided for @primerRestsMatch.
  ///
  /// In en, this message translates to:
  /// **'Every note value has a matching rest. A half note rings for 2 beats; a half rest is 2 beats of silence.'**
  String get primerRestsMatch;

  /// No description provided for @primerCurveTitle.
  ///
  /// In en, this message translates to:
  /// **'Ties and slurs'**
  String get primerCurveTitle;

  /// No description provided for @primerCurveTie.
  ///
  /// In en, this message translates to:
  /// **'A TIE joins two notes of the SAME pitch. Don\'t play the second one — hold the first right through both. C tied to C is one long C.'**
  String get primerCurveTie;

  /// No description provided for @primerCurveSlur.
  ///
  /// In en, this message translates to:
  /// **'A SLUR curves over DIFFERENT pitches. Play them smoothly, joined with no gap between them — that\'s legato.'**
  String get primerCurveSlur;

  /// No description provided for @primerCurveTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: same pitch under a curve — tie or slur?'**
  String get primerCurveTry;

  /// No description provided for @primerArticulationTitle.
  ///
  /// In en, this message translates to:
  /// **'How to play the note'**
  String get primerArticulationTitle;

  /// No description provided for @primerArticulationStaccato.
  ///
  /// In en, this message translates to:
  /// **'A dot above or below the notehead is staccato: play it short and detached, with air after it. (Careful — a dot BESIDE the note makes it longer instead!)'**
  String get primerArticulationStaccato;

  /// No description provided for @primerArticulationAccent.
  ///
  /// In en, this message translates to:
  /// **'A wedge > is an accent: give that note an extra push so it stands out from its neighbours.'**
  String get primerArticulationAccent;

  /// No description provided for @primerBeamTitle.
  ///
  /// In en, this message translates to:
  /// **'Flags and beams'**
  String get primerBeamTitle;

  /// No description provided for @primerBeamFlag.
  ///
  /// In en, this message translates to:
  /// **'A lone eighth note wears a flag on its stem. Here a rest splits the eighths apart, so each one keeps its own flag.'**
  String get primerBeamFlag;

  /// No description provided for @primerBeamBeam.
  ///
  /// In en, this message translates to:
  /// **'When eighths share a beat they are joined by a BEAM instead of flags — the same sound, just tidier to read.'**
  String get primerBeamBeam;

  /// No description provided for @primerBeamTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: two eighths joined on one beat are…?'**
  String get primerBeamTry;

  /// No description provided for @primerToneTitle.
  ///
  /// In en, this message translates to:
  /// **'Half steps and whole steps'**
  String get primerToneTitle;

  /// No description provided for @primerToneHalf.
  ///
  /// In en, this message translates to:
  /// **'A half step (semitone) is the smallest step on the keyboard — neighbours with nothing between. E to F is a half step: no black key between them.'**
  String get primerToneHalf;

  /// No description provided for @primerToneWhole.
  ///
  /// In en, this message translates to:
  /// **'A whole step is two half steps. C to D is a whole step — there IS a black key between them.'**
  String get primerToneWhole;

  /// No description provided for @primerToneTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: E to F — whole step or half step?'**
  String get primerToneTry;

  /// No description provided for @primerClefTitle.
  ///
  /// In en, this message translates to:
  /// **'Which clef?'**
  String get primerClefTitle;

  /// No description provided for @primerClefTreble.
  ///
  /// In en, this message translates to:
  /// **'The treble clef (G-clef) curls around the line that means G. It is used for higher notes — right hand, flute, violin.'**
  String get primerClefTreble;

  /// No description provided for @primerClefBass.
  ///
  /// In en, this message translates to:
  /// **'The bass clef (F-clef) puts two dots around the line that means F. It is used for lower notes — left hand, cello, bass.'**
  String get primerClefBass;

  /// No description provided for @primerVoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Four voices at once'**
  String get primerVoicesTitle;

  /// No description provided for @primerVoicesChord.
  ///
  /// In en, this message translates to:
  /// **'A choir sings four lines together: Soprano (highest), Alto, Tenor, Bass (lowest). Sounded at the same time they make a chord.'**
  String get primerVoicesChord;

  /// No description provided for @primerVoicesFollow.
  ///
  /// In en, this message translates to:
  /// **'To read one voice, follow only its line: the soprano is the top note, the bass the bottom. Listen — top voice, then bottom.'**
  String get primerVoicesFollow;

  /// No description provided for @primerDirectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Up or down?'**
  String get primerDirectionTitle;

  /// No description provided for @primerDirectionUp.
  ///
  /// In en, this message translates to:
  /// **'When a melody climbs, every note is higher than the one before — on the staff the notes walk upward, and the sound rises.'**
  String get primerDirectionUp;

  /// No description provided for @primerDirectionDown.
  ///
  /// In en, this message translates to:
  /// **'When it falls, every note is lower than the one before — the notes walk down the staff, and the sound sinks.'**
  String get primerDirectionDown;

  /// No description provided for @primerDirectionTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: which way does this pair go?'**
  String get primerDirectionTry;

  /// No description provided for @primerSameDiffTitle.
  ///
  /// In en, this message translates to:
  /// **'Same or different?'**
  String get primerSameDiffTitle;

  /// No description provided for @primerSameDiffSame.
  ///
  /// In en, this message translates to:
  /// **'Two notes at the SAME pitch sound exactly alike — like an echo. On the staff they sit in the very same place.'**
  String get primerSameDiffSame;

  /// No description provided for @primerSameDiffDifferent.
  ///
  /// In en, this message translates to:
  /// **'If the second note is even one step higher or lower, it is different — and it sits somewhere else on the staff. Listen: C then D.'**
  String get primerSameDiffDifferent;

  /// No description provided for @primerSameDiffTry.
  ///
  /// In en, this message translates to:
  /// **'Now listen: are these two notes the same or different?'**
  String get primerSameDiffTry;

  /// No description provided for @primerCountTitle.
  ///
  /// In en, this message translates to:
  /// **'How many notes?'**
  String get primerCountTitle;

  /// No description provided for @primerCountThree.
  ///
  /// In en, this message translates to:
  /// **'Listen and count how many separate notes go by. Here there are three — count one for each new sound.'**
  String get primerCountThree;

  /// No description provided for @primerCountFour.
  ///
  /// In en, this message translates to:
  /// **'Now four. They come quickly, so count each one the moment it arrives.'**
  String get primerCountFour;

  /// No description provided for @primerCountTry.
  ///
  /// In en, this message translates to:
  /// **'Now listen: how many notes do you hear?'**
  String get primerCountTry;

  /// No description provided for @primerAccentTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong and weak beats'**
  String get primerAccentTitle;

  /// No description provided for @primerAccentCount.
  ///
  /// In en, this message translates to:
  /// **'In 4/4 you count 1-2-3-4 over and over. Beat 1 is the STRONG beat — the one you tap hardest. Beats 2, 3 and 4 are lighter.'**
  String get primerAccentCount;

  /// No description provided for @primerAccentThree.
  ///
  /// In en, this message translates to:
  /// **'The meter decides which beat is strong. In 3/4 you count 1-2-3, and the 1 is strong again — that\'s the lilt of a waltz.'**
  String get primerAccentThree;

  /// No description provided for @primerAccentTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: in 4/4, which beat is the strongest?'**
  String get primerAccentTry;

  /// No description provided for @primerSeventhTitle.
  ///
  /// In en, this message translates to:
  /// **'Adding a seventh'**
  String get primerSeventhTitle;

  /// No description provided for @primerSeventhTriad.
  ///
  /// In en, this message translates to:
  /// **'A triad is three notes — take one, skip one, take the next, skip one: C, E, G. That is C major, and it sounds settled.'**
  String get primerSeventhTriad;

  /// No description provided for @primerSeventhAdd.
  ///
  /// In en, this message translates to:
  /// **'Add one MORE note the same way (skip one, take the next) and you get a seventh chord: C E G B♭. It sounds restless — as if it wants to move on.'**
  String get primerSeventhAdd;

  /// No description provided for @primerSeventhTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try: how many notes are in a seventh chord?'**
  String get primerSeventhTry;

  /// No description provided for @primerRomanTitle.
  ///
  /// In en, this message translates to:
  /// **'Numbering the chords'**
  String get primerRomanTitle;

  /// No description provided for @primerRomanDegree.
  ///
  /// In en, this message translates to:
  /// **'Number the notes of the scale 1 to 7. Build a chord on each step and name it with a Roman numeral. On step 1 of C major sits C E G — chord I.'**
  String get primerRomanDegree;

  /// No description provided for @primerRomanCase.
  ///
  /// In en, this message translates to:
  /// **'CAPITALS mean a major chord (I, IV, V); small letters mean minor (ii, iii, vi). On step 2 of C major sits D F A — chord ii, D minor.'**
  String get primerRomanCase;

  /// No description provided for @primerCadenceTitle.
  ///
  /// In en, this message translates to:
  /// **'How a phrase ends'**
  String get primerCadenceTitle;

  /// No description provided for @primerCadenceFull.
  ///
  /// In en, this message translates to:
  /// **'A cadence is how a phrase ends — like the end of a sentence. Ending on the HOME chord sounds finished, like a full stop. Listen: away, then home.'**
  String get primerCadenceFull;

  /// No description provided for @primerCadenceHalf.
  ///
  /// In en, this message translates to:
  /// **'Ending on a different chord leaves it hanging, like a question mark — your ear expects more to come. Listen: home, then away.'**
  String get primerCadenceHalf;

  /// No description provided for @primerPhraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Question and answer'**
  String get primerPhraseTitle;

  /// No description provided for @primerPhraseQuestion.
  ///
  /// In en, this message translates to:
  /// **'Music comes in phrases, like sentences. This one climbs away and stops in the air — it sounds like a QUESTION.'**
  String get primerPhraseQuestion;

  /// No description provided for @primerPhraseAnswer.
  ///
  /// In en, this message translates to:
  /// **'The answering phrase comes back to the note the tune started from — its home note. That is why it sounds finished.'**
  String get primerPhraseAnswer;

  /// No description provided for @primerBowTitle.
  ///
  /// In en, this message translates to:
  /// **'Which way the bow goes'**
  String get primerBowTitle;

  /// No description provided for @primerBowDown.
  ///
  /// In en, this message translates to:
  /// **'⊓ means DOWN-bow: pull the bow from the frog (your hand) toward the tip. It\'s the heavier direction, so it suits strong beats.'**
  String get primerBowDown;

  /// No description provided for @primerBowUp.
  ///
  /// In en, this message translates to:
  /// **'∨ means UP-bow: push from the tip back toward the frog. It\'s lighter — good for upbeats and lead-ins.'**
  String get primerBowUp;

  /// No description provided for @primerTenorTitle.
  ///
  /// In en, this message translates to:
  /// **'The tenor clef'**
  String get primerTenorTitle;

  /// No description provided for @primerTenorC.
  ///
  /// In en, this message translates to:
  /// **'The tenor clef is a C-clef: the middle of the sign points straight at middle C. Wherever the sign sits, that line IS middle C.'**
  String get primerTenorC;

  /// No description provided for @primerTenorWhy.
  ///
  /// In en, this message translates to:
  /// **'Cellos and trombones use it for their higher notes — it keeps them on the staff instead of piling up ledger lines above the bass clef.'**
  String get primerTenorWhy;

  /// No description provided for @primerGrandTitle.
  ///
  /// In en, this message translates to:
  /// **'Two staves, two hands'**
  String get primerGrandTitle;

  /// No description provided for @primerGrandTop.
  ///
  /// In en, this message translates to:
  /// **'The piano writes on a GRAND STAFF: two staves joined by a brace. The top one is treble — usually your right hand.'**
  String get primerGrandTop;

  /// No description provided for @primerGrandBottom.
  ///
  /// In en, this message translates to:
  /// **'The bottom one is bass — usually your left hand. Middle C sits in the gap between the two staves, on its own little ledger line.'**
  String get primerGrandBottom;

  /// No description provided for @colorScaffoldLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour helper for beginners'**
  String get colorScaffoldLabel;

  /// No description provided for @colorScaffoldSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tint notes by their letter — turn it off once the staff is familiar'**
  String get colorScaffoldSubtitle;

  /// No description provided for @notationFontLabel.
  ///
  /// In en, this message translates to:
  /// **'Notation font'**
  String get notationFontLabel;

  /// No description provided for @notationFontSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The typeface used to draw notes and symbols.'**
  String get notationFontSubtitle;

  /// No description provided for @scoreFontBravura.
  ///
  /// In en, this message translates to:
  /// **'Bravura'**
  String get scoreFontBravura;

  /// No description provided for @scoreFontPetaluma.
  ///
  /// In en, this message translates to:
  /// **'Petaluma (handwritten)'**
  String get scoreFontPetaluma;

  /// No description provided for @scoreFontLeland.
  ///
  /// In en, this message translates to:
  /// **'Leland'**
  String get scoreFontLeland;

  /// No description provided for @scoreFontLeipzig.
  ///
  /// In en, this message translates to:
  /// **'Leipzig'**
  String get scoreFontLeipzig;

  /// No description provided for @showNoteNamesLabel.
  ///
  /// In en, this message translates to:
  /// **'Note names under the staff'**
  String get showNoteNamesLabel;

  /// No description provided for @showNoteNamesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Print each note\'s letter as a reading aid — hidden in games where naming the note is the challenge'**
  String get showNoteNamesSubtitle;

  /// No description provided for @smartTabFingeringLabel.
  ///
  /// In en, this message translates to:
  /// **'Smart tab fingering'**
  String get smartTabFingeringLabel;

  /// No description provided for @smartTabFingeringSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use a small on-device AI model to finger a score as tab more like a human (a one-time download). Off = the built-in heuristic only, no model'**
  String get smartTabFingeringSubtitle;

  /// No description provided for @authenticSlidesLabel.
  ///
  /// In en, this message translates to:
  /// **'Authentic Amiga pitch slides'**
  String get authenticSlidesLabel;

  /// No description provided for @authenticSlidesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play imported MOD and S3M modules the way the hardware did — a slide speeds up as it rises. Off is gentler and evenly spaced. Only affects those two formats; XM, IT and songs you make here are unchanged'**
  String get authenticSlidesSubtitle;

  /// No description provided for @debugModeEnabled.
  ///
  /// In en, this message translates to:
  /// **'Debug settings unlocked!'**
  String get debugModeEnabled;

  /// No description provided for @debugSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get debugSectionTitle;

  /// No description provided for @debugUnlockLabel.
  ///
  /// In en, this message translates to:
  /// **'Unlock all games'**
  String get debugUnlockLabel;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgain;

  /// No description provided for @backButton.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButton;

  /// No description provided for @wholeNote.
  ///
  /// In en, this message translates to:
  /// **'Whole note'**
  String get wholeNote;

  /// No description provided for @halfNote.
  ///
  /// In en, this message translates to:
  /// **'Half note'**
  String get halfNote;

  /// No description provided for @quarterNote.
  ///
  /// In en, this message translates to:
  /// **'Quarter note'**
  String get quarterNote;

  /// No description provided for @eighthNote.
  ///
  /// In en, this message translates to:
  /// **'Eighth note'**
  String get eighthNote;

  /// No description provided for @sixteenthNote.
  ///
  /// In en, this message translates to:
  /// **'Sixteenth note'**
  String get sixteenthNote;

  /// No description provided for @wholeRest.
  ///
  /// In en, this message translates to:
  /// **'Whole rest'**
  String get wholeRest;

  /// No description provided for @halfRest.
  ///
  /// In en, this message translates to:
  /// **'Half rest'**
  String get halfRest;

  /// No description provided for @quarterRest.
  ///
  /// In en, this message translates to:
  /// **'Quarter rest'**
  String get quarterRest;

  /// No description provided for @eighthRest.
  ///
  /// In en, this message translates to:
  /// **'Eighth rest'**
  String get eighthRest;

  /// No description provided for @sixteenthRest.
  ///
  /// In en, this message translates to:
  /// **'Sixteenth rest'**
  String get sixteenthRest;

  /// No description provided for @gameTuner.
  ///
  /// In en, this message translates to:
  /// **'Tuner'**
  String get gameTuner;

  /// No description provided for @gameTunerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live intonation — play or sing a note'**
  String get gameTunerSubtitle;

  /// No description provided for @gamePlayAlong.
  ///
  /// In en, this message translates to:
  /// **'Play along'**
  String get gamePlayAlong;

  /// No description provided for @gamePlayAlongSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow the moving score in first position'**
  String get gamePlayAlongSubtitle;

  /// No description provided for @gamePlayAlongGuitarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow the moving score on the guitar'**
  String get gamePlayAlongGuitarSubtitle;

  /// No description provided for @gamePlayAlongKeyboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play the moving score on the keys'**
  String get gamePlayAlongKeyboardSubtitle;

  /// No description provided for @gameSingAlong.
  ///
  /// In en, this message translates to:
  /// **'Sing along'**
  String get gameSingAlong;

  /// No description provided for @gameSingAlongSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match the moving score with your voice'**
  String get gameSingAlongSubtitle;

  /// No description provided for @gameMidiPlayAlong.
  ///
  /// In en, this message translates to:
  /// **'Play a MIDI file'**
  String get gameMidiPlayAlong;

  /// No description provided for @gameMidiPlayAlongSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a .mid and play or sing along to it'**
  String get gameMidiPlayAlongSubtitle;

  /// No description provided for @midiPlayAlongHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a MIDI file and play or sing along to its melody on a moving score.'**
  String get midiPlayAlongHint;

  /// No description provided for @midiPlayAlongChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a MIDI file'**
  String get midiPlayAlongChoose;

  /// No description provided for @midiPlayAlongFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that MIDI file.'**
  String get midiPlayAlongFailed;

  /// No description provided for @gameOdeToJoy.
  ///
  /// In en, this message translates to:
  /// **'Ode to Joy'**
  String get gameOdeToJoy;

  /// No description provided for @gameMaryLamb.
  ///
  /// In en, this message translates to:
  /// **'Mary\'s Lamb'**
  String get gameMaryLamb;

  /// No description provided for @gameSightReading.
  ///
  /// In en, this message translates to:
  /// **'Sight-sing'**
  String get gameSightReading;

  /// No description provided for @gameSightReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read a fresh tune and sing it'**
  String get gameSightReadingSubtitle;

  /// No description provided for @gameFreeSing.
  ///
  /// In en, this message translates to:
  /// **'Free Sing'**
  String get gameFreeSing;

  /// No description provided for @gameFreeSingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sing a tune and hear it back'**
  String get gameFreeSingSubtitle;

  /// No description provided for @freeSingPrompt.
  ///
  /// In en, this message translates to:
  /// **'Sing a tune…'**
  String get freeSingPrompt;

  /// No description provided for @freeSingRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get freeSingRecord;

  /// No description provided for @freeSingCaptured.
  ///
  /// In en, this message translates to:
  /// **'{count} notes captured'**
  String freeSingCaptured(int count);

  /// No description provided for @gameChordListener.
  ///
  /// In en, this message translates to:
  /// **'Chord listener'**
  String get gameChordListener;

  /// No description provided for @gameChordListenerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name the chord you strum or play'**
  String get gameChordListenerSubtitle;

  /// No description provided for @gameChordProgression.
  ///
  /// In en, this message translates to:
  /// **'Chord play-along'**
  String get gameChordProgression;

  /// No description provided for @gameChordProgressionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Strum the progression as it scrolls by'**
  String get gameChordProgressionSubtitle;

  /// No description provided for @micStart.
  ///
  /// In en, this message translates to:
  /// **'Start listening'**
  String get micStart;

  /// No description provided for @micStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get micStop;

  /// No description provided for @micInput.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get micInput;

  /// No description provided for @micInputHint.
  ///
  /// In en, this message translates to:
  /// **'Used by the tuner and Play Along until you close the app.'**
  String get micInputHint;

  /// No description provided for @micInputDefaultOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the system default is available.'**
  String get micInputDefaultOnly;

  /// No description provided for @micInputListFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not list microphones. Try again or use the system default.'**
  String get micInputListFailed;

  /// No description provided for @micInputUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The selected microphone is unavailable. Reconnect it or choose another input.'**
  String get micInputUnavailable;

  /// No description provided for @micInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Microphone disconnected or interrupted. Check the input and start again.'**
  String get micInterrupted;

  /// No description provided for @micPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission denied. Enable it in system settings.'**
  String get micPermissionDenied;

  /// No description provided for @micUnsupported.
  ///
  /// In en, this message translates to:
  /// **'PCM capture is not supported on this device.'**
  String get micUnsupported;

  /// No description provided for @micStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the microphone: {detail}'**
  String micStartFailed(String detail);

  /// No description provided for @tunerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Play or sing a note'**
  String get tunerPrompt;

  /// No description provided for @tunerCents.
  ///
  /// In en, this message translates to:
  /// **'{cents} cents'**
  String tunerCents(String cents);

  /// No description provided for @tunerHistory.
  ///
  /// In en, this message translates to:
  /// **'Pitch history · 5 s'**
  String get tunerHistory;

  /// No description provided for @tunerInTuneShare.
  ///
  /// In en, this message translates to:
  /// **'In tune'**
  String get tunerInTuneShare;

  /// No description provided for @tunerTone.
  ///
  /// In en, this message translates to:
  /// **'Play tone'**
  String get tunerTone;

  /// No description provided for @tunerOpenStrings.
  ///
  /// In en, this message translates to:
  /// **'Open strings (remove capo)'**
  String get tunerOpenStrings;

  /// No description provided for @tunerOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Disabled strings are outside the tuner\'s detection range.'**
  String get tunerOutOfRange;

  /// No description provided for @tunerPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play the reference tone.'**
  String get tunerPlaybackFailed;

  /// No description provided for @tunerTolerance.
  ///
  /// In en, this message translates to:
  /// **'Tuning tolerance'**
  String get tunerTolerance;

  /// No description provided for @tunerMandolin.
  ///
  /// In en, this message translates to:
  /// **'Mandolin'**
  String get tunerMandolin;

  /// No description provided for @tunerReference.
  ///
  /// In en, this message translates to:
  /// **'Reference pitch'**
  String get tunerReference;

  /// No description provided for @tunerInstrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get tunerInstrument;

  /// No description provided for @tunerInstrumentChromatic.
  ///
  /// In en, this message translates to:
  /// **'Chromatic'**
  String get tunerInstrumentChromatic;

  /// No description provided for @tunerInstrumentCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get tunerInstrumentCello;

  /// No description provided for @tunerInstrumentGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get tunerInstrumentGuitar;

  /// No description provided for @tunerInstrumentViolin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get tunerInstrumentViolin;

  /// No description provided for @tunerPickString.
  ///
  /// In en, this message translates to:
  /// **'Tap a string to tune it'**
  String get tunerPickString;

  /// No description provided for @tunerTuneString.
  ///
  /// In en, this message translates to:
  /// **'Tune the {string} string'**
  String tunerTuneString(String string);

  /// No description provided for @tunerStringInTune.
  ///
  /// In en, this message translates to:
  /// **'In tune!'**
  String get tunerStringInTune;

  /// No description provided for @takeReport.
  ///
  /// In en, this message translates to:
  /// **'Pitch report'**
  String get takeReport;

  /// No description provided for @takeCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get takeCsv;

  /// No description provided for @takeUnmeasured.
  ///
  /// In en, this message translates to:
  /// **'No target pitch detected'**
  String get takeUnmeasured;

  /// No description provided for @takeAbsolute.
  ///
  /// In en, this message translates to:
  /// **'Mean error'**
  String get takeAbsolute;

  /// No description provided for @takeMeasured.
  ///
  /// In en, this message translates to:
  /// **'Measured'**
  String get takeMeasured;

  /// No description provided for @takeCurrent.
  ///
  /// In en, this message translates to:
  /// **'This take'**
  String get takeCurrent;

  /// No description provided for @takePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get takePrevious;

  /// No description provided for @takeLegend.
  ///
  /// In en, this message translates to:
  /// **'+ means sharp and − means flat. Mean error ignores direction. Measured shows how often the pitch was close enough to identify the target.'**
  String get takeLegend;

  /// No description provided for @takeRepeatHint.
  ///
  /// In en, this message translates to:
  /// **'Repeat at the same tempo and difficulty to compare notes.'**
  String get takeRepeatHint;

  /// No description provided for @playAlongScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get playAlongScore;

  /// No description provided for @playAlongNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get playAlongNow;

  /// No description provided for @playAlongYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get playAlongYou;

  /// No description provided for @playAlongCountIn.
  ///
  /// In en, this message translates to:
  /// **'count-in'**
  String get playAlongCountIn;

  /// No description provided for @playAlongPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get playAlongPreview;

  /// No description provided for @playAlongReference.
  ///
  /// In en, this message translates to:
  /// **'Starting note'**
  String get playAlongReference;

  /// No description provided for @playAlongViewLabel.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get playAlongViewLabel;

  /// No description provided for @playAlongViewHighway.
  ///
  /// In en, this message translates to:
  /// **'Highway'**
  String get playAlongViewHighway;

  /// No description provided for @playAlongViewNotation.
  ///
  /// In en, this message translates to:
  /// **'Notation'**
  String get playAlongViewNotation;

  /// No description provided for @playAlongViewFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling'**
  String get playAlongViewFalling;

  /// No description provided for @playAlongViewCoach.
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get playAlongViewCoach;

  /// No description provided for @playAlongNext.
  ///
  /// In en, this message translates to:
  /// **'next'**
  String get playAlongNext;

  /// No description provided for @playAlongLoopHint.
  ///
  /// In en, this message translates to:
  /// **'Tap two notes to loop that section'**
  String get playAlongLoopHint;

  /// No description provided for @playAlongLoopEnd.
  ///
  /// In en, this message translates to:
  /// **'Now tap the last note of the loop'**
  String get playAlongLoopEnd;

  /// No description provided for @playAlongLooping.
  ///
  /// In en, this message translates to:
  /// **'Looping this section — tap a note to clear'**
  String get playAlongLooping;

  /// No description provided for @playAlongMarkFlat.
  ///
  /// In en, this message translates to:
  /// **'flat'**
  String get playAlongMarkFlat;

  /// No description provided for @playAlongMarkSharp.
  ///
  /// In en, this message translates to:
  /// **'sharp'**
  String get playAlongMarkSharp;

  /// No description provided for @playAlongMarkMiss.
  ///
  /// In en, this message translates to:
  /// **'missed'**
  String get playAlongMarkMiss;

  /// No description provided for @playAlongBacking.
  ///
  /// In en, this message translates to:
  /// **'Backing (use headphones)'**
  String get playAlongBacking;

  /// No description provided for @playAlongFingerings.
  ///
  /// In en, this message translates to:
  /// **'Show fingering'**
  String get playAlongFingerings;

  /// No description provided for @playAlongTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get playAlongTempo;

  /// No description provided for @playAlongDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get playAlongDifficulty;

  /// No description provided for @playAlongDifficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get playAlongDifficultyEasy;

  /// No description provided for @playAlongDifficultyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get playAlongDifficultyMedium;

  /// No description provided for @playAlongDifficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get playAlongDifficultyHard;

  /// No description provided for @chordListenerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Strum or play a chord'**
  String get chordListenerPrompt;

  /// No description provided for @chordListenerMatch.
  ///
  /// In en, this message translates to:
  /// **'{percent}% match'**
  String chordListenerMatch(int percent);

  /// No description provided for @chordListenerHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard pitch classes'**
  String get chordListenerHeard;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version, licenses and credits'**
  String get aboutSubtitle;

  /// No description provided for @appLegalese.
  ///
  /// In en, this message translates to:
  /// **'© 2026 Christian Ströbele'**
  String get appLegalese;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Music notation & harmony — from primary school onward'**
  String get aboutTagline;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersionLabel(String version);

  /// No description provided for @aboutProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aboutProvider;

  /// No description provided for @aboutContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get aboutContact;

  /// No description provided for @aboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get aboutPrivacy;

  /// No description provided for @aboutPrivacyText.
  ///
  /// In en, this message translates to:
  /// **'CometBeat works entirely on your device. Microphone audio (for the tuner and play-along) is analysed locally in real time — never recorded, stored, or sent anywhere. There are no accounts, no ads, and no tracking.'**
  String get aboutPrivacyText;

  /// No description provided for @aboutDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer'**
  String get aboutDisclaimer;

  /// No description provided for @aboutDisclaimerText.
  ///
  /// In en, this message translates to:
  /// **'CometBeat is a learning aid, provided as is and without warranty. Curriculum levels are generic guidance, not an official syllabus.'**
  String get aboutDisclaimerText;

  /// No description provided for @aboutCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get aboutCredits;

  /// No description provided for @aboutCreditsText.
  ///
  /// In en, this message translates to:
  /// **'Music engraving uses the Bravura font (SIL Open Font License).'**
  String get aboutCreditsText;

  /// No description provided for @aboutOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutOpenSourceLicenses;

  /// No description provided for @gameSyncRead.
  ///
  /// In en, this message translates to:
  /// **'On the Beat or Off?'**
  String get gameSyncRead;

  /// No description provided for @gameSyncReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Straight rhythm, or syncopated?'**
  String get gameSyncReadSubtitle;

  /// No description provided for @syncReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Is this rhythm on the beat, or syncopated?'**
  String get syncReadPrompt;

  /// No description provided for @syncReadStraight.
  ///
  /// In en, this message translates to:
  /// **'On the beat'**
  String get syncReadStraight;

  /// No description provided for @syncReadSyncopated.
  ///
  /// In en, this message translates to:
  /// **'Syncopated'**
  String get syncReadSyncopated;

  /// No description provided for @gameTripletRead.
  ///
  /// In en, this message translates to:
  /// **'Even or Triplet?'**
  String get gameTripletRead;

  /// No description provided for @gameTripletReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Is the beat split in two, or in three?'**
  String get gameTripletReadSubtitle;

  /// No description provided for @tripletReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'How is the beat split?'**
  String get tripletReadPrompt;

  /// No description provided for @tripletReadEven.
  ///
  /// In en, this message translates to:
  /// **'Even (2)'**
  String get tripletReadEven;

  /// No description provided for @tripletReadTriplet.
  ///
  /// In en, this message translates to:
  /// **'Triplet (3)'**
  String get tripletReadTriplet;

  /// No description provided for @gameOrnamentRead.
  ///
  /// In en, this message translates to:
  /// **'Which Ornament?'**
  String get gameOrnamentRead;

  /// No description provided for @gameOrnamentReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the trill, mordent or turn'**
  String get gameOrnamentReadSubtitle;

  /// No description provided for @ornamentReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which ornament is on the note?'**
  String get ornamentReadPrompt;

  /// No description provided for @ornamentTrill.
  ///
  /// In en, this message translates to:
  /// **'Trill'**
  String get ornamentTrill;

  /// No description provided for @ornamentMordent.
  ///
  /// In en, this message translates to:
  /// **'Mordent'**
  String get ornamentMordent;

  /// No description provided for @ornamentTurn.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get ornamentTurn;

  /// No description provided for @primerSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'On the beat, or off?'**
  String get primerSyncTitle;

  /// No description provided for @primerSyncStraight.
  ///
  /// In en, this message translates to:
  /// **'Usually the notes land right ON the beats — count 1-2-3-4 and each note lands on a number. Steady and square.'**
  String get primerSyncStraight;

  /// No description provided for @primerSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Syncopation pushes notes OFF the beat, onto the \"and\" in between. The accent lands where your ear didnt expect it — thats the kick you feel in pop and jazz.'**
  String get primerSyncOff;

  /// No description provided for @primerTripletTitle.
  ///
  /// In en, this message translates to:
  /// **'Two or three in a beat'**
  String get primerTripletTitle;

  /// No description provided for @primerTripletEven.
  ///
  /// In en, this message translates to:
  /// **'Normally a beat splits into TWO even halves: \"1-and\". Two eighth notes.'**
  String get primerTripletEven;

  /// No description provided for @primerTripletThree.
  ///
  /// In en, this message translates to:
  /// **'A triplet squeezes THREE equal notes into that same beat: \"trip-o-let\". It gets a little 3 above it.'**
  String get primerTripletThree;

  /// No description provided for @primerOrnamentTitle.
  ///
  /// In en, this message translates to:
  /// **'Decorating a note'**
  String get primerOrnamentTitle;

  /// No description provided for @primerOrnamentTrill.
  ///
  /// In en, this message translates to:
  /// **'Ornaments are little signs that dress up a note. A trill (tr) shakes quickly between the note and the one just above it.'**
  String get primerOrnamentTrill;

  /// No description provided for @primerOrnamentTurn.
  ///
  /// In en, this message translates to:
  /// **'A turn (a sideways S) curls AROUND the note: the note above, the note, the note below, then back. A mordent is just one quick flick up and back.'**
  String get primerOrnamentTurn;

  /// No description provided for @gameFormRead.
  ///
  /// In en, this message translates to:
  /// **'Label the Form'**
  String get gameFormRead;

  /// No description provided for @gameFormReadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hear the sections; name the shape (ABA…)'**
  String get gameFormReadSubtitle;

  /// No description provided for @formReadPrompt.
  ///
  /// In en, this message translates to:
  /// **'What is the form? (same colour = same tune)'**
  String get formReadPrompt;

  /// No description provided for @formReadListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get formReadListen;

  /// No description provided for @primerFormTitle.
  ///
  /// In en, this message translates to:
  /// **'The shape of a piece'**
  String get primerFormTitle;

  /// No description provided for @primerFormSection.
  ///
  /// In en, this message translates to:
  /// **'Music is built from sections. Here is a little tune — call it section A. Whenever it comes back, it is A again.'**
  String get primerFormSection;

  /// No description provided for @primerFormAba.
  ///
  /// In en, this message translates to:
  /// **'A different tune is a new letter — section B. Tune, different tune, then the first tune again makes the form A-B-A. Lots of songs are shaped this way!'**
  String get primerFormAba;

  /// No description provided for @gameMode.
  ///
  /// In en, this message translates to:
  /// **'Which Mode?'**
  String get gameMode;

  /// No description provided for @gameModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Major, minor or Dorian?'**
  String get gameModeSubtitle;

  /// No description provided for @modePrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen! Which mode is it?'**
  String get modePrompt;

  /// No description provided for @modeMajor.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get modeMajor;

  /// No description provided for @modeMinor.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get modeMinor;

  /// No description provided for @modeDorian.
  ///
  /// In en, this message translates to:
  /// **'Dorian'**
  String get modeDorian;

  /// No description provided for @primerModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Three colours of scale'**
  String get primerModeTitle;

  /// No description provided for @primerModeMajor.
  ///
  /// In en, this message translates to:
  /// **'A major scale sounds bright and happy. Listen to it climb.'**
  String get primerModeMajor;

  /// No description provided for @primerModeMinor.
  ///
  /// In en, this message translates to:
  /// **'A minor scale sounds darker — its 3rd, 6th and 7th steps sit a little lower.'**
  String get primerModeMinor;

  /// No description provided for @primerModeDorian.
  ///
  /// In en, this message translates to:
  /// **'Dorian is like minor, but its 6th step is raised — so it sounds minor with a brighter twist. That one note is the whole secret!'**
  String get primerModeDorian;

  /// No description provided for @textbookTitle.
  ///
  /// In en, this message translates to:
  /// **'Textbook'**
  String get textbookTitle;

  /// No description provided for @textbookTabRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get textbookTabRead;

  /// No description provided for @textbookIntro.
  ///
  /// In en, this message translates to:
  /// **'Work through music from the very start. Each topic has a short lesson (see it, hear it) and games to practise it.'**
  String get textbookIntro;

  /// No description provided for @textbookComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Lesson coming soon'**
  String get textbookComingSoon;

  /// No description provided for @textbookReadLesson.
  ///
  /// In en, this message translates to:
  /// **'Read the lesson'**
  String get textbookReadLesson;

  /// No description provided for @textbookPractise.
  ///
  /// In en, this message translates to:
  /// **'Practise'**
  String get textbookPractise;

  /// No description provided for @formAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'See the form'**
  String get formAnalysisTitle;

  /// No description provided for @formAnalysisPlayWhole.
  ///
  /// In en, this message translates to:
  /// **'Play the whole piece'**
  String get formAnalysisPlayWhole;

  /// No description provided for @formAnalysisHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a block to hear that section.'**
  String get formAnalysisHint;

  /// No description provided for @harmonyAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'See the harmony'**
  String get harmonyAnalysisTitle;

  /// No description provided for @harmonyAnalysisHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a chord to hear it.'**
  String get harmonyAnalysisHint;

  /// No description provided for @funcTonic.
  ///
  /// In en, this message translates to:
  /// **'Home (tonic)'**
  String get funcTonic;

  /// No description provided for @funcSubdominant.
  ///
  /// In en, this message translates to:
  /// **'Away (subdominant)'**
  String get funcSubdominant;

  /// No description provided for @funcDominant.
  ///
  /// In en, this message translates to:
  /// **'Tension (dominant)'**
  String get funcDominant;

  /// No description provided for @funcTonicKid.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get funcTonicKid;

  /// No description provided for @funcSubdominantKid.
  ///
  /// In en, this message translates to:
  /// **'Away'**
  String get funcSubdominantKid;

  /// No description provided for @funcDominantKid.
  ///
  /// In en, this message translates to:
  /// **'Tension'**
  String get funcDominantKid;

  /// No description provided for @analysisHarmonyHeading.
  ///
  /// In en, this message translates to:
  /// **'Harmony'**
  String get analysisHarmonyHeading;

  /// No description provided for @analyzeAction.
  ///
  /// In en, this message translates to:
  /// **'Analyse the harmony'**
  String get analyzeAction;

  /// No description provided for @inspectMode.
  ///
  /// In en, this message translates to:
  /// **'Inspect (tap a note)'**
  String get inspectMode;

  /// No description provided for @analysisFormLabel.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get analysisFormLabel;

  /// No description provided for @analysisCircleOfFifths.
  ///
  /// In en, this message translates to:
  /// **'Circle of fifths'**
  String get analysisCircleOfFifths;

  /// No description provided for @analysisTension.
  ///
  /// In en, this message translates to:
  /// **'Tension'**
  String get analysisTension;

  /// No description provided for @analysisVoiceLeading.
  ///
  /// In en, this message translates to:
  /// **'Voice leading'**
  String get analysisVoiceLeading;

  /// No description provided for @analysisVoiceLeadingClean.
  ///
  /// In en, this message translates to:
  /// **'No parallel 5ths or 8ves ✓'**
  String get analysisVoiceLeadingClean;

  /// No description provided for @analysisParallelFifths.
  ///
  /// In en, this message translates to:
  /// **'Parallel fifths'**
  String get analysisParallelFifths;

  /// No description provided for @analysisParallelOctaves.
  ///
  /// In en, this message translates to:
  /// **'Parallel octaves'**
  String get analysisParallelOctaves;

  /// No description provided for @analysisNonChordTones.
  ///
  /// In en, this message translates to:
  /// **'Non-chord tones'**
  String get analysisNonChordTones;

  /// No description provided for @cadenceAuthentic.
  ///
  /// In en, this message translates to:
  /// **'perfect cadence'**
  String get cadenceAuthentic;

  /// No description provided for @cadenceHalf.
  ///
  /// In en, this message translates to:
  /// **'half cadence'**
  String get cadenceHalf;

  /// No description provided for @cadencePlagal.
  ///
  /// In en, this message translates to:
  /// **'plagal cadence'**
  String get cadencePlagal;

  /// No description provided for @cadenceDeceptive.
  ///
  /// In en, this message translates to:
  /// **'deceptive cadence'**
  String get cadenceDeceptive;

  /// No description provided for @analysisDepthKids.
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get analysisDepthKids;

  /// No description provided for @analysisDepthLearner.
  ///
  /// In en, this message translates to:
  /// **'Learner'**
  String get analysisDepthLearner;

  /// No description provided for @analysisDepthExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get analysisDepthExpert;

  /// No description provided for @harmonyExampleAuthentic.
  ///
  /// In en, this message translates to:
  /// **'Home → away → tension → home (I–IV–V–I)'**
  String get harmonyExampleAuthentic;

  /// No description provided for @harmonyExampleAuthenticCaption.
  ///
  /// In en, this message translates to:
  /// **'The story behind most music: the tonic (I) is home, the subdominant (IV) steps away, the dominant (V) builds tension, and I brings you home again.'**
  String get harmonyExampleAuthenticCaption;

  /// No description provided for @harmonyExampleTwoFive.
  ///
  /// In en, this message translates to:
  /// **'ii – V – I'**
  String get harmonyExampleTwoFive;

  /// No description provided for @harmonyExampleTwoFiveCaption.
  ///
  /// In en, this message translates to:
  /// **'The most common way to arrive home: a subdominant (ii) sets up the dominant (V), which pulls strongly into the tonic (I).'**
  String get harmonyExampleTwoFiveCaption;

  /// No description provided for @harmonyExamplePerfect.
  ///
  /// In en, this message translates to:
  /// **'Perfect cadence (… V → I)'**
  String get harmonyExamplePerfect;

  /// No description provided for @harmonyExamplePerfectCaption.
  ///
  /// In en, this message translates to:
  /// **'Ending on the tonic after the dominant sounds finished and settled — a full stop. Listen how the last chord comes to rest.'**
  String get harmonyExamplePerfectCaption;

  /// No description provided for @harmonyExampleHalf.
  ///
  /// In en, this message translates to:
  /// **'Half cadence (… → V)'**
  String get harmonyExampleHalf;

  /// No description provided for @harmonyExampleHalfCaption.
  ///
  /// In en, this message translates to:
  /// **'Stopping on the dominant instead sounds unfinished, like a question left hanging — the music still wants to go home.'**
  String get harmonyExampleHalfCaption;

  /// No description provided for @cadenceMarkPerfect.
  ///
  /// In en, this message translates to:
  /// **'comes to rest'**
  String get cadenceMarkPerfect;

  /// No description provided for @cadenceMarkHalf.
  ///
  /// In en, this message translates to:
  /// **'left open'**
  String get cadenceMarkHalf;

  /// No description provided for @gameAnalysisView.
  ///
  /// In en, this message translates to:
  /// **'See the Music'**
  String get gameAnalysisView;

  /// No description provided for @gameAnalysisViewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Watch a piece\'s form and harmony'**
  String get gameAnalysisViewSubtitle;

  /// No description provided for @analysisHubTitle.
  ///
  /// In en, this message translates to:
  /// **'See the Music'**
  String get analysisHubTitle;

  /// No description provided for @analysisHubIntro.
  ///
  /// In en, this message translates to:
  /// **'Music has shapes you can see. Watch a piece\'s form as coloured sections, and a chord progression coloured by its job — then tap to hear each part.'**
  String get analysisHubIntro;

  /// No description provided for @analysisHubForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get analysisHubForm;

  /// No description provided for @analysisHubHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony & function'**
  String get analysisHubHarmony;

  /// No description provided for @analysisHubComputed.
  ///
  /// In en, this message translates to:
  /// **'Read from the notes (auto-analysis)'**
  String get analysisHubComputed;

  /// No description provided for @formExampleTernary.
  ///
  /// In en, this message translates to:
  /// **'Ternary form (A–B–A)'**
  String get formExampleTernary;

  /// No description provided for @formExampleTernaryCaption.
  ///
  /// In en, this message translates to:
  /// **'A tune, a different middle tune, then the first tune again. Two of the three parts are the same — so A and A share a colour.'**
  String get formExampleTernaryCaption;

  /// No description provided for @formExampleRondo.
  ///
  /// In en, this message translates to:
  /// **'Rondo (A–B–A–C–A)'**
  String get formExampleRondo;

  /// No description provided for @formExampleRondoCaption.
  ///
  /// In en, this message translates to:
  /// **'One tune keeps coming back (A), with a new tune in between each time (B, then C). Like a chorus you return to again and again.'**
  String get formExampleRondoCaption;

  /// No description provided for @formExampleVerseChorus.
  ///
  /// In en, this message translates to:
  /// **'Verse and chorus (A–B–A–B)'**
  String get formExampleVerseChorus;

  /// No description provided for @formExampleVerseChorusCaption.
  ///
  /// In en, this message translates to:
  /// **'A is the verse (the words change), B is the chorus (it repeats the same). Most pop songs swap between them.'**
  String get formExampleVerseChorusCaption;

  /// No description provided for @formExampleAaba.
  ///
  /// In en, this message translates to:
  /// **'Song form (A–A–B–A)'**
  String get formExampleAaba;

  /// No description provided for @formExampleAabaCaption.
  ///
  /// In en, this message translates to:
  /// **'The main tune twice (A, A), then a contrasting middle (B, the “bridge”), then the main tune once more. A very common shape for songs.'**
  String get formExampleAabaCaption;

  /// No description provided for @proseIntervals.
  ///
  /// In en, this message translates to:
  /// **'An interval is the distance between two notes — how big the jump is. Small jumps (a 2nd, a 3rd) sound smooth and close; big jumps (a 6th, an octave) sound wide and open. You can learn each one by the start of a song you know: a falling minor 3rd is the “cuck-oo” call.'**
  String get proseIntervals;

  /// No description provided for @proseTriads.
  ///
  /// In en, this message translates to:
  /// **'A triad is a three-note chord built by stacking two thirds — a root, the note two steps up, and two steps up again. Major triads sound bright and cheerful; minor triads sound softer and sadder. Almost all the chords you meet start life as a triad.'**
  String get proseTriads;

  /// No description provided for @proseKeySignatures.
  ///
  /// In en, this message translates to:
  /// **'The sharps or flats at the very start of a line are the key signature: they tell you which notes stay raised or lowered for the whole piece, so you don’t have to write an accidental every time. Count them to name the key.'**
  String get proseKeySignatures;

  /// No description provided for @proseEnharmonics.
  ///
  /// In en, this message translates to:
  /// **'One sound can have two names. F♯ and G♭ are the exact same key on a piano, just spelled differently depending on the key you’re in. Notes like these are called enharmonic — same pitch, two spellings (in German: Fis and Ges).'**
  String get proseEnharmonics;

  /// No description provided for @proseCircleOfFifths.
  ///
  /// In en, this message translates to:
  /// **'Jump up a fifth each time — C, G, D, A… — and you travel around a circle that passes through every key and comes back home. Each step adds one sharp (going one way) or one flat (going the other), which is why it’s the mapmaker of key signatures.'**
  String get proseCircleOfFifths;

  /// No description provided for @proseMinorScales.
  ///
  /// In en, this message translates to:
  /// **'Minor scales sound darker than major. Natural minor uses the plain notes of its key; harmonic minor raises the 7th step so the scale leans strongly back to its home note. That one raised note gives harmonic minor its exotic, pulling sound.'**
  String get proseMinorScales;

  /// No description provided for @proseSeventhChords.
  ///
  /// In en, this message translates to:
  /// **'Add one more third on top of a triad and you get a seventh chord — four notes instead of three. The extra note sounds restless and wants to move on, which is why a dominant seventh (V7) pulls so strongly back to the home chord.'**
  String get proseSeventhChords;

  /// No description provided for @proseCadences.
  ///
  /// In en, this message translates to:
  /// **'A cadence is how a musical phrase ends — its punctuation. A perfect cadence (V→I) sounds like a full stop, finished and settled. A half cadence stops on the dominant and sounds like a question, still hanging, waiting for more.'**
  String get proseCadences;

  /// No description provided for @proseHarmonicFunction.
  ///
  /// In en, this message translates to:
  /// **'Chords have jobs. The tonic (I) is home — settled and at rest. The dominant (V) is tension that wants to pull back home. The subdominant (IV) is the step that moves away from home before the dominant pulls you back. Home → away → tension → home is the story behind most music.'**
  String get proseHarmonicFunction;

  /// No description provided for @proseRomanNumerals.
  ///
  /// In en, this message translates to:
  /// **'Roman numerals name a chord by its step in the scale, not its letter — so the same numbers work in every key. CAPITALS mean a major chord (I, IV, V), small letters mean minor (ii, iii, vi). Now “V–I” describes an ending in any key at once.'**
  String get proseRomanNumerals;

  /// No description provided for @proseModulation.
  ///
  /// In en, this message translates to:
  /// **'Modulation is when a piece changes key partway through — it lifts to a new home note and stays there for a while. It often brightens or freshens the music, like opening a window into a new room, before it may find its way back.'**
  String get proseModulation;

  /// No description provided for @proseModes.
  ///
  /// In en, this message translates to:
  /// **'Modes are scales that start on different steps, each with its own flavour. Major (Ionian) is bright, natural minor (Aeolian) is dark, and Dorian is minor with a raised 6th — minor, but with a hopeful twist. Change one note and the whole colour of the tune changes.'**
  String get proseModes;

  /// No description provided for @proseSyncopation.
  ///
  /// In en, this message translates to:
  /// **'Normally the strong beats land on the count — 1, 2, 3, 4. Syncopation puts the accent off the beat instead, in the gaps between counts. That push-and-pull is what makes music feel like it swings or dances instead of marching.'**
  String get proseSyncopation;

  /// No description provided for @proseTriplets.
  ///
  /// In en, this message translates to:
  /// **'A triplet squeezes three even notes into the space where you’d normally play two. Instead of “ta-ta”, you count “ta-ta-ta” in the same time. It’s a triple feel dropped into a duple beat — a gentle lilt.'**
  String get proseTriplets;

  /// No description provided for @proseSongForm.
  ///
  /// In en, this message translates to:
  /// **'Songs are built from sections that repeat and contrast. A verse tells the story with changing words; a chorus comes back the same each time as the memorable hook. Labelling the parts with letters (A, B…) shows the shape at a glance.'**
  String get proseSongForm;

  /// No description provided for @proseMusicalForm.
  ///
  /// In en, this message translates to:
  /// **'Form is the overall plan of a piece — how its sections are arranged. When a tune returns it keeps its letter; a new tune gets a new one. A–B–A (ternary) and A–B–A–C–A (rondo) are two of the oldest, clearest shapes. Seeing the letters makes a long piece easy to follow.'**
  String get proseMusicalForm;

  /// No description provided for @proseTransposingInstruments.
  ///
  /// In en, this message translates to:
  /// **'Some instruments sound a different note from the one they read. A B♭ clarinet playing a written C sounds a B♭. So the same tune is written differently for different instruments, so that it sounds at the right pitch — that’s transposition.'**
  String get proseTransposingInstruments;

  /// No description provided for @prosePulse.
  ///
  /// In en, this message translates to:
  /// **'Every piece has a heartbeat — a steady pulse you can clap or march to. It doesn’t speed up or slow down; it’s the ticking clock the rest of the music dances on top of.'**
  String get prosePulse;

  /// No description provided for @proseHighLow.
  ///
  /// In en, this message translates to:
  /// **'Some sounds are high and bright like a bird; others are low and deep like a big drum. Hearing which is higher is the very first step to reading notes — high notes sit high on the staff, low ones sit low.'**
  String get proseHighLow;

  /// No description provided for @proseMelodyDirection.
  ///
  /// In en, this message translates to:
  /// **'A tune can climb up, step down, or stay level — that shape is its contour. Following whether the melody rises or falls is how your ear traces a tune, long before you can name the notes.'**
  String get proseMelodyDirection;

  /// No description provided for @proseSameDifferent.
  ///
  /// In en, this message translates to:
  /// **'Two sounds can be exactly the same, or different. Noticing “that’s the same note again” or “that one changed” trains the careful listening every other music skill is built on.'**
  String get proseSameDifferent;

  /// No description provided for @proseLoudSoft.
  ///
  /// In en, this message translates to:
  /// **'Music can whisper or shout. Loud and soft (in Italian, forte and piano) are among a composer’s strongest tools — the very same tune feels gentle when soft and exciting when loud.'**
  String get proseLoudSoft;

  /// No description provided for @proseFastSlow.
  ///
  /// In en, this message translates to:
  /// **'How quickly the beats come is the tempo. A slow tempo feels calm or sad; a fast one feels busy or happy. Same notes, different speed, a completely different mood.'**
  String get proseFastSlow;

  /// No description provided for @proseLongShort.
  ///
  /// In en, this message translates to:
  /// **'Some notes are held for a long time, others flick by quickly. These note lengths (durations) are the raw material of rhythm — patterns of long and short sounds.'**
  String get proseLongShort;

  /// No description provided for @proseCountSounds.
  ///
  /// In en, this message translates to:
  /// **'Listening carefully enough to count how many notes you heard — two, three, four — sharpens your musical attention. If you can count them, you can start to remember and repeat them.'**
  String get proseCountSounds;

  /// No description provided for @proseAuralMemory.
  ///
  /// In en, this message translates to:
  /// **'Music lives in your memory. Hearing a short pattern and echoing it back — clapping or singing — builds the aural memory a musician uses every time they learn a tune by ear.'**
  String get proseAuralMemory;

  /// No description provided for @proseLearnSongs.
  ///
  /// In en, this message translates to:
  /// **'The best way into music is real songs you can sing. Learning and recognising familiar melodies gives every abstract idea — beat, pitch, form — a tune you already know to hang it on.'**
  String get proseLearnSongs;

  /// No description provided for @proseTrebleStaff.
  ///
  /// In en, this message translates to:
  /// **'The treble staff is five lines and four spaces where the higher notes live. Each line and space is a letter, and once you know them you can read the melody of most songs.'**
  String get proseTrebleStaff;

  /// No description provided for @proseLedgerMiddleC.
  ///
  /// In en, this message translates to:
  /// **'When a note is too high or low for the staff, we give it its own little ledger line. Middle C sits on one just below the treble staff — the doorway between the high and low staves.'**
  String get proseLedgerMiddleC;

  /// No description provided for @proseNoteValues.
  ///
  /// In en, this message translates to:
  /// **'A note’s shape tells you how long to hold it: a whole note lasts longest, then half, quarter and eighth notes, each half as long as the one before. This is how rhythm gets written down.'**
  String get proseNoteValues;

  /// No description provided for @proseRests.
  ///
  /// In en, this message translates to:
  /// **'Silence is part of music too. A rest is a written pause — every note value has a matching rest of the same length, so the music breathes and the gaps are as exact as the notes.'**
  String get proseRests;

  /// No description provided for @proseDottedNotes.
  ///
  /// In en, this message translates to:
  /// **'A little dot after a note makes it longer — it adds half the note’s value again. A dotted half note lasts three beats instead of two, because half of two is one, and two plus one is three.'**
  String get proseDottedNotes;

  /// No description provided for @proseBeatsPerBar.
  ///
  /// In en, this message translates to:
  /// **'Music is packed into equal boxes called bars (or measures). The beats inside each bar add up to the same total every time, so the pulse stays organised and easy to count.'**
  String get proseBeatsPerBar;

  /// No description provided for @proseTimeSignature.
  ///
  /// In en, this message translates to:
  /// **'The two numbers at the start tell you how the bars are counted: the top is how many beats per bar, the bottom which note gets one beat. 4/4 means four quarter-note beats in every bar.'**
  String get proseTimeSignature;

  /// No description provided for @proseStrongWeakBeat.
  ///
  /// In en, this message translates to:
  /// **'Within each bar some beats feel stronger than others — beat one is the strongest. That pattern of strong and weak beats is what makes a waltz feel different from a march.'**
  String get proseStrongWeakBeat;

  /// No description provided for @proseDynamicsMarks.
  ///
  /// In en, this message translates to:
  /// **'Composers write how loud to play with letters: p for piano (soft), f for forte (loud), and gentler steps in between (mp, mf). These dynamic marks shape the feeling of the music.'**
  String get proseDynamicsMarks;

  /// No description provided for @proseTempoTerms.
  ///
  /// In en, this message translates to:
  /// **'Speed has names, mostly Italian: Largo is very slow, Adagio slow, Andante a walking pace, Allegro quick, Presto very fast. One word at the top sets the whole mood.'**
  String get proseTempoTerms;

  /// No description provided for @proseRhythmEcho.
  ///
  /// In en, this message translates to:
  /// **'Hear a rhythm, then clap or tap it straight back. This call-and-response is how rhythm gets into your body — you feel the pattern of long and short before you ever read it.'**
  String get proseRhythmEcho;

  /// No description provided for @proseStepsSkips.
  ///
  /// In en, this message translates to:
  /// **'From one note to the next you can step (to the very next letter) or skip (jumping over one or more). Melodies are mostly gentle steps with the occasional skip for surprise.'**
  String get proseStepsSkips;

  /// No description provided for @proseCMajorScale.
  ///
  /// In en, this message translates to:
  /// **'The C major scale is the white keys from C to C — the plainest, brightest ladder of notes, with no sharps or flats. It’s the home base from which every other scale is measured.'**
  String get proseCMajorScale;

  /// No description provided for @proseMajorMinorEar.
  ///
  /// In en, this message translates to:
  /// **'The same notes can feel happy or sad depending on which few are lowered. Major sounds bright and cheerful, minor darker and more serious — your ear can learn to tell them apart in an instant.'**
  String get proseMajorMinorEar;

  /// No description provided for @proseReadingFluency.
  ///
  /// In en, this message translates to:
  /// **'Reading music, like reading words, gets faster with practice until you don’t have to work each note out. Fluent reading in both clefs is what lets you play a new piece almost at sight.'**
  String get proseReadingFluency;

  /// No description provided for @proseSingWhatYouHear.
  ///
  /// In en, this message translates to:
  /// **'Singing back a note or a short tune connects your ear to your voice. If you can sing what you hear, you truly understand the pitch — it’s the heart of ear training.'**
  String get proseSingWhatYouHear;

  /// No description provided for @prosePlayKeyboard.
  ///
  /// In en, this message translates to:
  /// **'On a keyboard the notes march left (low) to right (high), with the black keys grouped in twos and threes to guide you. Finding and playing the right keys turns the notes on the page into sound under your fingers.'**
  String get prosePlayKeyboard;

  /// No description provided for @prosePlayCello.
  ///
  /// In en, this message translates to:
  /// **'The cello is played with a bow across four strings, the left-hand fingers pressing to change the pitch. Learning its strings, finger spots and bow strokes (down-bow and up-bow) is the path to a warm, singing tone.'**
  String get prosePlayCello;

  /// No description provided for @prosePlayGuitar.
  ///
  /// In en, this message translates to:
  /// **'The guitar has six strings you press behind frets and strum or pluck. Reading its strings and simple tab, and strumming in time, gets you playing chords and tunes surprisingly quickly.'**
  String get prosePlayGuitar;

  /// No description provided for @prosePlayPercussion.
  ///
  /// In en, this message translates to:
  /// **'Percussion is rhythm you can hit. Reading and playing a drum pattern — knowing which sound falls on which beat — is pure rhythm, the backbone that keeps a whole band together.'**
  String get prosePlayPercussion;

  /// No description provided for @proseCompose.
  ///
  /// In en, this message translates to:
  /// **'Making up your own melody is where all the rules become play. Choosing a few notes, arranging them into a shape you like, and hearing it back is composing — the most fun way to learn how music works.'**
  String get proseCompose;

  /// No description provided for @proseBassClef.
  ///
  /// In en, this message translates to:
  /// **'The bass clef reads the lower notes — the left hand on a piano, the cello, the bass. Its lines and spaces spell different letters from the treble clef, so learning it opens up the whole low half of music.'**
  String get proseBassClef;

  /// No description provided for @proseGrandStaff.
  ///
  /// In en, this message translates to:
  /// **'Join the treble and bass staves with a brace and you get the grand staff — two staves read at once, one per hand. Middle C sits in the gap between them, shared by both.'**
  String get proseGrandStaff;

  /// No description provided for @proseClefSigns.
  ///
  /// In en, this message translates to:
  /// **'A clef is the sign at the start that fixes which lines mean which notes. The treble (G) clef curls around the G line; the bass (F) clef’s two dots hug the F line. Same staff, different clef, different notes.'**
  String get proseClefSigns;

  /// No description provided for @proseAccidentals.
  ///
  /// In en, this message translates to:
  /// **'A sharp (♯) raises a note by a half step, a flat (♭) lowers it, and a natural (♮) cancels either. These accidentals are how we reach the black keys and the notes between the plain letters.'**
  String get proseAccidentals;

  /// No description provided for @proseWholeHalfStep.
  ///
  /// In en, this message translates to:
  /// **'The smallest step on a keyboard is a half step (right to the very next key). Two of them make a whole step. Scales are just particular ladders of whole and half steps — the pattern is what makes them sound the way they do.'**
  String get proseWholeHalfStep;

  /// No description provided for @proseMajorScales.
  ///
  /// In en, this message translates to:
  /// **'Every major scale follows the same recipe of whole and half steps, starting from any note. Get the pattern right and C major, G major or any other all share that same bright, familiar sound.'**
  String get proseMajorScales;

  /// No description provided for @proseTiesSlurs.
  ///
  /// In en, this message translates to:
  /// **'A curved line can mean two things. A tie joins two of the SAME note into one longer sound; a slur over DIFFERENT notes means play them smoothly, joined together. Same curve, opposite jobs.'**
  String get proseTiesSlurs;

  /// No description provided for @proseArticulation.
  ///
  /// In en, this message translates to:
  /// **'Articulation is how a note is played — short and detached (staccato, a dot above the note) or leaned on hard (an accent). It’s the difference between speaking each word crisply or smoothly.'**
  String get proseArticulation;

  /// No description provided for @proseBeams.
  ///
  /// In en, this message translates to:
  /// **'Short notes can wear separate flags or be joined by a thick beam. Beaming groups the notes within a beat, so a bar of quick notes is far easier to read at a glance than a row of loose flags.'**
  String get proseBeams;

  /// No description provided for @proseAnacrusis.
  ///
  /// In en, this message translates to:
  /// **'Not every tune starts on beat one. An upbeat (anacrusis) is a note or two of pickup before the first full bar — think of the “Hap-” before “Happy Birthday”. The music leans in before it lands.'**
  String get proseAnacrusis;

  /// No description provided for @proseCompoundMeter.
  ///
  /// In en, this message translates to:
  /// **'In compound metre, like 6/8, the beat splits into threes instead of twos, giving a rolling, lilting feel. You count it in two big beats of three — one-and-a, two-and-a — like a boat on gentle waves.'**
  String get proseCompoundMeter;

  /// No description provided for @proseArrangeLoops.
  ///
  /// In en, this message translates to:
  /// **'You don’t have to write every note to make music. Layering and arranging ready-made loops — a drum groove, a bass line, a chord pad — teaches how parts fit together into a full, balanced track.'**
  String get proseArrangeLoops;

  /// No description provided for @proseChordQualities.
  ///
  /// In en, this message translates to:
  /// **'Beyond major and minor, triads come in two more flavours: diminished (both thirds small, tense and unstable) and augmented (both thirds wide, strange and dreamy). The quality is set by the exact sizes of the thirds stacked inside.'**
  String get proseChordQualities;

  /// No description provided for @proseChordSymbols.
  ///
  /// In en, this message translates to:
  /// **'Lead sheets name chords with short symbols above the tune — C, Am, G7, Dm. Learn to read them and you can play the harmony of a whole song from a single line of chords, the way a band does.'**
  String get proseChordSymbols;

  /// No description provided for @proseMelodicDictation.
  ///
  /// In en, this message translates to:
  /// **'Hearing a short melody and writing it down is dictation — the ultimate test of the ear. It ties together pitch, rhythm and memory: you decode the tune the way you’d spell a word you just heard.'**
  String get proseMelodicDictation;

  /// No description provided for @prosePhrasingQa.
  ///
  /// In en, this message translates to:
  /// **'Melodies often come in pairs, like a conversation. The first phrase asks a question and hangs unresolved; the second answers it and comes to rest. Hearing that question-and-answer shape is how you feel where a tune is going.'**
  String get prosePhrasingQa;

  /// No description provided for @proseInversions.
  ///
  /// In en, this message translates to:
  /// **'A chord’s notes can be stacked in different orders. When a note other than the root sits at the bottom, the chord is inverted — same chord, different flavour and a smoother path from one chord to the next.'**
  String get proseInversions;

  /// No description provided for @proseTenorClef.
  ///
  /// In en, this message translates to:
  /// **'The tenor clef is a C-clef that points at middle C partway up the staff. It’s used for the higher notes of instruments like the cello and bassoon, so they don’t need a forest of ledger lines above the bass staff.'**
  String get proseTenorClef;

  /// No description provided for @proseSatbVoices.
  ///
  /// In en, this message translates to:
  /// **'Choral music is written in four voices — Soprano, Alto, Tenor and Bass, from highest to lowest. Reading all four at once, each with its own line, is how you follow a hymn or a chorale.'**
  String get proseSatbVoices;

  /// No description provided for @proseScoreReading.
  ///
  /// In en, this message translates to:
  /// **'A full score stacks every instrument’s part on the page at once. Following it — keeping your place across several staves as the music moves — is the skill a conductor uses to hear the whole ensemble from paper.'**
  String get proseScoreReading;

  /// No description provided for @proseOrnaments.
  ///
  /// In en, this message translates to:
  /// **'Ornaments are little decorations added to a note — a trill (rapidly alternating with the note above), a mordent (a quick flick) or a turn (a curl around the note). They add sparkle without changing the tune underneath.'**
  String get proseOrnaments;

  /// No description provided for @proseInstrumentFamilies.
  ///
  /// In en, this message translates to:
  /// **'The orchestra sorts its instruments into families by how they make sound: strings (bowed or plucked), woodwind, brass, percussion and keyboards. Knowing the families helps you pick out who’s playing what when you listen.'**
  String get proseInstrumentFamilies;

  /// No description provided for @proseVoiceLeading.
  ///
  /// In en, this message translates to:
  /// **'Voice leading is how each note of a chord steps to the next — smoothly, with every voice moving as little as it can, so the parts sound like separate singing lines. The classic rule is to avoid parallel fifths and octaves: when two voices leap the same distance in the same direction, they stop sounding independent and blur into one. Spotting and smoothing those moves is what makes four parts feel alive.'**
  String get proseVoiceLeading;

  /// No description provided for @gameInstrumentFamily.
  ///
  /// In en, this message translates to:
  /// **'Which Family?'**
  String get gameInstrumentFamily;

  /// No description provided for @gameInstrumentFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sort an instrument into its family: strings, woodwind, brass, percussion or keyboard.'**
  String get gameInstrumentFamilySubtitle;

  /// No description provided for @instrumentFamilyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which family does it belong to?'**
  String get instrumentFamilyPrompt;

  /// No description provided for @familyStrings.
  ///
  /// In en, this message translates to:
  /// **'Strings'**
  String get familyStrings;

  /// No description provided for @familyWoodwind.
  ///
  /// In en, this message translates to:
  /// **'Woodwind'**
  String get familyWoodwind;

  /// No description provided for @familyBrass.
  ///
  /// In en, this message translates to:
  /// **'Brass'**
  String get familyBrass;

  /// No description provided for @familyPercussion.
  ///
  /// In en, this message translates to:
  /// **'Percussion'**
  String get familyPercussion;

  /// No description provided for @familyKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get familyKeyboard;

  /// No description provided for @instrViolin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get instrViolin;

  /// No description provided for @instrCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get instrCello;

  /// No description provided for @instrGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get instrGuitar;

  /// No description provided for @instrHarp.
  ///
  /// In en, this message translates to:
  /// **'Harp'**
  String get instrHarp;

  /// No description provided for @instrFlute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get instrFlute;

  /// No description provided for @instrClarinet.
  ///
  /// In en, this message translates to:
  /// **'Clarinet'**
  String get instrClarinet;

  /// No description provided for @instrOboe.
  ///
  /// In en, this message translates to:
  /// **'Oboe'**
  String get instrOboe;

  /// No description provided for @instrSaxophone.
  ///
  /// In en, this message translates to:
  /// **'Saxophone'**
  String get instrSaxophone;

  /// No description provided for @instrRecorder.
  ///
  /// In en, this message translates to:
  /// **'Recorder'**
  String get instrRecorder;

  /// No description provided for @instrTrumpet.
  ///
  /// In en, this message translates to:
  /// **'Trumpet'**
  String get instrTrumpet;

  /// No description provided for @instrTrombone.
  ///
  /// In en, this message translates to:
  /// **'Trombone'**
  String get instrTrombone;

  /// No description provided for @instrHorn.
  ///
  /// In en, this message translates to:
  /// **'French horn'**
  String get instrHorn;

  /// No description provided for @instrTuba.
  ///
  /// In en, this message translates to:
  /// **'Tuba'**
  String get instrTuba;

  /// No description provided for @instrDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get instrDrums;

  /// No description provided for @instrXylophone.
  ///
  /// In en, this message translates to:
  /// **'Xylophone'**
  String get instrXylophone;

  /// No description provided for @instrTimpani.
  ///
  /// In en, this message translates to:
  /// **'Timpani'**
  String get instrTimpani;

  /// No description provided for @instrTriangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get instrTriangle;

  /// No description provided for @instrPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get instrPiano;

  /// No description provided for @instrOrgan.
  ///
  /// In en, this message translates to:
  /// **'Organ'**
  String get instrOrgan;

  /// No description provided for @primerFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Instrument families'**
  String get primerFamilyTitle;

  /// No description provided for @primerFamilyStrings.
  ///
  /// In en, this message translates to:
  /// **'Strings sing when you bow or pluck them: the violin, cello, guitar and harp.'**
  String get primerFamilyStrings;

  /// No description provided for @primerFamilyWinds.
  ///
  /// In en, this message translates to:
  /// **'Winds need your breath. Woodwinds like the flute, clarinet and saxophone; brass like the trumpet, trombone and tuba.'**
  String get primerFamilyWinds;

  /// No description provided for @primerFamilyPercKeys.
  ///
  /// In en, this message translates to:
  /// **'Percussion is struck — drums, xylophone and triangle. Keyboards like the piano and organ play many notes at once.'**
  String get primerFamilyPercKeys;

  /// No description provided for @conceptPulse.
  ///
  /// In en, this message translates to:
  /// **'A steady beat (pulse)'**
  String get conceptPulse;

  /// No description provided for @conceptHighLow.
  ///
  /// In en, this message translates to:
  /// **'Higher and lower sounds'**
  String get conceptHighLow;

  /// No description provided for @conceptMelodyDirection.
  ///
  /// In en, this message translates to:
  /// **'A tune that climbs or falls'**
  String get conceptMelodyDirection;

  /// No description provided for @conceptSameDifferent.
  ///
  /// In en, this message translates to:
  /// **'Same sound or different'**
  String get conceptSameDifferent;

  /// No description provided for @conceptLoudSoft.
  ///
  /// In en, this message translates to:
  /// **'Loud and soft'**
  String get conceptLoudSoft;

  /// No description provided for @conceptFastSlow.
  ///
  /// In en, this message translates to:
  /// **'Fast and slow'**
  String get conceptFastSlow;

  /// No description provided for @conceptLongShort.
  ///
  /// In en, this message translates to:
  /// **'Long and short notes'**
  String get conceptLongShort;

  /// No description provided for @conceptCountSounds.
  ///
  /// In en, this message translates to:
  /// **'Counting the notes you hear'**
  String get conceptCountSounds;

  /// No description provided for @conceptTrebleStaff.
  ///
  /// In en, this message translates to:
  /// **'Notes on the treble staff'**
  String get conceptTrebleStaff;

  /// No description provided for @conceptLedgerMiddleC.
  ///
  /// In en, this message translates to:
  /// **'Ledger lines and middle C'**
  String get conceptLedgerMiddleC;

  /// No description provided for @conceptNoteValues.
  ///
  /// In en, this message translates to:
  /// **'Whole, half, quarter, eighth notes'**
  String get conceptNoteValues;

  /// No description provided for @conceptRests.
  ///
  /// In en, this message translates to:
  /// **'Rests are silence'**
  String get conceptRests;

  /// No description provided for @conceptDottedNotes.
  ///
  /// In en, this message translates to:
  /// **'The dot adds half again'**
  String get conceptDottedNotes;

  /// No description provided for @conceptBeatsPerBar.
  ///
  /// In en, this message translates to:
  /// **'Beats add up to fill a bar'**
  String get conceptBeatsPerBar;

  /// No description provided for @conceptTimeSignature.
  ///
  /// In en, this message translates to:
  /// **'Reading the time signature'**
  String get conceptTimeSignature;

  /// No description provided for @conceptStrongWeakBeat.
  ///
  /// In en, this message translates to:
  /// **'Strong and weak beats'**
  String get conceptStrongWeakBeat;

  /// No description provided for @conceptDynamicsMarks.
  ///
  /// In en, this message translates to:
  /// **'p and f (piano/forte)'**
  String get conceptDynamicsMarks;

  /// No description provided for @conceptTempoTerms.
  ///
  /// In en, this message translates to:
  /// **'Italian tempo words'**
  String get conceptTempoTerms;

  /// No description provided for @conceptRhythmEcho.
  ///
  /// In en, this message translates to:
  /// **'Echo a rhythm you heard'**
  String get conceptRhythmEcho;

  /// No description provided for @conceptStepsSkips.
  ///
  /// In en, this message translates to:
  /// **'Steps and skips'**
  String get conceptStepsSkips;

  /// No description provided for @conceptCMajorScale.
  ///
  /// In en, this message translates to:
  /// **'The C major scale'**
  String get conceptCMajorScale;

  /// No description provided for @conceptMajorMinorEar.
  ///
  /// In en, this message translates to:
  /// **'Major sounds bright, minor darker'**
  String get conceptMajorMinorEar;

  /// No description provided for @conceptSongForm.
  ///
  /// In en, this message translates to:
  /// **'Verse and chorus; repeats'**
  String get conceptSongForm;

  /// No description provided for @conceptBassClef.
  ///
  /// In en, this message translates to:
  /// **'Notes on the bass staff'**
  String get conceptBassClef;

  /// No description provided for @conceptGrandStaff.
  ///
  /// In en, this message translates to:
  /// **'Two staves, two hands'**
  String get conceptGrandStaff;

  /// No description provided for @conceptClefSigns.
  ///
  /// In en, this message translates to:
  /// **'Treble vs bass clef'**
  String get conceptClefSigns;

  /// No description provided for @conceptAccidentals.
  ///
  /// In en, this message translates to:
  /// **'Sharps and flats'**
  String get conceptAccidentals;

  /// No description provided for @conceptEnharmonics.
  ///
  /// In en, this message translates to:
  /// **'One key, two names (F♯ = G♭)'**
  String get conceptEnharmonics;

  /// No description provided for @conceptWholeHalfStep.
  ///
  /// In en, this message translates to:
  /// **'Whole steps and half steps'**
  String get conceptWholeHalfStep;

  /// No description provided for @conceptKeySignatures.
  ///
  /// In en, this message translates to:
  /// **'Key signatures'**
  String get conceptKeySignatures;

  /// No description provided for @conceptMajorScales.
  ///
  /// In en, this message translates to:
  /// **'Building major scales'**
  String get conceptMajorScales;

  /// No description provided for @conceptIntervals.
  ///
  /// In en, this message translates to:
  /// **'Intervals: distance between notes'**
  String get conceptIntervals;

  /// No description provided for @conceptTriads.
  ///
  /// In en, this message translates to:
  /// **'Major and minor triads'**
  String get conceptTriads;

  /// No description provided for @conceptTiesSlurs.
  ///
  /// In en, this message translates to:
  /// **'Ties and slurs'**
  String get conceptTiesSlurs;

  /// No description provided for @conceptArticulation.
  ///
  /// In en, this message translates to:
  /// **'Staccato and accents'**
  String get conceptArticulation;

  /// No description provided for @conceptBeams.
  ///
  /// In en, this message translates to:
  /// **'Beams and flags'**
  String get conceptBeams;

  /// No description provided for @conceptAnacrusis.
  ///
  /// In en, this message translates to:
  /// **'The upbeat (anacrusis)'**
  String get conceptAnacrusis;

  /// No description provided for @conceptCompoundMeter.
  ///
  /// In en, this message translates to:
  /// **'Compound metre (6/8)'**
  String get conceptCompoundMeter;

  /// No description provided for @conceptSyncopation.
  ///
  /// In en, this message translates to:
  /// **'Off-beat accents (syncopation)'**
  String get conceptSyncopation;

  /// No description provided for @conceptTriplets.
  ///
  /// In en, this message translates to:
  /// **'Triplets and tuplets'**
  String get conceptTriplets;

  /// No description provided for @conceptCircleOfFifths.
  ///
  /// In en, this message translates to:
  /// **'The circle of fifths'**
  String get conceptCircleOfFifths;

  /// No description provided for @conceptMinorScales.
  ///
  /// In en, this message translates to:
  /// **'Natural and harmonic minor'**
  String get conceptMinorScales;

  /// No description provided for @conceptChordQualities.
  ///
  /// In en, this message translates to:
  /// **'Diminished and augmented'**
  String get conceptChordQualities;

  /// No description provided for @conceptSeventhChords.
  ///
  /// In en, this message translates to:
  /// **'Seventh chords'**
  String get conceptSeventhChords;

  /// No description provided for @conceptChordSymbols.
  ///
  /// In en, this message translates to:
  /// **'Lead-sheet chord symbols'**
  String get conceptChordSymbols;

  /// No description provided for @conceptCadences.
  ///
  /// In en, this message translates to:
  /// **'How phrases end'**
  String get conceptCadences;

  /// No description provided for @conceptHarmonicFunction.
  ///
  /// In en, this message translates to:
  /// **'Tonic, subdominant, dominant'**
  String get conceptHarmonicFunction;

  /// No description provided for @conceptRomanNumerals.
  ///
  /// In en, this message translates to:
  /// **'Roman numerals'**
  String get conceptRomanNumerals;

  /// No description provided for @conceptMelodicDictation.
  ///
  /// In en, this message translates to:
  /// **'Write down a melody you hear'**
  String get conceptMelodicDictation;

  /// No description provided for @conceptPhrasingQa.
  ///
  /// In en, this message translates to:
  /// **'Question-and-answer phrases'**
  String get conceptPhrasingQa;

  /// No description provided for @conceptMusicalForm.
  ///
  /// In en, this message translates to:
  /// **'Form: ABA, rondo, theme & variations'**
  String get conceptMusicalForm;

  /// No description provided for @conceptModulation.
  ///
  /// In en, this message translates to:
  /// **'Changing key (modulation)'**
  String get conceptModulation;

  /// No description provided for @conceptInversions.
  ///
  /// In en, this message translates to:
  /// **'Chord inversions'**
  String get conceptInversions;

  /// No description provided for @conceptTransposingInstruments.
  ///
  /// In en, this message translates to:
  /// **'Transposing instruments'**
  String get conceptTransposingInstruments;

  /// No description provided for @conceptTenorClef.
  ///
  /// In en, this message translates to:
  /// **'The tenor clef'**
  String get conceptTenorClef;

  /// No description provided for @conceptSatbVoices.
  ///
  /// In en, this message translates to:
  /// **'Reading four-part (SATB) music'**
  String get conceptSatbVoices;

  /// No description provided for @conceptScoreReading.
  ///
  /// In en, this message translates to:
  /// **'Following a multi-staff score'**
  String get conceptScoreReading;

  /// No description provided for @conceptOrnaments.
  ///
  /// In en, this message translates to:
  /// **'Ornaments (trill, mordent, turn)'**
  String get conceptOrnaments;

  /// No description provided for @conceptModes.
  ///
  /// In en, this message translates to:
  /// **'Church modes (Dorian, etc.)'**
  String get conceptModes;

  /// No description provided for @conceptInstrumentFamilies.
  ///
  /// In en, this message translates to:
  /// **'Instrument families / the orchestra'**
  String get conceptInstrumentFamilies;

  /// No description provided for @conceptReadingFluency.
  ///
  /// In en, this message translates to:
  /// **'Reading notes fluently (both clefs)'**
  String get conceptReadingFluency;

  /// No description provided for @conceptAuralMemory.
  ///
  /// In en, this message translates to:
  /// **'Echo and remember what you hear'**
  String get conceptAuralMemory;

  /// No description provided for @conceptSingWhatYouHear.
  ///
  /// In en, this message translates to:
  /// **'Sing back a pitch or interval'**
  String get conceptSingWhatYouHear;

  /// No description provided for @conceptPlayKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Find and play notes on the keyboard'**
  String get conceptPlayKeyboard;

  /// No description provided for @conceptPlayCello.
  ///
  /// In en, this message translates to:
  /// **'Play the cello: strings, fingers, bowing'**
  String get conceptPlayCello;

  /// No description provided for @conceptPlayGuitar.
  ///
  /// In en, this message translates to:
  /// **'Play the guitar: strings, tab, strumming'**
  String get conceptPlayGuitar;

  /// No description provided for @conceptPlayPercussion.
  ///
  /// In en, this message translates to:
  /// **'Read and play a drum rhythm'**
  String get conceptPlayPercussion;

  /// No description provided for @conceptCompose.
  ///
  /// In en, this message translates to:
  /// **'Make up your own melody'**
  String get conceptCompose;

  /// No description provided for @conceptArrangeLoops.
  ///
  /// In en, this message translates to:
  /// **'Layer and arrange loops'**
  String get conceptArrangeLoops;

  /// No description provided for @conceptLearnSongs.
  ///
  /// In en, this message translates to:
  /// **'Learn and recognise real songs'**
  String get conceptLearnSongs;

  /// No description provided for @areaPulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get areaPulse;

  /// No description provided for @areaReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get areaReading;

  /// No description provided for @areaDuration.
  ///
  /// In en, this message translates to:
  /// **'Note values'**
  String get areaDuration;

  /// No description provided for @areaMeter.
  ///
  /// In en, this message translates to:
  /// **'Metre'**
  String get areaMeter;

  /// No description provided for @areaDynamics.
  ///
  /// In en, this message translates to:
  /// **'Dynamics'**
  String get areaDynamics;

  /// No description provided for @areaTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get areaTempo;

  /// No description provided for @areaPitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get areaPitch;

  /// No description provided for @areaScales.
  ///
  /// In en, this message translates to:
  /// **'Scales'**
  String get areaScales;

  /// No description provided for @areaIntervals.
  ///
  /// In en, this message translates to:
  /// **'Intervals'**
  String get areaIntervals;

  /// No description provided for @areaChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get areaChords;

  /// No description provided for @areaHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony'**
  String get areaHarmony;

  /// No description provided for @areaArticulation.
  ///
  /// In en, this message translates to:
  /// **'Articulation'**
  String get areaArticulation;

  /// No description provided for @areaTranspose.
  ///
  /// In en, this message translates to:
  /// **'Transposition'**
  String get areaTranspose;

  /// No description provided for @areaForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get areaForm;

  /// No description provided for @areaTimbre.
  ///
  /// In en, this message translates to:
  /// **'Timbre'**
  String get areaTimbre;

  /// No description provided for @areaTechnique.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get areaTechnique;

  /// No description provided for @areaAural.
  ///
  /// In en, this message translates to:
  /// **'Ear training'**
  String get areaAural;

  /// No description provided for @areaCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get areaCreating;

  /// No description provided for @areaRepertoire.
  ///
  /// In en, this message translates to:
  /// **'Repertoire'**
  String get areaRepertoire;

  /// No description provided for @textbookBandG12.
  ///
  /// In en, this message translates to:
  /// **'Music starts with your body: feel the steady beat, notice high and low, loud and soft, fast and slow. You don’t read notes yet — you listen and move.'**
  String get textbookBandG12;

  /// No description provided for @textbookBandG34.
  ///
  /// In en, this message translates to:
  /// **'Now notes get names and places on the staff. You learn how long each one lasts, how they fill a bar, and how to read a simple tune in C major.'**
  String get textbookBandG34;

  /// No description provided for @textbookBandG56.
  ///
  /// In en, this message translates to:
  /// **'Both hands, both clefs. Sharps and flats give notes new colours; you measure the distance between notes (intervals) and stack them into your first chords.'**
  String get textbookBandG56;

  /// No description provided for @textbookBandG78.
  ///
  /// In en, this message translates to:
  /// **'Music gets richer: minor keys, the circle of fifths, chords with a special 7th, and how phrases come to rest (cadences). You start to hear WHY chords move.'**
  String get textbookBandG78;

  /// No description provided for @textbookBandG910.
  ///
  /// In en, this message translates to:
  /// **'The advanced toolkit: chord inversions, transposing instruments, reading a full score, and the shapes and colours (form, modes) composers use to build whole pieces.'**
  String get textbookBandG910;

  /// No description provided for @textbookGradesG12.
  ///
  /// In en, this message translates to:
  /// **'Level 1'**
  String get textbookGradesG12;

  /// No description provided for @textbookGradesG34.
  ///
  /// In en, this message translates to:
  /// **'Level 2'**
  String get textbookGradesG34;

  /// No description provided for @textbookGradesG56.
  ///
  /// In en, this message translates to:
  /// **'Level 3'**
  String get textbookGradesG56;

  /// No description provided for @textbookGradesG78.
  ///
  /// In en, this message translates to:
  /// **'Level 4'**
  String get textbookGradesG78;

  /// No description provided for @textbookGradesG910.
  ///
  /// In en, this message translates to:
  /// **'Level 5'**
  String get textbookGradesG910;

  /// No description provided for @tutorialReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get tutorialReadAloud;

  /// No description provided for @tutorialAutoRead.
  ///
  /// In en, this message translates to:
  /// **'Read each step aloud'**
  String get tutorialAutoRead;

  /// No description provided for @ttsVoicePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Narration voice'**
  String get ttsVoicePickerTitle;

  /// No description provided for @ttsVoicePickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick an installed device voice'**
  String get ttsVoicePickerSubtitle;

  /// No description provided for @ttsVoicePickerDefault.
  ///
  /// In en, this message translates to:
  /// **'Device default'**
  String get ttsVoicePickerDefault;

  /// No description provided for @voiceModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice models'**
  String get voiceModelsTitle;

  /// No description provided for @voiceModelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download & manage the HD neural voices'**
  String get voiceModelsSubtitle;

  /// No description provided for @voiceModelsCachedLabel.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get voiceModelsCachedLabel;

  /// No description provided for @voiceModelsDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get voiceModelsDownloaded;

  /// No description provided for @voiceModelsNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get voiceModelsNotDownloaded;

  /// No description provided for @voiceModelsDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get voiceModelsDownload;

  /// No description provided for @voiceModelsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get voiceModelsRemove;

  /// No description provided for @ttsVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Narration voice'**
  String get ttsVoiceTitle;

  /// No description provided for @ttsVoiceLessonTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice for lessons'**
  String get ttsVoiceLessonTitle;

  /// No description provided for @ttsVoiceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get ttsVoiceAuto;

  /// No description provided for @ttsVoiceAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The best downloaded natural voice, otherwise the device voice'**
  String get ttsVoiceAutoSubtitle;

  /// No description provided for @ttsVoiceDevice.
  ///
  /// In en, this message translates to:
  /// **'Device voice'**
  String get ttsVoiceDevice;

  /// No description provided for @ttsVoiceDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Built into this device · no download'**
  String get ttsVoiceDeviceSubtitle;

  /// No description provided for @ttsVoiceFollowSettings.
  ///
  /// In en, this message translates to:
  /// **'Same as in Settings'**
  String get ttsVoiceFollowSettings;

  /// No description provided for @ttsVoiceFollowSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Currently: {voice}'**
  String ttsVoiceFollowSettingsSubtitle(String voice);

  /// No description provided for @ttsVoiceNaturalHeader.
  ///
  /// In en, this message translates to:
  /// **'Natural voices — download once, then they work offline'**
  String get ttsVoiceNaturalHeader;

  /// No description provided for @ttsVoiceSyntheticNote.
  ///
  /// In en, this message translates to:
  /// **'Natural voices are computer-generated (AI) voices.'**
  String get ttsVoiceSyntheticNote;

  /// No description provided for @ttsVoiceLangDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get ttsVoiceLangDe;

  /// No description provided for @ttsVoiceLangEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get ttsVoiceLangEn;

  /// No description provided for @ttsVoiceLarge.
  ///
  /// In en, this message translates to:
  /// **'large'**
  String get ttsVoiceLarge;

  /// No description provided for @ttsVoiceDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {reason}'**
  String ttsVoiceDownloadFailed(String reason);

  /// No description provided for @ttsVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Natural voices can\'t run on this device: {reason}'**
  String ttsVoiceUnavailable(String reason);

  /// No description provided for @ttsVoicePreview.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get ttsVoicePreview;

  /// No description provided for @ttsVoicePreviewText.
  ///
  /// In en, this message translates to:
  /// **'Hello! I will read the lessons to you.'**
  String get ttsVoicePreviewText;

  /// No description provided for @ttsVoiceChange.
  ///
  /// In en, this message translates to:
  /// **'Change voice'**
  String get ttsVoiceChange;

  /// No description provided for @ttsFallbackNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Device voice used: {voice} isn\'t downloaded yet.'**
  String ttsFallbackNotDownloaded(String voice);

  /// No description provided for @ttsFallbackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device voice used: {voice} can\'t run on this device.'**
  String ttsFallbackUnavailable(String voice);

  /// No description provided for @ttsFallbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Device voice used: {voice} couldn\'t speak.'**
  String ttsFallbackFailed(String voice);

  /// No description provided for @libraryCreditsVoices.
  ///
  /// In en, this message translates to:
  /// **'Narration voices'**
  String get libraryCreditsVoices;

  /// No description provided for @transcriptionEngineTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcription engine'**
  String get transcriptionEngineTitle;

  /// No description provided for @transcriptionEngineIntro.
  ///
  /// In en, this message translates to:
  /// **'How a recording is turned into notes. Neural engines are more accurate but download a model and run in the app (not the web version). Rhythm, drums and the written notes always run on-device.'**
  String get transcriptionEngineIntro;

  /// No description provided for @transcriptionQualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Model quality'**
  String get transcriptionQualityLabel;

  /// No description provided for @transcriptionQualityFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get transcriptionQualityFast;

  /// No description provided for @transcriptionQualityBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get transcriptionQualityBalanced;

  /// No description provided for @transcriptionQualityAccurate.
  ///
  /// In en, this message translates to:
  /// **'Accurate'**
  String get transcriptionQualityAccurate;

  /// No description provided for @transcriptionAdvancedLabel.
  ///
  /// In en, this message translates to:
  /// **'Advanced — engine per step'**
  String get transcriptionAdvancedLabel;

  /// No description provided for @transcriptionStepF0.
  ///
  /// In en, this message translates to:
  /// **'Melody pitch'**
  String get transcriptionStepF0;

  /// No description provided for @transcriptionStepPoly.
  ///
  /// In en, this message translates to:
  /// **'Chords & piano'**
  String get transcriptionStepPoly;

  /// No description provided for @transcriptionStepSep.
  ///
  /// In en, this message translates to:
  /// **'Split a song'**
  String get transcriptionStepSep;

  /// No description provided for @transcriptionStepChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get transcriptionStepChords;

  /// No description provided for @transcriptionStepTab.
  ///
  /// In en, this message translates to:
  /// **'Recording → guitar tab'**
  String get transcriptionStepTab;

  /// No description provided for @transcriptionBackendAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get transcriptionBackendAuto;

  /// No description provided for @transcriptionBackendDart.
  ///
  /// In en, this message translates to:
  /// **'On-device'**
  String get transcriptionBackendDart;

  /// No description provided for @transcriptionBackendNeural.
  ///
  /// In en, this message translates to:
  /// **'Neural'**
  String get transcriptionBackendNeural;

  /// No description provided for @transcriptionBackendOnnx.
  ///
  /// In en, this message translates to:
  /// **'ONNX'**
  String get transcriptionBackendOnnx;

  /// No description provided for @transcriptionBackendOnnxFfi.
  ///
  /// In en, this message translates to:
  /// **'ONNX (native)'**
  String get transcriptionBackendOnnxFfi;

  /// No description provided for @transcriptionBackendCrispasr.
  ///
  /// In en, this message translates to:
  /// **'GGUF (native)'**
  String get transcriptionBackendCrispasr;

  /// No description provided for @transcriptionF0ViterbiLabel.
  ///
  /// In en, this message translates to:
  /// **'Smooth pitch tracking'**
  String get transcriptionF0ViterbiLabel;

  /// No description provided for @transcriptionF0ViterbiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Steadier notes, no octave jumps — a little slower (neural pitch only)'**
  String get transcriptionF0ViterbiSubtitle;

  /// No description provided for @transcriptionNoteModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Note model (GGUF native)'**
  String get transcriptionNoteModelLabel;

  /// No description provided for @transcriptionNoteModelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used when “Chords & piano” runs on GGUF (native). Downloaded the first time you pick that engine.'**
  String get transcriptionNoteModelSubtitle;

  /// No description provided for @transcriptionNoteModelAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (piano, 77 MB)'**
  String get transcriptionNoteModelAuto;

  /// No description provided for @transcriptionNoteModelBasicPitch.
  ///
  /// In en, this message translates to:
  /// **'Basic Pitch (110 KB)'**
  String get transcriptionNoteModelBasicPitch;

  /// No description provided for @transcriptionNoteModelPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano specialist (77 MB)'**
  String get transcriptionNoteModelPiano;

  /// No description provided for @transcriptionNoteModelMt3.
  ///
  /// In en, this message translates to:
  /// **'MT3 — many instruments (96 MB)'**
  String get transcriptionNoteModelMt3;

  /// No description provided for @trackerNativeCommand.
  ///
  /// In en, this message translates to:
  /// **'Raw native command'**
  String get trackerNativeCommand;

  /// No description provided for @trackerNativeCommandHint.
  ///
  /// In en, this message translates to:
  /// **'The original format command, preserved for same-format export'**
  String get trackerNativeCommandHint;

  /// No description provided for @trackerNativeEffect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get trackerNativeEffect;

  /// No description provided for @trackerNativeParam.
  ///
  /// In en, this message translates to:
  /// **'Param'**
  String get trackerNativeParam;

  /// No description provided for @trackerModuleHeader.
  ///
  /// In en, this message translates to:
  /// **'Module header'**
  String get trackerModuleHeader;

  /// No description provided for @trackerGlobalVolume.
  ///
  /// In en, this message translates to:
  /// **'Global volume'**
  String get trackerGlobalVolume;

  /// No description provided for @trackerInitialSpeed.
  ///
  /// In en, this message translates to:
  /// **'Initial speed'**
  String get trackerInitialSpeed;

  /// No description provided for @openInCannotTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot open in {mode}'**
  String openInCannotTitle(String mode);

  /// No description provided for @openInAudioNotNotes.
  ///
  /// In en, this message translates to:
  /// **'Audio is not notes yet — use Transcribe first.'**
  String get openInAudioNotNotes;

  /// No description provided for @openInLossTitle.
  ///
  /// In en, this message translates to:
  /// **'Open in {mode}?'**
  String openInLossTitle(String mode);

  /// No description provided for @openInLossLost.
  ///
  /// In en, this message translates to:
  /// **'This will not come across:'**
  String get openInLossLost;

  /// No description provided for @openInLossChanged.
  ///
  /// In en, this message translates to:
  /// **'This will change:'**
  String get openInLossChanged;

  /// No description provided for @openInCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get openInCancel;

  /// No description provided for @openInConfirm.
  ///
  /// In en, this message translates to:
  /// **'Open anyway'**
  String get openInConfirm;

  /// No description provided for @openInOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get openInOk;

  /// No description provided for @appModeTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get appModeTracker;

  /// No description provided for @appModeLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop Studio'**
  String get appModeLoop;

  /// No description provided for @appModeScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get appModeScore;

  /// No description provided for @appModeTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get appModeTab;

  /// No description provided for @appModeAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get appModeAudio;

  /// No description provided for @openInTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open in…'**
  String get openInTooltip;

  /// No description provided for @openInCopyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open a copy in…'**
  String get openInCopyTooltip;

  /// No description provided for @openInReplaceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open & replace via…'**
  String get openInReplaceTooltip;

  /// No description provided for @openInEdgeAlreadyHere.
  ///
  /// In en, this message translates to:
  /// **'Already here.'**
  String get openInEdgeAlreadyHere;

  /// No description provided for @openInEdgeToAudio.
  ///
  /// In en, this message translates to:
  /// **'Renders to audio — notes are not editable.'**
  String get openInEdgeToAudio;

  /// No description provided for @openInEdgeFromAudio.
  ///
  /// In en, this message translates to:
  /// **'Needs transcription.'**
  String get openInEdgeFromAudio;

  /// No description provided for @openInEdgeTabTracker.
  ///
  /// In en, this message translates to:
  /// **'Keeps string and fret — one channel per string.'**
  String get openInEdgeTabTracker;

  /// No description provided for @openInEdgeTrackerTab.
  ///
  /// In en, this message translates to:
  /// **'Reads each channel as a string. Bring the side-car for techniques.'**
  String get openInEdgeTrackerTab;

  /// No description provided for @openInEdgeTabScore.
  ///
  /// In en, this message translates to:
  /// **'Keeps pitches AND the string/fret (in the side-car).'**
  String get openInEdgeTabScore;

  /// No description provided for @openInEdgeScoreTab.
  ///
  /// In en, this message translates to:
  /// **'Picks a playable fingering for you.'**
  String get openInEdgeScoreTab;

  /// No description provided for @openInEdgeToLoopGrid.
  ///
  /// In en, this message translates to:
  /// **'Snaps to the eighth-note loop grid.'**
  String get openInEdgeToLoopGrid;

  /// No description provided for @openInEdgeLoopTab.
  ///
  /// In en, this message translates to:
  /// **'Picks a playable fingering; drops velocity.'**
  String get openInEdgeLoopTab;

  /// No description provided for @openInEdgeLoopScore.
  ///
  /// In en, this message translates to:
  /// **'Engraves the loop; drops velocity.'**
  String get openInEdgeLoopScore;

  /// No description provided for @openInEdgeLoopTracker.
  ///
  /// In en, this message translates to:
  /// **'One channel per chord voice; keeps velocity.'**
  String get openInEdgeLoopTracker;

  /// No description provided for @openInEdgeTrackerScore.
  ///
  /// In en, this message translates to:
  /// **'Drops effect commands.'**
  String get openInEdgeTrackerScore;

  /// No description provided for @openInEdgeScoreTracker.
  ///
  /// In en, this message translates to:
  /// **'Quantizes onto the pattern grid.'**
  String get openInEdgeScoreTracker;

  /// No description provided for @openInEdgeTrackerLoop.
  ///
  /// In en, this message translates to:
  /// **'Takes the busiest channel onto the eighth-note grid.'**
  String get openInEdgeTrackerLoop;

  /// No description provided for @reasonEffectColumns.
  ///
  /// In en, this message translates to:
  /// **'effect-column commands and per-cell instruments'**
  String get reasonEffectColumns;

  /// No description provided for @reasonNoChannels.
  ///
  /// In en, this message translates to:
  /// **'this song has no channels'**
  String get reasonNoChannels;

  /// No description provided for @reasonQuantizedPatternGrid.
  ///
  /// In en, this message translates to:
  /// **'notes quantized onto the pattern grid'**
  String get reasonQuantizedPatternGrid;

  /// No description provided for @reasonPartsBeyondFirst.
  ///
  /// In en, this message translates to:
  /// **'parts beyond the first (a tab holds one part)'**
  String get reasonPartsBeyondFirst;

  /// No description provided for @reasonSnappedLoopGrid.
  ///
  /// In en, this message translates to:
  /// **'notes snapped to the eighth-note loop grid'**
  String get reasonSnappedLoopGrid;

  /// No description provided for @reasonVelocityScore.
  ///
  /// In en, this message translates to:
  /// **'per-note velocity (a score carries dynamics marks, not values)'**
  String get reasonVelocityScore;

  /// No description provided for @reasonFingeringChosen.
  ///
  /// In en, this message translates to:
  /// **'fingering chosen for you — a score does not say which string'**
  String get reasonFingeringChosen;

  /// No description provided for @reasonLengthsRounded.
  ///
  /// In en, this message translates to:
  /// **'note lengths rounded to the nearest note value'**
  String get reasonLengthsRounded;

  /// No description provided for @reasonStringFretLoop.
  ///
  /// In en, this message translates to:
  /// **'string and fret choice (a loop track carries pitches)'**
  String get reasonStringFretLoop;

  /// No description provided for @reasonTabNotWholeBars.
  ///
  /// In en, this message translates to:
  /// **'the tab does not fill whole bars — the loop will not be a clean length'**
  String get reasonTabNotWholeBars;

  /// No description provided for @reasonTuningAssumed.
  ///
  /// In en, this message translates to:
  /// **'tuning assumed — the song did not carry one'**
  String get reasonTuningAssumed;

  /// No description provided for @reasonClampedToNut.
  ///
  /// In en, this message translates to:
  /// **'a note below string {string} open was clamped to the nut'**
  String reasonClampedToNut(int string);

  /// No description provided for @reasonOtherChannels.
  ///
  /// In en, this message translates to:
  /// **'the other {count} channels — a loop track is one voice'**
  String reasonOtherChannels(int count);

  /// No description provided for @reasonChordsSpread.
  ///
  /// In en, this message translates to:
  /// **'chords spread across {count} channels — a channel plays one note at a time'**
  String reasonChordsSpread(int count);

  /// No description provided for @reasonFingeringChosenN.
  ///
  /// In en, this message translates to:
  /// **'fingering chosen for the {count} notes without a stored voicing'**
  String reasonFingeringChosenN(int count);

  /// No description provided for @reasonPitchedChannels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{one pitched channel (a beat holds drums only)} other{{count} pitched channels (a beat holds drums only)}}'**
  String reasonPitchedChannels(int count);

  /// No description provided for @reasonChannelMismatch.
  ///
  /// In en, this message translates to:
  /// **'channel count ({count}) does not match the {strings}-string tuning'**
  String reasonChannelMismatch(int count, int strings);

  /// No description provided for @transportPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get transportPlay;

  /// No description provided for @transportPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get transportPause;

  /// No description provided for @transportStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get transportStop;

  /// No description provided for @transportRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get transportRecord;

  /// No description provided for @transportLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get transportLoop;

  /// No description provided for @transportUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get transportUndo;

  /// No description provided for @transportRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get transportRedo;

  /// No description provided for @transportMetronome.
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get transportMetronome;

  /// No description provided for @transportCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in'**
  String get transportCountIn;

  /// No description provided for @transportCountingIn.
  ///
  /// In en, this message translates to:
  /// **'Counting in…'**
  String get transportCountingIn;

  /// No description provided for @transportTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo (BPM)'**
  String get transportTempo;

  /// No description provided for @transportPosition.
  ///
  /// In en, this message translates to:
  /// **'Bar and beat'**
  String get transportPosition;

  /// No description provided for @openInLiveTrack.
  ///
  /// In en, this message translates to:
  /// **'Edits go back to the project track'**
  String get openInLiveTrack;

  /// No description provided for @openInMakesCopy.
  ///
  /// In en, this message translates to:
  /// **'Opens a copy — edits stay there'**
  String get openInMakesCopy;

  /// No description provided for @mixerConsoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Mixer'**
  String get mixerConsoleTitle;

  /// No description provided for @mixerConsoleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tracks yet. Add one from the Tracker or the Tab editor with “Add to project”, and it appears here.'**
  String get mixerConsoleEmpty;

  /// No description provided for @mixerLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get mixerLevel;

  /// No description provided for @mixerPan.
  ///
  /// In en, this message translates to:
  /// **'Pan'**
  String get mixerPan;

  /// No description provided for @mixerFx.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get mixerFx;

  /// No description provided for @mixerFxCount.
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =0{Effects} =1{1 effect} other{{count} effects}}'**
  String mixerFxCount(int count);

  /// No description provided for @mixerFxTitle.
  ///
  /// In en, this message translates to:
  /// **'Effects on {track}'**
  String mixerFxTitle(String track);

  /// No description provided for @mixerAddBus.
  ///
  /// In en, this message translates to:
  /// **'Add effects bus'**
  String get mixerAddBus;

  /// No description provided for @mixerBus.
  ///
  /// In en, this message translates to:
  /// **'Effects bus'**
  String get mixerBus;

  /// No description provided for @mixerRemoveBus.
  ///
  /// In en, this message translates to:
  /// **'Remove bus'**
  String get mixerRemoveBus;

  /// No description provided for @mixerSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get mixerSend;

  /// No description provided for @mixerBusName.
  ///
  /// In en, this message translates to:
  /// **'Bus {n}'**
  String mixerBusName(int n);

  /// No description provided for @mixerSendTo.
  ///
  /// In en, this message translates to:
  /// **'To {bus}'**
  String mixerSendTo(String bus);

  /// No description provided for @mixerMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mixerMute;

  /// No description provided for @mixerSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get mixerSolo;

  /// No description provided for @mixerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play the mix'**
  String get mixerPlay;

  /// No description provided for @mixerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get mixerStop;

  /// No description provided for @mixerSkippedOne.
  ///
  /// In en, this message translates to:
  /// **'1 track has no sound yet'**
  String get mixerSkippedOne;

  /// No description provided for @mixerSkippedMany.
  ///
  /// In en, this message translates to:
  /// **'{count} tracks have no sound yet'**
  String mixerSkippedMany(int count);

  /// No description provided for @mixerNothingToPlay.
  ///
  /// In en, this message translates to:
  /// **'Nothing to play — every track is muted or silent.'**
  String get mixerNothingToPlay;

  /// No description provided for @gameNoteHighway.
  ///
  /// In en, this message translates to:
  /// **'Note Highway'**
  String get gameNoteHighway;

  /// No description provided for @gameNoteHighwaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes fall onto the keys — play along'**
  String get gameNoteHighwaySubtitle;

  /// No description provided for @gameNoteHighwayGuitar.
  ///
  /// In en, this message translates to:
  /// **'String Runway'**
  String get gameNoteHighwayGuitar;

  /// No description provided for @gameNoteHighwayGuitarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One lane per string, fret numbers on the blocks'**
  String get gameNoteHighwayGuitarSubtitle;

  /// No description provided for @gameNoteHighwayCello.
  ///
  /// In en, this message translates to:
  /// **'Bow Runway'**
  String get gameNoteHighwayCello;

  /// No description provided for @gameNoteHighwayCelloSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cello strings as lanes, with finger numbers'**
  String get gameNoteHighwayCelloSubtitle;

  /// No description provided for @highwayStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get highwayStart;

  /// No description provided for @highwayStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get highwayStop;

  /// No description provided for @highwayOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get highwayOptions;

  /// No description provided for @highwayInstrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get highwayInstrument;

  /// No description provided for @highwayInstrumentPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get highwayInstrumentPiano;

  /// No description provided for @highwayInstrumentGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get highwayInstrumentGuitar;

  /// No description provided for @highwayInstrumentBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get highwayInstrumentBass;

  /// No description provided for @highwayInstrumentUkulele.
  ///
  /// In en, this message translates to:
  /// **'Ukulele'**
  String get highwayInstrumentUkulele;

  /// No description provided for @highwayInstrumentCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get highwayInstrumentCello;

  /// No description provided for @highwayInstrumentPads.
  ///
  /// In en, this message translates to:
  /// **'Pads'**
  String get highwayInstrumentPads;

  /// No description provided for @highwayPiece.
  ///
  /// In en, this message translates to:
  /// **'Piece'**
  String get highwayPiece;

  /// No description provided for @highwayNoPieces.
  ///
  /// In en, this message translates to:
  /// **'No built-in piece for this instrument yet — open one from the Song Book.'**
  String get highwayNoPieces;

  /// No description provided for @highwayMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get highwayMode;

  /// No description provided for @highwayModeWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get highwayModeWatch;

  /// No description provided for @highwayModePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get highwayModePlay;

  /// No description provided for @highwayDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get highwayDifficulty;

  /// No description provided for @highwayDifficultyRelaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get highwayDifficultyRelaxed;

  /// No description provided for @highwayDifficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get highwayDifficultyEasy;

  /// No description provided for @highwayDifficultyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get highwayDifficultyMedium;

  /// No description provided for @highwayDifficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get highwayDifficultyHard;

  /// No description provided for @highwayDifficultyExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get highwayDifficultyExpert;

  /// No description provided for @highwaySkin.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get highwaySkin;

  /// No description provided for @highwaySkinMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get highwaySkinMidnight;

  /// No description provided for @highwaySkinNeon.
  ///
  /// In en, this message translates to:
  /// **'Neon'**
  String get highwaySkinNeon;

  /// No description provided for @highwaySkinSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get highwaySkinSunrise;

  /// No description provided for @highwaySkinInk.
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get highwaySkinInk;

  /// No description provided for @highwayLook.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get highwayLook;

  /// No description provided for @highwayLookFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get highwayLookFlat;

  /// No description provided for @highwayLookArcade.
  ///
  /// In en, this message translates to:
  /// **'Arcade'**
  String get highwayLookArcade;

  /// No description provided for @highwayHands.
  ///
  /// In en, this message translates to:
  /// **'Who plays what'**
  String get highwayHands;

  /// No description provided for @highwayHandsBoth.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get highwayHandsBoth;

  /// No description provided for @highwayHandsFirst.
  ///
  /// In en, this message translates to:
  /// **'First part only'**
  String get highwayHandsFirst;

  /// No description provided for @highwayHandsSecond.
  ///
  /// In en, this message translates to:
  /// **'Second part only'**
  String get highwayHandsSecond;

  /// No description provided for @highwayTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get highwayTempo;

  /// No description provided for @highwayShowStrip.
  ///
  /// In en, this message translates to:
  /// **'Reading strip'**
  String get highwayShowStrip;

  /// No description provided for @highwayShowStripTab.
  ///
  /// In en, this message translates to:
  /// **'Tab above the highway — strings and fret numbers'**
  String get highwayShowStripTab;

  /// No description provided for @highwayShowStripNames.
  ///
  /// In en, this message translates to:
  /// **'Note names above the highway'**
  String get highwayShowStripNames;

  /// No description provided for @highwayBacking.
  ///
  /// In en, this message translates to:
  /// **'Backing track'**
  String get highwayBacking;

  /// No description provided for @highwayBackingHint.
  ///
  /// In en, this message translates to:
  /// **'The piece plays along. Your taps are graded silently.'**
  String get highwayBackingHint;

  /// No description provided for @highwayBackingWaits.
  ///
  /// In en, this message translates to:
  /// **'Not available while the highway waits for you.'**
  String get highwayBackingWaits;

  /// No description provided for @highwayCountIn.
  ///
  /// In en, this message translates to:
  /// **'Get ready…'**
  String get highwayCountIn;

  /// No description provided for @highwayWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you…'**
  String get highwayWaiting;

  /// No description provided for @highwayHits.
  ///
  /// In en, this message translates to:
  /// **'Hit'**
  String get highwayHits;

  /// No description provided for @highwayStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get highwayStreak;

  /// No description provided for @projectAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add to project'**
  String get projectAddTrack;

  /// No description provided for @projectAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to the project'**
  String get projectAdded;

  /// No description provided for @highwayLoop.
  ///
  /// In en, this message translates to:
  /// **'Practise a section'**
  String get highwayLoop;

  /// No description provided for @highwayLoopWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole piece'**
  String get highwayLoopWhole;

  /// No description provided for @highwayLoopBars.
  ///
  /// In en, this message translates to:
  /// **'Bars {from}–{to}'**
  String highwayLoopBars(int from, int to);

  /// No description provided for @highwayLoopHint.
  ///
  /// In en, this message translates to:
  /// **'The section repeats until you stop it. Practice isn’t scored — eight bars twenty times isn’t the piece.'**
  String get highwayLoopHint;

  /// No description provided for @highwayInstrumentDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get highwayInstrumentDrums;

  /// No description provided for @gameBeatHighway.
  ///
  /// In en, this message translates to:
  /// **'Beat Highway'**
  String get gameBeatHighway;

  /// No description provided for @gameBeatHighwaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hits fall onto the kit — play the groove'**
  String get gameBeatHighwaySubtitle;

  /// No description provided for @highwayInput.
  ///
  /// In en, this message translates to:
  /// **'How you play'**
  String get highwayInput;

  /// No description provided for @highwayInputTouch.
  ///
  /// In en, this message translates to:
  /// **'Tap the keys'**
  String get highwayInputTouch;

  /// No description provided for @highwayInputMic.
  ///
  /// In en, this message translates to:
  /// **'Your instrument'**
  String get highwayInputMic;

  /// No description provided for @highwayInputMicHint.
  ///
  /// In en, this message translates to:
  /// **'Play your real instrument — the app listens. It hears one note at a time, so a chord counts for the note it catches.'**
  String get highwayInputMicHint;

  /// No description provided for @workshopPartFx.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get workshopPartFx;

  /// No description provided for @workshopPartFxHint.
  ///
  /// In en, this message translates to:
  /// **'Effects for this part only — a muted trumpet next to a clean piano. Saved with the part, so they travel with the score.'**
  String get workshopPartFxHint;

  /// No description provided for @primerHighwayTitle.
  ///
  /// In en, this message translates to:
  /// **'How the Note Highway works'**
  String get primerHighwayTitle;

  /// No description provided for @primerHighwayFall.
  ///
  /// In en, this message translates to:
  /// **'The blocks fall onto the instrument at the bottom. A block lands on exactly the key, string or pad you have to play — that is the whole instruction.'**
  String get primerHighwayFall;

  /// No description provided for @primerHighwayHit.
  ///
  /// In en, this message translates to:
  /// **'Play it when it reaches the bright line. A little early or late still counts; the higher difficulties just ask you to be closer.'**
  String get primerHighwayHit;

  /// No description provided for @primerHighwayWait.
  ///
  /// In en, this message translates to:
  /// **'On the easiest setting the music WAITS for you. Take as long as you like to find the note — the piece only moves when you play it.'**
  String get primerHighwayWait;

  /// No description provided for @primerHighwayHands.
  ///
  /// In en, this message translates to:
  /// **'In a two-hand piece each hand has its own colour. You can take on one hand and let the other play itself.'**
  String get primerHighwayHands;

  /// No description provided for @primerHighwayStrip.
  ///
  /// In en, this message translates to:
  /// **'The strip above shows the same music as notation or tab. Watch the blocks; glance at the strip; one day you will read the strip instead.'**
  String get primerHighwayStrip;

  /// No description provided for @primerBeatHighwayTitle.
  ///
  /// In en, this message translates to:
  /// **'How the Beat Highway works'**
  String get primerBeatHighwayTitle;

  /// No description provided for @primerBeatHighwayLanes.
  ///
  /// In en, this message translates to:
  /// **'One lane per drum: kick, snare, tom, hat, crash — left to right. The pad at the bottom lights up in the same colour as the hits falling toward it.'**
  String get primerBeatHighwayLanes;

  /// No description provided for @primerBeatHighwayKeys.
  ///
  /// In en, this message translates to:
  /// **'You can tap the pads, or use the number keys 1 to 5 — the number is written on each pad.'**
  String get primerBeatHighwayKeys;

  /// No description provided for @primerBeatHighwayLadder.
  ///
  /// In en, this message translates to:
  /// **'Start at the top of the list: kick and snare only, slowly. Hats do not appear until you have those two, and you can slow any groove down further.'**
  String get primerBeatHighwayLadder;

  /// No description provided for @trackerPads.
  ///
  /// In en, this message translates to:
  /// **'Pads'**
  String get trackerPads;

  /// No description provided for @trackerMidiInput.
  ///
  /// In en, this message translates to:
  /// **'MIDI input'**
  String get trackerMidiInput;

  /// No description provided for @trackerMidiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'MIDI access is unavailable. Check your device or browser permissions.'**
  String get trackerMidiUnavailable;

  /// No description provided for @trackerMidiEmpty.
  ///
  /// In en, this message translates to:
  /// **'Connect a MIDI controller, then refresh.'**
  String get trackerMidiEmpty;

  /// No description provided for @trackerMidiWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the selected controller to reconnect.'**
  String get trackerMidiWaiting;

  /// No description provided for @trackerMidiDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get trackerMidiDisconnect;

  /// No description provided for @trackerMidiRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get trackerMidiRefresh;

  /// No description provided for @trackerPadsHint.
  ///
  /// In en, this message translates to:
  /// **'Play notes with your fingers. While live record is on they land at the playhead — a chord spreads across the next channels.'**
  String get trackerPadsHint;

  /// No description provided for @highwayPractiseThese.
  ///
  /// In en, this message translates to:
  /// **'Worth practising'**
  String get highwayPractiseThese;

  /// No description provided for @highwayMissedTimes.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count}×)'**
  String highwayMissedTimes(String name, int count);

  /// No description provided for @highwayNothingMissed.
  ///
  /// In en, this message translates to:
  /// **'You did not miss a single one.'**
  String get highwayNothingMissed;

  /// No description provided for @highwayInputReview.
  ///
  /// In en, this message translates to:
  /// **'Record and review'**
  String get highwayInputReview;

  /// No description provided for @highwayInputReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Play the whole piece on your instrument. Nothing is graded while you play — the recording is listened to afterwards, so chords count too.'**
  String get highwayInputReviewHint;

  /// No description provided for @highwayReviewListening.
  ///
  /// In en, this message translates to:
  /// **'Listening to your take…'**
  String get highwayReviewListening;

  /// No description provided for @trackerDropLossyTitle.
  ///
  /// In en, this message translates to:
  /// **'This drop loses something'**
  String get trackerDropLossyTitle;

  /// No description provided for @trackerDropAnyway.
  ///
  /// In en, this message translates to:
  /// **'Drop anyway'**
  String get trackerDropAnyway;

  /// No description provided for @fxPresetCopied.
  ///
  /// In en, this message translates to:
  /// **'Effect chain copied'**
  String get fxPresetCopied;

  /// No description provided for @fxPresetInvalid.
  ///
  /// In en, this message translates to:
  /// **'This chain could not be read.'**
  String get fxPresetInvalid;

  /// No description provided for @browserChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a voice or chain to a channel header to replace its instrument or effects.'**
  String get browserChannelHint;

  /// No description provided for @browserLaneHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a chain to a track to replace its effects.'**
  String get browserLaneHint;

  /// No description provided for @fxPresetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved effects'**
  String get fxPresetsTitle;

  /// No description provided for @fxPresetsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a saved chain to replace the effects in this rack.'**
  String get fxPresetsHint;

  /// No description provided for @fxPresetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved chains yet. Save a chain from an effects rack to see it here.'**
  String get fxPresetsEmpty;

  /// No description provided for @fxPresetSaveCurrent.
  ///
  /// In en, this message translates to:
  /// **'Save this chain'**
  String get fxPresetSaveCurrent;

  /// No description provided for @fxPresetSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Name this chain'**
  String get fxPresetSaveTitle;

  /// No description provided for @fxPresetNameHint.
  ///
  /// In en, this message translates to:
  /// **'Warm backing'**
  String get fxPresetNameHint;

  /// No description provided for @fxPresetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fxPresetSave;

  /// No description provided for @fxPresetAutomationDropped.
  ///
  /// In en, this message translates to:
  /// **'Presets keep effect settings but omit automation.'**
  String get fxPresetAutomationDropped;

  /// No description provided for @trayPutSong.
  ///
  /// In en, this message translates to:
  /// **'Put song on clipboard'**
  String get trayPutSong;

  /// No description provided for @trayPutTab.
  ///
  /// In en, this message translates to:
  /// **'Put tab on clipboard'**
  String get trayPutTab;

  /// No description provided for @gameChart.
  ///
  /// In en, this message translates to:
  /// **'Chord Chart'**
  String get gameChart;

  /// No description provided for @gameChartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Write a chord chart and play along with the band'**
  String get gameChartSubtitle;

  /// No description provided for @chartPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get chartPlay;

  /// No description provided for @chartStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chartStop;

  /// No description provided for @chartBpm.
  ///
  /// In en, this message translates to:
  /// **'BPM'**
  String get chartBpm;

  /// No description provided for @chartEditAsText.
  ///
  /// In en, this message translates to:
  /// **'Edit as text'**
  String get chartEditAsText;

  /// No description provided for @chartTextHelp.
  ///
  /// In en, this message translates to:
  /// **'One bar between each |. Two chords in a bar split it. % or an empty bar holds the chord. [A] starts a section, [A] x2 repeats it.'**
  String get chartTextHelp;

  /// Shown after pasting a text chart that contained chords this build could not parse
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{Could not read one chord: {chords}}other{Could not read {count} chords: {chords}}}'**
  String chartUnreadableChords(int count, String chords);

  /// No description provided for @chartCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chartCancel;

  /// No description provided for @chartOk.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get chartOk;

  /// No description provided for @chartKeypadClearBar.
  ///
  /// In en, this message translates to:
  /// **'Clear bar'**
  String get chartKeypadClearBar;

  /// No description provided for @chartKeypadSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get chartKeypadSet;

  /// No description provided for @chartKeypadMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get chartKeypadMore;

  /// No description provided for @chartKeypadFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer options'**
  String get chartKeypadFewer;

  /// No description provided for @chartKeypadExtension.
  ///
  /// In en, this message translates to:
  /// **'Extension'**
  String get chartKeypadExtension;

  /// No description provided for @chartKeypadAlterations.
  ///
  /// In en, this message translates to:
  /// **'Alterations'**
  String get chartKeypadAlterations;

  /// No description provided for @chartKeypadBass.
  ///
  /// In en, this message translates to:
  /// **'Bass note (slash chord)'**
  String get chartKeypadBass;

  /// No description provided for @chartKeypadNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get chartKeypadNone;

  /// No description provided for @conceptChordCharts.
  ///
  /// In en, this message translates to:
  /// **'Reading and writing a chord chart'**
  String get conceptChordCharts;

  /// No description provided for @proseChordCharts.
  ///
  /// In en, this message translates to:
  /// **'A chord chart writes a song as bars of chord symbols instead of notes — the harmony only, which is what a rhythm section actually reads. Each bar says which chord to play and for how long, so a whole song fits on one page and any instrument can join in.'**
  String get proseChordCharts;

  /// No description provided for @chartSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Chart name'**
  String get chartSaveAs;

  /// No description provided for @chartSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get chartSave;

  /// No description provided for @chartSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}”'**
  String chartSaved(String name);

  /// No description provided for @chartNoneSaved.
  ///
  /// In en, this message translates to:
  /// **'No saved charts yet. Name this one and save it.'**
  String get chartNoneSaved;

  /// No description provided for @chartLibrary.
  ///
  /// In en, this message translates to:
  /// **'Saved charts'**
  String get chartLibrary;

  /// No description provided for @chartDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chartDelete;

  /// No description provided for @chartBarCount.
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 bar}other{{count} bars}}'**
  String chartBarCount(int count);

  /// No description provided for @chartUnreadableSaved.
  ///
  /// In en, this message translates to:
  /// **'This chart was saved by a newer version and cannot be opened.'**
  String get chartUnreadableSaved;

  /// No description provided for @chartBandMix.
  ///
  /// In en, this message translates to:
  /// **'Band mix'**
  String get chartBandMix;

  /// No description provided for @chartIntensity.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get chartIntensity;

  /// No description provided for @chartSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get chartSwing;

  /// No description provided for @chartLoopSection.
  ///
  /// In en, this message translates to:
  /// **'Loop this section'**
  String get chartLoopSection;

  /// No description provided for @chartLoopStop.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating'**
  String get chartLoopStop;

  /// No description provided for @chartLoopForever.
  ///
  /// In en, this message translates to:
  /// **'Repeat until stopped'**
  String get chartLoopForever;

  /// No description provided for @chartLoopRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeat {n} more {n, plural, =1{time} other{times}}'**
  String chartLoopRepeats(int n);

  /// No description provided for @chartCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in bars'**
  String get chartCountIn;

  /// No description provided for @chartCountInClick.
  ///
  /// In en, this message translates to:
  /// **'Click count-in'**
  String get chartCountInClick;

  /// No description provided for @chartClick.
  ///
  /// In en, this message translates to:
  /// **'Click'**
  String get chartClick;

  /// No description provided for @chartClickOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get chartClickOff;

  /// No description provided for @chartClickEveryBeat.
  ///
  /// In en, this message translates to:
  /// **'Every beat'**
  String get chartClickEveryBeat;

  /// No description provided for @chartClickDownbeat.
  ///
  /// In en, this message translates to:
  /// **'Downbeat'**
  String get chartClickDownbeat;

  /// No description provided for @chartPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get chartPractice;

  /// No description provided for @chartPracticeHelp.
  ///
  /// In en, this message translates to:
  /// **'Loop the tune; each time round changes as set below.'**
  String get chartPracticeHelp;

  /// No description provided for @chartPracticeTempoStep.
  ///
  /// In en, this message translates to:
  /// **'Tempo each time round (BPM)'**
  String get chartPracticeTempoStep;

  /// No description provided for @chartPracticeKeys.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get chartPracticeKeys;

  /// No description provided for @chartPracticeKeysChromatic.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get chartPracticeKeysChromatic;

  /// No description provided for @chartPracticeKeysFourths.
  ///
  /// In en, this message translates to:
  /// **'Fourths'**
  String get chartPracticeKeysFourths;

  /// No description provided for @chartPracticeKeysRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get chartPracticeKeysRandom;

  /// No description provided for @chartPracticeFade.
  ///
  /// In en, this message translates to:
  /// **'Fade the harmony'**
  String get chartPracticeFade;

  /// No description provided for @chartPracticeFadeHelp.
  ///
  /// In en, this message translates to:
  /// **'Drops the chords, then the bass, then all but a click.'**
  String get chartPracticeFadeHelp;

  /// No description provided for @chartPracticeTaper.
  ///
  /// In en, this message translates to:
  /// **'Thin the band out'**
  String get chartPracticeTaper;

  /// No description provided for @chartPracticeDropOut.
  ///
  /// In en, this message translates to:
  /// **'Silent bars: {percent}%'**
  String chartPracticeDropOut(int percent);

  /// No description provided for @chartPracticePass.
  ///
  /// In en, this message translates to:
  /// **'Round {n}'**
  String chartPracticePass(int n);

  /// No description provided for @chartRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get chartRecent;

  /// No description provided for @chartTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get chartTags;

  /// No description provided for @chartTagsHelp.
  ///
  /// In en, this message translates to:
  /// **'Separate tags with commas'**
  String get chartTagsHelp;

  /// No description provided for @chartTagsFor.
  ///
  /// In en, this message translates to:
  /// **'Tags for {name}'**
  String chartTagsFor(String name);

  /// No description provided for @chartOpenInLoopStudio.
  ///
  /// In en, this message translates to:
  /// **'Open in Loop Studio'**
  String get chartOpenInLoopStudio;

  /// No description provided for @chartLoopNothing.
  ///
  /// In en, this message translates to:
  /// **'None of these chords fit Loop Studio\'s band, which plays the six main chords of a key.'**
  String get chartLoopNothing;

  /// No description provided for @chartLoopReduced.
  ///
  /// In en, this message translates to:
  /// **'Loop Studio plays bars 1–{used} of {total}: {skipped} chords left out, {simplified} simplified.'**
  String chartLoopReduced(int used, int total, int skipped, int simplified);

  /// No description provided for @chartStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get chartStyle;

  /// No description provided for @chartChoruses.
  ///
  /// In en, this message translates to:
  /// **'Times through'**
  String get chartChoruses;

  /// No description provided for @chartTranspose.
  ///
  /// In en, this message translates to:
  /// **'Transpose'**
  String get chartTranspose;

  /// No description provided for @chartTransposeSounding.
  ///
  /// In en, this message translates to:
  /// **'Move the tune'**
  String get chartTransposeSounding;

  /// No description provided for @chartTransposeSoundingHelp.
  ///
  /// In en, this message translates to:
  /// **'Changes the key. The band plays it there too.'**
  String get chartTransposeSoundingHelp;

  /// No description provided for @chartTransposeReading.
  ///
  /// In en, this message translates to:
  /// **'What you read'**
  String get chartTransposeReading;

  /// No description provided for @chartTransposeReadingHelp.
  ///
  /// In en, this message translates to:
  /// **'Changes the printed chords only — the band is unaffected.'**
  String get chartTransposeReadingHelp;

  /// No description provided for @chartTransposeCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo'**
  String get chartTransposeCapo;

  /// No description provided for @chartTransposeReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get chartTransposeReset;

  /// No description provided for @chartAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get chartAnalysis;

  /// No description provided for @chartAnalysisKey.
  ///
  /// In en, this message translates to:
  /// **'Key of {key}'**
  String chartAnalysisKey(String key);

  /// No description provided for @chartAnalysisPhrases.
  ///
  /// In en, this message translates to:
  /// **'Phrases'**
  String get chartAnalysisPhrases;

  /// No description provided for @chartAnalysisBar.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar}'**
  String chartAnalysisBar(int bar);

  /// No description provided for @chartAnalysisBars.
  ///
  /// In en, this message translates to:
  /// **'Bars {from}–{to}'**
  String chartAnalysisBars(int from, int to);

  /// No description provided for @chartAnalysisEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add some chords and this will explain them.'**
  String get chartAnalysisEmpty;

  /// No description provided for @chartShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get chartShare;

  /// No description provided for @chartShareCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the share code'**
  String get chartShareCopy;

  /// No description provided for @chartShareCopyHint.
  ///
  /// In en, this message translates to:
  /// **'A short code someone else can paste in'**
  String get chartShareCopyHint;

  /// No description provided for @chartShareCopied.
  ///
  /// In en, this message translates to:
  /// **'Share code copied'**
  String get chartShareCopied;

  /// No description provided for @chartSharePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste a chart'**
  String get chartSharePaste;

  /// No description provided for @chartSharePasteHint.
  ///
  /// In en, this message translates to:
  /// **'A share code, a chord grid, ChordPro, numbers or JAMS'**
  String get chartSharePasteHint;

  /// No description provided for @chartShareOpened.
  ///
  /// In en, this message translates to:
  /// **'Chart opened'**
  String get chartShareOpened;

  /// No description provided for @chartSharePasteFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the clipboard looked like a chart.'**
  String get chartSharePasteFailed;

  /// No description provided for @chartReharm.
  ///
  /// In en, this message translates to:
  /// **'You could also play'**
  String get chartReharm;

  /// No description provided for @chartImportOpenedAs.
  ///
  /// In en, this message translates to:
  /// **'Opened {format}'**
  String chartImportOpenedAs(String format);

  /// No description provided for @chartImportFormatToken.
  ///
  /// In en, this message translates to:
  /// **'a share code'**
  String get chartImportFormatToken;

  /// No description provided for @chartImportFormatTextGrid.
  ///
  /// In en, this message translates to:
  /// **'a chord grid'**
  String get chartImportFormatTextGrid;

  /// No description provided for @chartImportFormatChordPro.
  ///
  /// In en, this message translates to:
  /// **'a ChordPro file'**
  String get chartImportFormatChordPro;

  /// No description provided for @chartImportFormatNashville.
  ///
  /// In en, this message translates to:
  /// **'Nashville numbers'**
  String get chartImportFormatNashville;

  /// No description provided for @chartImportFormatJams.
  ///
  /// In en, this message translates to:
  /// **'a JAMS annotation'**
  String get chartImportFormatJams;

  /// No description provided for @chartImportBarsInferred.
  ///
  /// In en, this message translates to:
  /// **'Bar lengths were guessed — check them'**
  String get chartImportBarsInferred;

  /// No description provided for @chartLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Chord chart detail'**
  String get chartLevelLabel;

  /// No description provided for @chartLevelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How much chord vocabulary the keypad offers'**
  String get chartLevelSubtitle;

  /// No description provided for @chartLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get chartLevelBeginner;

  /// No description provided for @chartLevelLearner.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get chartLevelLearner;

  /// No description provided for @chartLevelExpert.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get chartLevelExpert;

  /// No description provided for @chartLevelNote.
  ///
  /// In en, this message translates to:
  /// **'Only changes what you can EDIT — every chart still opens and plays in full.'**
  String get chartLevelNote;

  /// No description provided for @songbookPlayWithBand.
  ///
  /// In en, this message translates to:
  /// **'Play with band'**
  String get songbookPlayWithBand;

  /// No description provided for @songbookNoChordsFound.
  ///
  /// In en, this message translates to:
  /// **'No chords could be read from this song.'**
  String get songbookNoChordsFound;

  /// No description provided for @setlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Setlists'**
  String get setlistTitle;

  /// No description provided for @setlistNew.
  ///
  /// In en, this message translates to:
  /// **'New setlist'**
  String get setlistNew;

  /// No description provided for @setlistNamePrompt.
  ///
  /// In en, this message translates to:
  /// **'Name this setlist'**
  String get setlistNamePrompt;

  /// No description provided for @setlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'No setlists yet. Make one for your next gig.'**
  String get setlistEmpty;

  /// No description provided for @setlistNoSongs.
  ///
  /// In en, this message translates to:
  /// **'No songs yet — tap Add to pick charts.'**
  String get setlistNoSongs;

  /// No description provided for @setlistAdd.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get setlistAdd;

  /// No description provided for @setlistDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete setlist'**
  String get setlistDelete;

  /// No description provided for @setlistRemoveSong.
  ///
  /// In en, this message translates to:
  /// **'Remove from setlist'**
  String get setlistRemoveSong;

  /// No description provided for @setlistMissingChart.
  ///
  /// In en, this message translates to:
  /// **'Chart missing'**
  String get setlistMissingChart;

  /// No description provided for @setlistMissingHint.
  ///
  /// In en, this message translates to:
  /// **'This chart is no longer saved. It is kept here so you can see it is gone.'**
  String get setlistMissingHint;

  /// No description provided for @setlistEntryKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get setlistEntryKey;

  /// No description provided for @setlistEntryTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get setlistEntryTempo;

  /// No description provided for @setlistEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Cue'**
  String get setlistEntryNote;

  /// No description provided for @setlistEntryUseChart.
  ///
  /// In en, this message translates to:
  /// **'As written'**
  String get setlistEntryUseChart;

  /// No description provided for @setlistOverrideHint.
  ///
  /// In en, this message translates to:
  /// **'Set just for this gig — the chart itself is unchanged.'**
  String get setlistOverrideHint;

  /// No description provided for @setlistSongCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no songs} =1{1 song} other{{count} songs}}'**
  String setlistSongCount(int count);

  /// No description provided for @chartOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This chart could not be opened.'**
  String get chartOpenFailed;

  /// No description provided for @gigMode.
  ///
  /// In en, this message translates to:
  /// **'Gig mode'**
  String get gigMode;

  /// No description provided for @gigModeHint.
  ///
  /// In en, this message translates to:
  /// **'Big type, no editing, screen stays on'**
  String get gigModeHint;

  /// No description provided for @gigNext.
  ///
  /// In en, this message translates to:
  /// **'Next song'**
  String get gigNext;

  /// No description provided for @gigPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous song'**
  String get gigPrev;

  /// No description provided for @gigPosition.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String gigPosition(int index, int total);

  /// No description provided for @gigEnd.
  ///
  /// In en, this message translates to:
  /// **'End of the set'**
  String get gigEnd;

  /// No description provided for @gigLocked.
  ///
  /// In en, this message translates to:
  /// **'Editing is off in gig mode'**
  String get gigLocked;

  /// No description provided for @chartSearch.
  ///
  /// In en, this message translates to:
  /// **'Search saved charts'**
  String get chartSearch;

  /// No description provided for @chartSearchNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that.'**
  String get chartSearchNone;

  /// No description provided for @chartFavourites.
  ///
  /// In en, this message translates to:
  /// **'Starred only'**
  String get chartFavourites;

  /// No description provided for @chartFavourite.
  ///
  /// In en, this message translates to:
  /// **'Star this chart'**
  String get chartFavourite;

  /// No description provided for @chartUnfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove star'**
  String get chartUnfavourite;

  /// No description provided for @gigPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get gigPlay;

  /// No description provided for @gigPause.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get gigPause;

  /// No description provided for @gigAutoAdvance.
  ///
  /// In en, this message translates to:
  /// **'Auto-advance'**
  String get gigAutoAdvance;

  /// No description provided for @transcriptionSepModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Separation model (GGUF native)'**
  String get transcriptionSepModelLabel;

  /// No description provided for @transcriptionSepModelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Splits a song into stems, for transcribing it and for practising with your own song. Downloaded the first time it is used.'**
  String get transcriptionSepModelSubtitle;

  /// No description provided for @transcriptionSepModelAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (HTDemucs, 38 MB)'**
  String get transcriptionSepModelAuto;

  /// No description provided for @transcriptionSepModelHtdemucs.
  ///
  /// In en, this message translates to:
  /// **'HTDemucs — 4 stems (38 MB)'**
  String get transcriptionSepModelHtdemucs;

  /// No description provided for @transcriptionSepModelMiniBs.
  ///
  /// In en, this message translates to:
  /// **'Mini BS-RoFormer — 4 stems (50 MB)'**
  String get transcriptionSepModelMiniBs;

  /// No description provided for @transcriptionSepModelMelBand.
  ///
  /// In en, this message translates to:
  /// **'Mel-Band RoFormer — voice only (436 MB)'**
  String get transcriptionSepModelMelBand;

  /// No description provided for @gamePracticeStems.
  ///
  /// In en, this message translates to:
  /// **'Practise with your song'**
  String get gamePracticeStems;

  /// No description provided for @gamePracticeStemsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Split a song into voice, drums, bass and the rest — mute one and play along'**
  String get gamePracticeStemsSubtitle;

  /// No description provided for @practiceStemsPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a song'**
  String get practiceStemsPick;

  /// No description provided for @practiceStemsPickHint.
  ///
  /// In en, this message translates to:
  /// **'WAV, MP3, FLAC, OGG, Opus or AAC. The song never leaves this device.'**
  String get practiceStemsPickHint;

  /// No description provided for @practiceStemsModeFour.
  ///
  /// In en, this message translates to:
  /// **'Voice, drums, bass, rest'**
  String get practiceStemsModeFour;

  /// No description provided for @practiceStemsModeVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice only (karaoke)'**
  String get practiceStemsModeVoice;

  /// No description provided for @practiceStemsDownloadNote.
  ///
  /// In en, this message translates to:
  /// **'The first time downloads the splitting model ({mb} MB).'**
  String practiceStemsDownloadNote(int mb);

  /// No description provided for @practiceStemsDecoding.
  ///
  /// In en, this message translates to:
  /// **'Reading the song…'**
  String get practiceStemsDecoding;

  /// No description provided for @practiceStemsSeparating.
  ///
  /// In en, this message translates to:
  /// **'Splitting the song — this takes about {minutes} min'**
  String practiceStemsSeparating(int minutes);

  /// No description provided for @practiceStemsBeats.
  ///
  /// In en, this message translates to:
  /// **'Finding the beat…'**
  String get practiceStemsBeats;

  /// No description provided for @practiceStemsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Splitting a song needs the on-device engine, and it isn\'t available on this device yet.'**
  String get practiceStemsUnavailable;

  /// No description provided for @practiceStemsFailed.
  ///
  /// In en, this message translates to:
  /// **'That file couldn\'t be read or split.'**
  String get practiceStemsFailed;

  /// No description provided for @practiceStemsTooLong.
  ///
  /// In en, this message translates to:
  /// **'This song is longer than {minutes} minutes, too long to split on this device. Try a shorter song, or trim this one first.'**
  String practiceStemsTooLong(int minutes);

  /// No description provided for @practiceStemsNoAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio playback isn\'t available here.'**
  String get practiceStemsNoAudio;

  /// No description provided for @practiceStemVocals.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get practiceStemVocals;

  /// No description provided for @practiceStemDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get practiceStemDrums;

  /// No description provided for @practiceStemBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get practiceStemBass;

  /// No description provided for @practiceStemOther.
  ///
  /// In en, this message translates to:
  /// **'Everything else'**
  String get practiceStemOther;

  /// No description provided for @practiceStemsAll.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get practiceStemsAll;

  /// No description provided for @practiceStemsWithout.
  ///
  /// In en, this message translates to:
  /// **'Without {stem}'**
  String practiceStemsWithout(String stem);

  /// No description provided for @practiceStemsSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get practiceStemsSolo;

  /// No description provided for @practiceStemsMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get practiceStemsMute;

  /// No description provided for @practiceStemsTempo.
  ///
  /// In en, this message translates to:
  /// **'≈ {bpm} BPM'**
  String practiceStemsTempo(int bpm);

  /// No description provided for @practiceStemsBack.
  ///
  /// In en, this message translates to:
  /// **'Back 10 s'**
  String get practiceStemsBack;

  /// No description provided for @practiceStemsForward.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 s'**
  String get practiceStemsForward;

  /// No description provided for @practiceStemsSingAlong.
  ///
  /// In en, this message translates to:
  /// **'Sing the melody'**
  String get practiceStemsSingAlong;

  /// No description provided for @practiceStemsFindingMelody.
  ///
  /// In en, this message translates to:
  /// **'Finding the melody…'**
  String get practiceStemsFindingMelody;

  /// No description provided for @practiceStemsNoMelody.
  ///
  /// In en, this message translates to:
  /// **'No clear melody was found in the voice.'**
  String get practiceStemsNoMelody;

  /// No description provided for @practiceStemsAnother.
  ///
  /// In en, this message translates to:
  /// **'Another song'**
  String get practiceStemsAnother;

  /// No description provided for @practiceStemsLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop a part'**
  String get practiceStemsLoop;

  /// No description provided for @practiceStemsSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get practiceStemsSpeed;

  /// No description provided for @practiceStemsPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the slower version…'**
  String get practiceStemsPreparing;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
