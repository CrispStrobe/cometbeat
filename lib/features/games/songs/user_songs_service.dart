// lib/features/games/songs/user_songs_service.dart
//
// Imported content, persisted per learner: notation songs (stored
// as MusicXML — the interchange format survives app updates) and ChordPro
// chord sheets (stored as source text).

import 'dart:async';
import 'dart:convert';

import 'package:comet_beat/core/licensing/license_obligations.dart'
    show ScoreCredits;
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/features/games/songs/import/omr_source_store.dart';
import 'package:comet_beat/features/games/songs/imported_song.dart';
import 'package:flutter/foundation.dart';

export 'package:comet_beat/features/games/songs/imported_song.dart';

class ImportedChordSheet {
  final String id;
  final String title;
  final String source;

  const ImportedChordSheet({
    required this.id,
    required this.title,
    required this.source,
  });

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'source': source};

  factory ImportedChordSheet.fromJson(Map<String, dynamic> json) =>
      ImportedChordSheet(
        id: json['id'] as String,
        title: json['title'] as String,
        source: json['source'] as String,
      );
}

/// A named, ordered grouping of imported songs — a "songbook". Holds only song
/// *ids* (not copies) so a song lives in one place and can sit in many books;
/// missing ids are skipped when resolving, so a deleted song just drops out.
class SongCollection {
  final String id;
  final String title;
  final List<String> songIds;

  const SongCollection({
    required this.id,
    required this.title,
    this.songIds = const [],
  });

  SongCollection copyWith({String? title, List<String>? songIds}) =>
      SongCollection(
        id: id,
        title: title ?? this.title,
        songIds: songIds ?? this.songIds,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'songIds': songIds};

  factory SongCollection.fromJson(Map<String, dynamic> json) => SongCollection(
        id: json['id'] as String,
        title: json['title'] as String,
        songIds: [
          for (final s in (json['songIds'] as List? ?? [])) s as String,
        ],
      );
}

class UserSongsService with ChangeNotifier {
  static const _storageKey = 'user_songs';

  List<ImportedSong> _songs = [];
  List<ImportedChordSheet> _sheets = [];
  List<SongCollection> _collections = [];

  List<ImportedSong> get songs => List.unmodifiable(_songs);
  List<ImportedChordSheet> get sheets => List.unmodifiable(_sheets);
  List<SongCollection> get collections => List.unmodifiable(_collections);

  // Never save an empty fallback over a learner whose data failed to load.
  String? _loadedScope = learnerKey('');

  Future<void> load() async {
    final scope = learnerKey('');
    _loadedScope = null;
    _songs = [];
    _sheets = [];
    _collections = [];
    try {
      // Per learner (learner_scope.dart): a child's imported songs are theirs.
      // Reset first — this also runs on a learner switch.
      final jsonString = await LearnerData.ordered(
        () => LearnerData.read('$scope$_storageKey'),
      );
      if (scope != learnerKey('')) return;
      if (jsonString != null) {
        final map = json.decode(jsonString) as Map<String, dynamic>;
        _songs = [
          // withDerivedMetadata(): songs saved before composer/key/tempo existed
          // have none on disk, and showing a book of blanks would look like the
          // feature is broken rather than like the data predates it. Deriving on
          // load fills them in from the MusicXML that was always there; the next
          // _save() persists the result, so this cost is paid once.
          for (final s in (map['songs'] as List? ?? []))
            ImportedSong.fromJson(s as Map<String, dynamic>)
                .withDerivedMetadata(),
        ];
        _sheets = [
          for (final s in (map['sheets'] as List? ?? []))
            ImportedChordSheet.fromJson(s as Map<String, dynamic>),
        ];
        _collections = [
          for (final c in (map['collections'] as List? ?? []))
            SongCollection.fromJson(c as Map<String, dynamic>),
        ];
      }
      _loadedScope = scope;
    } catch (e) {
      if (scope != learnerKey('')) return;
      if (kDebugMode) debugPrint('[USER_SONGS] load failed: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    if (_loadedScope != learnerKey('')) return;
    try {
      // Key and data before the first await (see ProgressService._save).
      final key = learnerKey(_storageKey);
      final encoded = json.encode({
        'songs': [for (final s in _songs) s.toJson()],
        'sheets': [for (final s in _sheets) s.toJson()],
        'collections': [for (final c in _collections) c.toJson()],
      });
      await LearnerData.save({key: encoded});
    } catch (e) {
      if (kDebugMode) debugPrint('[USER_SONGS] save failed: $e');
    }
  }

  void addSong(ImportedSong song) {
    // Derive here too, so a freshly imported song shows its composer/key/tempo
    // immediately instead of only after the next app start. Callers do not have
    // to know the fields exist.
    _songs = [..._songs, song.withDerivedMetadata()];
    _save();
    notifyListeners();
  }

  void addSheet(ImportedChordSheet sheet) {
    _sheets = [..._sheets, sheet];
    _save();
    notifyListeners();
  }

  /// Replaces a song's notation with freshly recognised [musicXml] (the re-run
  /// OMR flow), re-deriving its metadata. Keeps id/title/attribution and the
  /// retained-image flag. No-op if [id] is unknown.
  void updateSongXml(
    String id,
    String musicXml, {
    ScoreCredits? credits,
  }) {
    var changed = false;
    _songs = [
      for (final s in _songs)
        if (s.id == id)
          () {
            changed = true;
            return s.withMusicXml(musicXml, credits: credits);
          }()
        else
          s,
    ];
    if (!changed) return;
    _save();
    notifyListeners();
  }

  void removeSong(String id) {
    _songs = _songs.where((s) => s.id != id).toList();
    // Drop it from any songbook it was in so no book points at a ghost.
    _collections = [
      for (final c in _collections)
        c.songIds.contains(id)
            ? c.copyWith(songIds: c.songIds.where((s) => s != id).toList())
            : c,
    ];
    // A removed song leaves no retained scan behind.
    unawaited(deleteOmrSource(id));
    _save();
    notifyListeners();
  }

  void removeSheet(String id) {
    _sheets = _sheets.where((s) => s.id != id).toList();
    _save();
    notifyListeners();
  }

  // --- Songbook collections -------------------------------------------------

  /// Create an empty songbook and return it. [id] is provided by callers that
  /// need determinism (tests); otherwise one is derived from the title.
  SongCollection createCollection(String title, {String? id}) {
    final book = SongCollection(
      id: id ?? 'book-${_collections.length}-${title.hashCode}',
      title: title,
    );
    _collections = [..._collections, book];
    _save();
    notifyListeners();
    return book;
  }

  void renameCollection(String id, String title) =>
      _updateCollection(id, (c) => c.copyWith(title: title));

  void removeCollection(String id) {
    _collections = _collections.where((c) => c.id != id).toList();
    _save();
    notifyListeners();
  }

  /// Add a song to a book (no-op if already present, so it can't appear twice).
  void addSongToCollection(String collectionId, String songId) =>
      _updateCollection(
        collectionId,
        (c) => c.songIds.contains(songId)
            ? c
            : c.copyWith(songIds: [...c.songIds, songId]),
      );

  void removeSongFromCollection(String collectionId, String songId) =>
      _updateCollection(
        collectionId,
        (c) => c.copyWith(
          songIds: c.songIds.where((s) => s != songId).toList(),
        ),
      );

  /// Move a song within a book. [newIndex] is the insertion index *after* the
  /// item is removed — the convention of `ReorderableListView.onReorderItem`.
  void reorderCollection(String collectionId, int oldIndex, int newIndex) =>
      _updateCollection(collectionId, (c) {
        final ids = [...c.songIds];
        if (oldIndex < 0 || oldIndex >= ids.length) return c;
        final moved = ids.removeAt(oldIndex);
        ids.insert(newIndex.clamp(0, ids.length), moved);
        return c.copyWith(songIds: ids);
      });

  /// The songs in a book, in order, skipping any whose id no longer resolves.
  List<ImportedSong> songsInCollection(String collectionId) {
    final matches = _collections.where((c) => c.id == collectionId);
    if (matches.isEmpty) return const [];
    final book = matches.first;
    final byId = {for (final s in _songs) s.id: s};
    return [
      for (final id in book.songIds)
        if (byId[id] != null) byId[id]!,
    ];
  }

  void _updateCollection(String id, SongCollection Function(SongCollection) f) {
    var changed = false;
    final next = <SongCollection>[];
    for (final c in _collections) {
      if (c.id == id) {
        changed = true;
        next.add(f(c));
      } else {
        next.add(c);
      }
    }
    if (!changed) return;
    _collections = next;
    _save();
    notifyListeners();
  }
}
