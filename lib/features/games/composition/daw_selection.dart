import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/services/daw_service.dart';

/// Filters stale clip indices against the current timeline at command time.
/// An undo or a split can invalidate a previously selected index.
class DawSelection {
  final clips = <DawClipTarget>{};
  final tracks = <int>{};

  bool valid(DawTimeline timeline, DawClipTarget target) =>
      target.track >= 0 &&
      target.track < timeline.tracks.length &&
      target.index >= 0 &&
      target.index < timeline.tracks[target.track].clips.length;

  List<DawClipTarget> targets(DawTimeline timeline) =>
      clips.where((target) => valid(timeline, target)).toList();

  int? singleLane(DawTimeline timeline) {
    final lanes = targets(timeline).map((clip) => clip.track).toSet();
    return lanes.length == 1 ? lanes.single : null;
  }

  bool split(
    DawTimeline timeline,
    bool Function(DawClipTarget) canSplit,
    void Function(DawClipTarget) apply,
  ) {
    // Split high indices first to avoid shifting the remaining targets.
    final selected = targets(timeline).where(canSplit).toList()
      ..sort((a, b) => b.index.compareTo(a.index));
    selected.forEach(apply);
    return selected.isNotEmpty;
  }

  bool nudge(DawService daw, double ms) {
    final selected = targets(daw.timeline);
    if (selected.isEmpty) return false;
    daw.nudgeClips(selected, ms);
    return true;
  }
}
