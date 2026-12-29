import 'dart:convert';

import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One record per learner so restoring tutorial state can share the same
/// transaction as their progress, projects and profile.
abstract final class TutorialHistory {
  static const key = 'tutorials_v1';

  /// Read inside the learner storage queue. Old installs have one bool per
  /// game. Retire only that learner's flags after checking the new copy.
  static Future<Set<String>> read(String scope) async {
    final record = '$scope$key';
    final stored = await LearnerData.read(record);
    if (stored != null) {
      return (jsonDecode(stored) as List).cast<String>().toSet();
    }
    final prefs = await SharedPreferences.getInstance();
    final prefix = '${scope}tutorial_seen_';
    final old = prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    final seen = {
      for (final k in old)
        if (prefs.getBool(k) ?? false) k.substring(prefix.length),
    };
    if (old.isNotEmpty) {
      final value = jsonEncode(seen.toList()..sort());
      await LearnerData.commit({record: value});
      if (await LearnerData.read(record) != value) {
        throw StateError('Tutorial migration verification failed');
      }
      for (final k in old) {
        await prefs.remove(k);
      }
    }
    return seen;
  }

  /// Returns true only for the first visit, even for simultaneous opens.
  static Future<bool> markSeen(String gameId) => _change(gameId, true);

  static Future<void> reset(String gameId) async {
    await _change(gameId, false);
  }

  static Future<bool> _change(String gameId, bool value) {
    final scope = learnerKey('');
    return LearnerData.ordered(() async {
      final seen = await read(scope);
      if (!(value ? seen.add(gameId) : seen.remove(gameId))) return false;
      await LearnerData.commit(
        {'$scope$key': jsonEncode(seen.toList()..sort())},
      );
      return true;
    });
  }
}
