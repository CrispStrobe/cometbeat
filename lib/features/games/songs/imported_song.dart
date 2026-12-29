import 'package:comet_beat/core/licensing/license_obligations.dart'
    show LicensedWork, ScoreCredits;
import 'package:comet_beat/core/notation/musicxml_credits.dart';
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show MultiPartScore, Score;

class ImportedSong {
  final String id;
  final String title;
  final String musicXml;

  /// Provenance/credit line for a work imported from an external open-music
  /// library (null for songs the user typed/imported themselves). Shown on the
  /// "Sources & credits" screen so attribution travels with the song.
  final String? attribution;

  /// Keep the catalog's exact licence and author for later picks and exports.
  final ScoreCredits _credits;

  List<LicensedWork> get credits => scoreCredits.all;

  /// Old catalog imports have only a display credit. Keep its text without
  /// treating any part of a free-form title or author as a licence declaration.
  ScoreCredits get scoreCredits {
    if (_credits.all.isNotEmpty) return _credits;
    final line = _blankToNull(attribution);
    if (line == null) return _credits;
    return ScoreCredits.shared([
      LicensedWork(
        title: title,
        license: 'Unknown',
        source: line,
        url: sourceUrl,
      ),
    ]);
  }

  /// Canonical URL of the source work, or null.
  final String? sourceUrl;

  /// Composer/arranger credit, or null when the source did not name one.
  ///
  /// These three fields are DERIVED from [musicXml] (see [withDerivedMetadata])
  /// and stored alongside it rather than re-parsed. A songbook list needs them
  /// for every row, and parsing a full MusicXML document per row to draw one
  /// subtitle is the sort of thing that makes a twenty-song book feel broken.
  /// They are a cache, so [musicXml] stays the source of truth.
  final String? composer;

  /// Circle-of-fifths position of the key signature (−7…+7), or null.
  ///
  /// The signature, NOT a tonality: two sharps means D major or B minor and the
  /// file does not say which. `shared/key_signature_label.dart` renders the pair.
  final int? keyFifths;

  /// Initial metronome mark in quarter-notes per minute, or null.
  final double? tempoBpm;

  /// True when the sheet-music photo this song was recognised from is retained
  /// in the OMR source store (see `import/omr_source_store.dart`), so the
  /// recognition can be re-run on a bad scan. Only OMR imports set it.
  final bool hasSourceImage;

  const ImportedSong({
    required this.id,
    required this.title,
    required this.musicXml,
    this.attribution,
    ScoreCredits credits = const ScoreCredits.empty(),
    this.sourceUrl,
    this.composer,
    this.keyFifths,
    this.tempoBpm,
    this.hasSourceImage = false,
  }) : _credits = credits;

  /// Preserve the source XML (including extensions the notation writer may
  /// not support) until an edit is saved. The parser decodes XML entities.
  factory ImportedSong.fromMusicXml({
    required String id,
    required String musicXml,
    String title = '',
    String fallback = 'MusicXML',
  }) {
    final score = readMusicXmlParts(musicXml);
    final embedded = score.parts.first.metadata.title?.trim() ?? '';
    return ImportedSong.fromWorkshop(
      id: id,
      musicXml: musicXml,
      title: [title.trim(), embedded, fallback].firstWhere(
        (s) => s.isNotEmpty,
        orElse: () => 'MusicXML',
      ),
      credits: musicXmlCredits(score),
    );
  }

  /// Keep an existing Song Book entry's identity and scan when saving edits.
  /// A recognition retry supplies no credits and keeps the original ones.
  ImportedSong withMusicXml(String xml, {ScoreCredits? credits}) {
    if (credits != null && !_sameCredits(credits.all)) {
      return ImportedSong.fromWorkshop(
        id: id,
        title: title,
        musicXml: xml,
        credits: credits,
        hasSourceImage: hasSourceImage,
      ).withDerivedMetadata();
    }
    return ImportedSong(
      id: id,
      title: title,
      musicXml: xml,
      attribution: attribution,
      sourceUrl: sourceUrl,
      // A replacement from the scanner has no staff correspondence.
      credits: credits ??
          (xml == musicXml ? _credits : ScoreCredits.shared(_credits.all)),
      hasSourceImage: hasSourceImage,
    ).withDerivedMetadata();
  }

  bool _sameCredits(List<LicensedWork> other) {
    final current = credits;
    if (current.length != other.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i] != other[i]) return false;
    }
    return true;
  }

  factory ImportedSong.fromWorkshop({
    required String id,
    required String title,
    required String musicXml,
    required ScoreCredits credits,
    bool hasSourceImage = false,
  }) {
    final works = credits.all;
    return ImportedSong(
      id: id,
      title: title,
      musicXml: musicXml,
      credits: credits,
      attribution:
          works.isEmpty ? null : works.map((w) => w.creditLine).join('\n'),
      sourceUrl: works.length == 1 ? works.single.url : null,
      hasSourceImage: hasSourceImage,
    );
  }

  /// This song with [composer]/[keyFifths]/[tempoBpm] read out of [musicXml].
  ///
  /// Returns the song unchanged if they are already set, so it is cheap to call
  /// on load, and unchanged if the XML will not parse — a song that cannot be
  /// read is still a song you can see in your book and delete.
  ImportedSong withDerivedMetadata() {
    if (composer != null && keyFifths != null && tempoBpm != null) return this;
    try {
      final s = score;
      return ImportedSong(
        id: id,
        title: title,
        musicXml: musicXml,
        attribution: attribution,
        credits: _credits,
        sourceUrl: sourceUrl,
        composer: composer ?? _blankToNull(s.metadata.composer),
        keyFifths: keyFifths ?? s.keySignature.fifths,
        tempoBpm: tempoBpm ?? s.tempo?.quarterBpm,
        hasSourceImage: hasSourceImage,
      );
    } catch (_) {
      return this;
    }
  }

  static String? _blankToNull(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  /// The first part as a single [Score] (karaoke/play-along/analysis use this).
  Score get score => readMusicXmlScore(musicXml);

  /// Whether this song looks like it carries chord symbols, and so is worth
  /// offering a backing band for (BB-U5).
  ///
  /// ⚠️ Deliberately a CHEAP marker check on the raw XML, not a parse. [score]
  /// re-parses on every call, so asking it once per row would reparse every
  /// song in a book on every rebuild. `<harmony` is MusicXML's own element for
  /// a chord symbol, so this is structural evidence rather than a guess — but
  /// it is only a gate: a file can carry `<harmony>` elements that yield no
  /// usable chords, so the caller must still handle an empty derivation rather
  /// than assume this promised one.
  bool get mayHaveChords => musicXml.contains('<harmony');

  /// EVERY part (all instruments/staves) — a transcription or ensemble keeps its
  /// voices here. Single-part songs parse to a one-part [MultiPartScore].
  MultiPartScore get multiPart => readMusicXmlParts(musicXml);

  /// True when the song has more than one part (so it should be shown on the
  /// stacked multi-staff view, not flattened to part 1). Safe on bad XML.
  bool get isMultiPart {
    try {
      return multiPart.parts.length > 1;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'xml': musicXml,
        if (attribution != null) 'attribution': attribution,
        ..._credits.toJson(),
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
        // Written only when known, so a song saved before these existed and a
        // song whose source names no composer look the same on disk.
        if (composer != null) 'composer': composer,
        if (keyFifths != null) 'keyFifths': keyFifths,
        if (tempoBpm != null) 'tempoBpm': tempoBpm,
        if (hasSourceImage) 'hasSourceImage': true,
      };

  factory ImportedSong.fromJson(Map<String, dynamic> json) => ImportedSong(
        id: json['id'] as String,
        title: json['title'] as String,
        musicXml: json['xml'] as String,
        attribution: json['attribution'] as String?,
        credits: ScoreCredits.fromJson(json),
        sourceUrl: json['sourceUrl'] as String?,
        composer: json['composer'] as String?,
        keyFifths: (json['keyFifths'] as num?)?.toInt(),
        tempoBpm: (json['tempoBpm'] as num?)?.toDouble(),
        hasSourceImage: json['hasSourceImage'] as bool? ?? false,
      );
}
