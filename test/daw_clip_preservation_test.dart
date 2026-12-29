import 'dart:typed_data';

import 'package:comet_beat/core/audio/crisp_dsp/time_stretch.dart'
    show StretchQuality;
import 'package:comet_beat/core/audio/daw_project.dart';
import 'package:comet_beat/core/audio/daw_sources.dart' show ScoreSource;
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart' show Score;
import 'package:flutter_test/flutter_test.dart';

const _a = LicensedWork(title: 'A', license: 'CC BY 4.0');
const _b = LicensedWork(title: 'B', license: 'CC BY-SA 4.0');

SampleSource _sample() => SampleSource(Float64List.fromList([0.1, 0.3, 0.2]));

void main() {
  test('ungroup and source edits preserve warp and the authored tempo', () {
    final daw = DawService();
    final score =
        ScoreSource.single(Score.simple(notes: 'c4:q'), quarterMs: 370);
    final clips = daw.timeline.tracks.first.clips;
    clips.addAll([
      Clip(
        source: score,
        credits: ScoreCredits.shared(const [_a, _b]),
        warp: true,
        nativeBpm: 120,
        warpQuality: StretchQuality.deep,
      ),
      Clip(source: _sample()),
    ]);
    daw.groupClips([(track: 0, index: 0), (track: 0, index: 1)]);
    daw.ungroupClips([(track: 0, index: 1)]);
    daw.replaceScoreClipSource(score, score.score);
    final clip = clips.first;
    expect(clip.groupId, isNull);
    expect(clip.warp, isTrue);
    expect(clip.nativeBpm, 120);
    expect(clip.warpQuality, StretchQuality.deep);
    expect(clip.credits, [_a, _b]);
    expect((clip.source as ScoreSource).quarterMs, 370);
  });

  test('freeze and bake update only the active take and preserve credits', () {
    final daw = DawService();
    final other = _sample();
    daw.addClip(other, provenance: _a);
    daw.addTake(0, 0, ScoreSource.single(Score.simple(notes: 'c4:q')));
    final clips = daw.timeline.tracks.first.clips;
    daw.freezeClip(0, 0);
    expect(clips.single.source, isA<SampleSource>());
    expect(clips.single.takes.last, same(clips.single.source));
    final frozen = clips.single.source;
    daw.reverseClip(0, 0);
    daw.resampleClip(0, 0, 2);
    daw.invertClip(0, 0);
    final edited = clips.single.source;
    expect(edited, isNot(same(frozen)));
    expect(clips.single.credits, [_a]);
    daw.selectTake(0, 0, 0);
    expect(clips.single.source, same(other));
    daw.selectTake(0, 0, 1);
    expect(clips.single.source, same(edited));
    final saved = projectFromJson(projectToJson(daw.timeline));
    final reopened = saved.tracks.first.clips.single;
    expect(reopened.credits, [_a]);
    expect(reopened.takes.last, same(reopened.source));
  });

  test('a corrupt earlier take cannot shift the restored selection', () {
    final daw = DawService();
    daw.addClip(_sample());
    daw.addTake(0, 0, _sample());
    final damaged = projectToJson(daw.timeline).replaceFirst(
      '"takes":[',
      '"takes":[{"pcm":"invalid!"},',
    );
    final clip = projectFromJson(damaged).tracks.first.clips.single;
    expect(clip.takes, hasLength(2));
    expect(clip.takeIndex, 1);
    expect(clip.takes[clip.takeIndex], same(clip.source));
    final replacement = _sample();
    final edited = clip.copyWith(source: replacement);
    expect(edited.takes.last, same(replacement));
    expect(clip.takes.last, same(clip.source));
  });

  test('stacked takes retain both sources after the donor is removed', () {
    final daw = DawService();
    daw.addClip(_sample(), provenance: _a);
    daw.addClip(_sample(), provenance: _b);
    expect(daw.stackAsTake(0, 0, 0, 1), isTrue);
    expect(daw.timeline.tracks.first.clips.single.credits, [_a, _b]);
    expect(daw.licenseObligations().requiresShareAlike, isTrue);
  });

  for (final stereo in [false, true]) {
    test('merge deduplicates audible sources (stereo: $stereo)', () {
      final daw = DawService();
      final clips = daw.timeline.tracks.first.clips;
      clips.addAll([
        Clip(source: _sample(), provenance: _a),
        Clip(
          source: stereo
              ? StereoSampleSource(_sample().pcm, _sample().pcm)
              : _sample(),
          credits: ScoreCredits.shared(const [_a, _b]),
        ),
        Clip(
          source: _sample(),
          muted: true,
          provenance: const LicensedWork(title: 'Muted', license: 'Unknown'),
        ),
      ]);
      daw.mergeTrack(0);
      expect(clips.single.credits, [_a, _b]);
      expect(daw.licenseObligations().hasProblem, isFalse);
    });
  }
}
