import 'dart:typed_data';

import 'package:comet_beat/core/audio/sf2/sf2.dart' show Sf2Instrument;
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show TrackerInstrument;
import 'package:comet_beat/core/audio/voice_options.dart';
import 'package:comet_beat/core/audio/voice_render.dart';

/// A playback selection, shared by whole renders, live re-plans and practice.
class BandVoice {
  const BandVoice.additive(Instrument instrument)
      : _instrument = instrument,
        _id = null,
        _tracker = null,
        _revision = null;

  factory BandVoice.builtIn(String id) {
    final resolved = resolveVoiceSync(id);
    return resolved.voice == null
        ? BandVoice.additive(resolved.instrument)
        : BandVoice._(id, resolved.voice!, null);
  }

  /// A file or preset may be replaced under the same name. Issue a revision
  /// at selection time, before sending the voice to any render isolates.
  BandVoice.library(String id, TrackerInstrument instrument)
      : this._(id, instrument, ++_nextRevision);

  const BandVoice._(this._id, this._tracker, this._revision)
      : _instrument = null;

  static int _nextRevision = 0;
  final int? _revision;
  final String? _id;
  final Instrument? _instrument;
  final TrackerInstrument? _tracker;

  String get id => _id ?? _instrument!.name;
  String get cacheKey => _revision == null ? id : 'bank#$_revision';

  /// The tracker plays a segment at full velocity. Only those sample zones
  /// need to travel with its render job. Keep the selection's cache identity.
  BandVoice forSegments(Iterable<Segment> segments) {
    final bank = _tracker;
    if (bank is! Sf2Instrument) return this;
    final keys = segments.expand((s) => s.freqs).map(segmentMidi);
    return BandVoice._(_id, bank.forKeys(keys), _revision);
  }

  Float64List render(List<Segment> segments, int sampleRate) {
    final tracker = _tracker;
    if (tracker == null) {
      return renderSegmentsRaw(
        segments,
        sampleRate: sampleRate,
        timbre: timbreFor(_instrument!),
      );
    }
    return renderTimedSegments(segments, tracker, sampleRate: sampleRate);
  }
}
