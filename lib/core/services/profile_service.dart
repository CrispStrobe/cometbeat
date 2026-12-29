// lib/core/services/profile_service.dart
//
// Learner profiles and progress backup.
//
// A profile is a name plus a storage scope (see learner_scope.dart). Switching
// one re-points the scope and reloads the per-learner stores registered via
// [addReloader]. A backup is one profile's learner data as a JSON document;
// restoring always creates a NEW profile, so a restore can never overwrite
// somebody's progress.

import 'dart:convert';

import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/core/services/project_store.dart';
import 'package:comet_beat/core/services/sri_service.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/core/storage/tutorial_history.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One learner on this device.
class LearnerProfile {
  const LearnerProfile({required this.id, required this.name});

  final String id;

  /// The name the learner typed. Empty for the built-in first profile until it
  /// is renamed — the UI shows a localized placeholder then.
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  static LearnerProfile? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    return LearnerProfile(id: id, name: name);
  }
}

class ProfileService with ChangeNotifier {
  static const _profilesKey = 'learner_profiles_v1';
  static const _activeKey = 'learner_active';

  /// `format` of a backup document.
  static const backupFormat = 'cometbeat-learner';
  static const backupVersion = 1;

  // The per-learner keys (un-scoped names). Kept here rather than imported
  // from their owning services so a backup's shape is defined in one place.
  static const _sriKey = 'sri_database';
  static const _progressKey = 'game_progress';
  static const _daysKey = 'practice_days';
  static const _songsKey = 'user_songs';

  List<LearnerProfile> _profiles = const [
    LearnerProfile(id: kDefaultLearnerId, name: ''),
  ];
  String _activeId = kDefaultLearnerId;
  // A profile change includes several storage operations and store reloads.
  // Serialize the entire change separately from the underlying I/O queue.
  final _changes = StorageQueue();
  final List<Future<void> Function()> _reloaders = [];

  List<LearnerProfile> get profiles => List.unmodifiable(_profiles);

  LearnerProfile get active => _profiles.firstWhere(
        (p) => p.id == _activeId,
        orElse: () => _profiles[0],
      );

  /// Registers a per-learner store's reload, run after every profile switch.
  void addReloader(Future<void> Function() reload) => _reloaders.add(reload);

  /// Reads the profile list and points the learner scope at the active one.
  /// Must complete BEFORE any per-learner store loads (main() awaits it).
  Future<void> load() async {
    final (raw, active) = await LearnerData.ordered(
      () async => (
        await LearnerData.read(_profilesKey),
        await LearnerData.read(_activeKey),
      ),
    );
    if (raw != null) {
      final list = [
        for (final e in json.decode(raw) as List<dynamic>)
          LearnerProfile.fromJson(e) ??
              (throw const FormatException('Invalid learner profile')),
      ];
      if (!list.any((p) => p.id == kDefaultLearnerId)) {
        throw const FormatException('Missing default learner');
      }
      _profiles = list;
    }
    if (active != null && _profiles.any((p) => p.id == active)) {
      _activeId = active;
    }
    setLearnerScope(_activeId);
    notifyListeners();
  }

  Map<String, String> _metadata(List<LearnerProfile> list, String active) => {
        _profilesKey: json.encode([for (final p in list) p.toJson()]),
        _activeKey: active,
      };

  Future<void> _activate(String id, {List<LearnerProfile>? profiles}) async {
    final list = profiles ?? _profiles;
    await LearnerData.ordered(() => LearnerData.commit(_metadata(list, id)));
    await _publish(list, id);
  }

  Future<void> _publish(List<LearnerProfile> list, String id) async {
    _profiles = list;
    _activeId = id;
    setLearnerScope(id);
    await Future.wait([for (final reload in _reloaders) reload()]);
    notifyListeners();
  }

  /// Makes [id] the active learner and reloads their data.
  Future<void> switchTo(String id) => _changes.run(() async {
        if (id == _activeId || !_profiles.any((p) => p.id == id)) return;
        await _activate(id);
      });

  String _newId() {
    var n = DateTime.now().microsecondsSinceEpoch;
    while (_profiles.any((p) => p.id == n.toRadixString(36))) {
      n++;
    }
    return n.toRadixString(36);
  }

  /// Adds a learner called [name], starting from nothing, and switches to
  /// them.
  Future<LearnerProfile> add(String name) => _changes.run(() async {
        final profile = LearnerProfile(id: _newId(), name: name.trim());
        await _activate(profile.id, profiles: [..._profiles, profile]);
        return profile;
      });

  Future<void> rename(String id, String name) => _changes.run(() async {
        final updated = [
          for (final p in _profiles)
            p.id == id ? LearnerProfile(id: id, name: name.trim()) : p,
        ];
        await LearnerData.ordered(
          () => LearnerData.commit(_metadata(updated, _activeId)),
        );
        _profiles = updated;
        notifyListeners();
      });

  /// Whether [id] may be deleted: the built-in first profile cannot be (it
  /// owns the un-prefixed keys), and there is always at least one learner.
  bool canDelete(String id) =>
      id != kDefaultLearnerId && _profiles.any((p) => p.id == id);

  /// Deletes learner [id] and everything stored for them.
  Future<void> delete(String id) => _changes.run(() async {
        if (!canDelete(id)) return;
        final remaining = _profiles.where((p) => p.id != id).toList();
        final next = id == _activeId ? kDefaultLearnerId : _activeId;
        await LearnerData.ordered(
          () => LearnerData.delete(id, _metadata(remaining, next)),
        );
        if (next != _activeId) {
          await _publish(remaining, next);
        } else {
          _profiles = remaining;
          notifyListeners();
        }
      });

  /// The active learner's data as a backup document (pretty-printed JSON).
  /// [displayName] is recorded as the backup's name — pass the placeholder the
  /// UI shows when the profile has none of its own.
  Future<String> exportActive({String? displayName}) {
    final owner = active;
    return LearnerData.ordered(() async {
      LearnerData.checkSaved(owner.id);
      final prefs = await SharedPreferences.getInstance();
      final scope = learnerKeyFor(owner.id, '');
      Future<Object?> decoded(String base) async {
        final raw = await LearnerData.read('$scope$base');
        return raw == null ? null : jsonDecode(raw);
      }

      return const JsonEncoder.withIndent(' ').convert({
        'format': backupFormat,
        'version': backupVersion,
        'name': owner.name.isNotEmpty ? owner.name : (displayName ?? ''),
        'exported': DateTime.now().toUtc().toIso8601String(),
        'data': {
          'sri': await decoded(_sriKey) ?? <String, dynamic>{},
          'progress': await decoded(_progressKey) ?? <String, dynamic>{},
          'practiceDays': await decoded(_daysKey) ?? const <String>[],
          'songs': await decoded(_songsKey),
          'projects': await ProjectStore(prefs).backup(scope),
          'tutorialsSeen': (await TutorialHistory.read(scope)).toList()..sort(),
        },
      });
    });
  }

  /// Restores a backup [document] as a NEW learner and switches to them.
  /// Throws [FormatException] if it is not a backup this version can read;
  /// nothing is written in that case.
  Future<LearnerProfile> importAsNew(String document) => _changes.run(() async {
        final Object? root;
        try {
          root = json.decode(document);
        } on FormatException {
          throw const FormatException('not JSON');
        }
        if (root is! Map<String, dynamic> || root['format'] != backupFormat) {
          throw const FormatException('not a CometBeat learner backup');
        }
        final version = root['version'];
        if (version != backupVersion || version is! int) {
          throw const FormatException('unsupported backup version');
        }
        final data = root['data'];
        if (data is! Map<String, dynamic>) {
          throw const FormatException('backup has no data');
        }
        final sri = data['sri'];
        final progress = data['progress'];
        final days = data['practiceDays'];
        final seen = data['tutorialsSeen'];
        if (sri is! Map<String, dynamic> ||
            progress is! Map<String, dynamic> ||
            days is! List<dynamic> ||
            seen is! List<dynamic> ||
            sri.values.any((v) => v is! Map<String, dynamic>) ||
            progress.values.any((v) => v is! Map<String, dynamic>)) {
          throw const FormatException('backup data is malformed');
        }

        final songs = data['songs'];
        final projects = data['projects'];
        if (days.any((day) => day is! String) ||
            seen.any((id) => id is! String) ||
            (songs != null && songs is! Map<String, dynamic>) ||
            (projects != null && projects is! List)) {
          throw const FormatException('Invalid backup collections');
        }
        // Exercise the same decoders used by the stores before writing any keys.
        try {
          for (final item in progress.values) {
            GameProgress.fromJson(item as Map<String, dynamic>);
          }
          for (final item in sri.values) {
            SriItemData.fromJson(item as Map<String, dynamic>);
          }
          if (songs is Map<String, dynamic>) {
            for (final row in songs['songs'] as List? ?? const []) {
              ImportedSong.fromJson(row as Map<String, dynamic>);
            }
            for (final row in songs['sheets'] as List? ?? const []) {
              ImportedChordSheet.fromJson(row as Map<String, dynamic>);
            }
            for (final row in songs['collections'] as List? ?? const []) {
              SongCollection.fromJson(row as Map<String, dynamic>);
            }
          }
        } on TypeError {
          throw const FormatException('Malformed learner record');
        }

        final name = root['name'];
        final profile = LearnerProfile(
          id: _newId(),
          name: name is String ? name.trim() : '',
        );
        String key(String base) => learnerKeyFor(profile.id, base);
        final changes = {
          ..._metadata([..._profiles, profile], profile.id),
          key(TutorialHistory.key):
              jsonEncode(seen.cast<String>().toSet().toList()..sort()),
          key(_sriKey): jsonEncode(sri),
          key(_progressKey): jsonEncode(progress),
          key(_daysKey): jsonEncode(days),
          if (songs != null) key(_songsKey): jsonEncode(songs),
          if (projects is List) ...ProjectStore.restore(key(''), projects),
        };
        await LearnerData.ordered(() => LearnerData.commit(changes));
        await _publish([..._profiles, profile], profile.id);
        return profile;
      });
}
