import 'dart:convert';

import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/project/project_codec.dart';
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Project lists contain only metadata, even for audio-heavy sessions.
class SavedProject {
  const SavedProject(this.name, this.savedAtMs);
  final String name;
  final int savedAtMs;
  Map<String, Object> toJson() => {'name': name, 'at': savedAtMs};

  static SavedProject? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    if (name is! String || name.isEmpty) return null;
    final at = raw['at'];
    return SavedProject(name, at is num && at.isFinite ? at.toInt() : 0);
  }
}

/// One small index and one independently replaceable document per project.
/// Capture the scope before queueing each operation, including lazy migration.
class ProjectStore {
  ProjectStore(this._prefs);
  final SharedPreferences _prefs;
  static const maxProjects = 30;
  static String get _scope => learnerKey('');
  static String _index(String scope) => '${scope}project_index_v2';
  static String _key(String scope, String name) => '${scope}project_v2:$name';
  static int _newest(SavedProject a, SavedProject b) =>
      b.savedAtMs.compareTo(a.savedAtMs);

  static String _encode(List<SavedProject> entries) =>
      jsonEncode([for (final saved in entries) saved.toJson()]);

  /// Restore the version-1 backup shape into a new scope in one transaction.
  static Map<String, String> restore(String scope, List<dynamic> rows) {
    // Preserve opaque tracks and future project versions. Only the envelope
    // must be valid JSON. Legacy migration can still recover damaged payloads.
    for (final row in rows) {
      final payload = row is Map ? row['p'] : null;
      if (payload is! String || jsonDecode(payload) is! Map) {
        throw const FormatException('Invalid project payload');
      }
    }
    return _records(scope, rows);
  }

  static Map<String, String> _records(String scope, List<dynamic> rows) {
    final changes = <String, String>{};
    final entries = <SavedProject>[];
    for (final row in rows) {
      final saved = SavedProject.fromJson(row);
      if (saved == null ||
          row['p'] is! String ||
          changes.containsKey(_key(scope, saved.name))) {
        throw const FormatException('Invalid saved project');
      }
      entries.add(saved);
      changes[_key(scope, saved.name)] = row['p'] as String;
    }
    changes[_index(scope)] = _encode(entries..sort(_newest));
    return changes;
  }

  Future<List<SavedProject>> _list(String scope) async {
    var index = await LearnerData.read(_index(scope));
    final legacyKey = '${scope}projects_v1';
    final legacy = _prefs.getString(legacyKey);
    if (legacy != null) {
      await _migrate(scope, legacyKey, legacy, existingIndex: index);
      index ??= await LearnerData.read(_index(scope));
    }
    if (index == null) return [];
    return [
      for (final row in jsonDecode(index) as List)
        SavedProject.fromJson(row) ??
            (throw const FormatException('Invalid project index')),
    ];
  }

  // A crash between publishing the index and retiring the preference leaves
  // both copies. Verify the committed copy on retry without replaying old
  // saves over newer edits. Keep ambiguous sources available for recovery.
  Future<void> _migrate(
    String scope,
    String legacyKey,
    String legacy, {
    required String? existingIndex,
  }) async {
    final Object? rows;
    try {
      rows = jsonDecode(legacy);
    } on FormatException {
      return;
    }
    if (rows is! List) return;
    final valid = rows
        .where(
          (row) => SavedProject.fromJson(row) != null && row['p'] is String,
        )
        .toList();
    final changes = _records(scope, valid);
    if (existingIndex == null) {
      await LearnerData.commit(changes);
    } else if (changes[_index(scope)] != existingIndex) {
      return;
    }
    if (valid.length == rows.length) {
      for (final entry in changes.entries) {
        if (await LearnerData.read(entry.key) != entry.value) {
          if (existingIndex != null) return;
          throw StateError('Project migration verification failed');
        }
      }
      await _prefs.remove(legacyKey);
    }
  }

  /// Called from inside the backup transaction.
  Future<List<Map<String, Object>>> backup(String scope) async {
    final result = <Map<String, Object>>[];
    final entries = await _list(scope);
    if (_prefs.containsKey('${scope}projects_v1')) {
      throw const FormatException('Legacy project recovery required');
    }
    for (final item in entries) {
      final json = await LearnerData.read(_key(scope, item.name));
      if (json == null) throw StateError('Missing project: ${item.name}');
      result.add({...item.toJson(), 'p': json});
    }
    return result;
  }

  Future<List<SavedProject>> list() {
    final scope = _scope;
    return LearnerData.ordered(() => _list(scope));
  }

  Future<SavedProject?> find(String name) async =>
      (await list()).where((e) => e.name == name).firstOrNull;

  Future<List<SavedProject>> save(String name, Project project, {int? nowMs}) {
    final scope = _scope;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return list();
    final payload = projectToJsonString(project);
    final item =
        SavedProject(trimmed, nowMs ?? DateTime.now().millisecondsSinceEpoch);
    return LearnerData.ordered(() async {
      final entries = await _list(scope);
      entries.removeWhere((s) => s.name == trimmed);
      entries.insert(0, item);
      // A clock correction must never cause the cap to evict this save.
      final kept = entries.take(maxProjects).toList()..sort(_newest);
      await LearnerData.commit({
        _key(scope, trimmed): payload,
        _index(scope): _encode(kept),
        for (final removed in entries.skip(maxProjects))
          _key(scope, removed.name): null,
      });
      return kept;
    });
  }

  Future<List<SavedProject>> delete(String name) {
    final scope = _scope;
    return LearnerData.ordered(() async {
      final entries = await _list(scope);
      entries.removeWhere((s) => s.name == name);
      await LearnerData.commit(
        {_index(scope): _encode(entries), _key(scope, name): null},
      );
      return entries;
    });
  }

  Future<bool> rename(String from, String to) {
    final target = to.trim();
    final scope = _scope;
    return LearnerData.ordered(() async {
      if (target.isEmpty || target == from) return false;
      final entries = await _list(scope);
      final index = entries.indexWhere((s) => s.name == from);
      if (index < 0 || entries.any((s) => s.name == target)) return false;
      final json = await LearnerData.read(_key(scope, from));
      if (json == null) return false;
      entries[index] = SavedProject(target, entries[index].savedAtMs);
      await LearnerData.commit({
        _index(scope): _encode(entries),
        _key(scope, target): json,
        _key(scope, from): null,
      });
      return true;
    });
  }

  Future<Project?> open(String name) {
    final scope = _scope;
    return LearnerData.ordered(() async {
      if (!(await _list(scope)).any((s) => s.name == name)) return null;
      final json = await LearnerData.read(_key(scope, name));
      return json == null ? null : projectFromJsonString(json);
    });
  }
}
