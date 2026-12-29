// Inspect the same performed pass as Score Workshop without rendering audio.
import 'dart:convert';
import 'dart:io';

import 'package:comet_beat/core/audio/score_schedule.dart';
import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/features/workshop/workshop_playhead.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

const _usage = '''
Usage: dart run bin/mus.dart schedule <score> [options]
  --speed 0.5|0.75|1    Workshop playback speed (default 1)
  --mute PART           Silence a part by number, starting at 1. Repeatable.
  --loop NOTE[..NOTE]   One pass from the first onset to the last release
  --count-in            Include Workshop's initial count-in in firstPassSeconds

Read a score with the notation reader and print JSON to stdout. Run without
--loop first to see the note addresses. Each is part:bar:voice:note, all
one-based. Rests do not count. A chord counts once. Repeats reuse addresses.
Example: dart run bin/mus.dart schedule duet.mxl --loop 1:2:1:1..1:3:1:2 --mute 1

Cursor seconds and audio milliseconds start at music zero, after any count-in.
''';

void main(List<String> args) {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.write(_usage);
    return;
  }
  try {
    stdout.writeln(jsonEncode(scheduleReport(args)));
  } on ArgumentError catch (e) {
    stderr.writeln('schedule: ${e.message}\n$_usage');
    exitCode = 2;
  } catch (e) {
    stderr.writeln('schedule: $e');
    exitCode = 1;
  }
}

Map<String, Object> scheduleReport(List<String> args) {
  String? path;
  var speed = 1.0;
  var countIn = false;
  final muted = <int>{};
  final loop = <String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    String value() {
      if (++i >= args.length) throw ArgumentError('missing value for $arg');
      return args[i];
    }

    switch (arg) {
      case '--speed':
        final n = double.tryParse(value());
        if (n == null || !const [0.5, 0.75, 1.0].contains(n)) {
          throw ArgumentError('choose --speed 0.5, 0.75 or 1');
        }
        speed = n;
      case '--count-in':
        countIn = true;
      case '--mute':
        final part = int.tryParse(value());
        if (part == null || part < 1) {
          throw ArgumentError('--mute expects a part number starting at 1');
        }
        muted.add(part - 1);
      case '--loop':
        final endpoints = value().split('..');
        final address = RegExp(r'^[1-9]\d*(:[1-9]\d*){3}$');
        if (loop.isNotEmpty ||
            endpoints.length > 2 ||
            !endpoints.every(address.hasMatch)) {
          throw ArgumentError('use --loop NOTE or --loop NOTE..NOTE once');
        }
        loop.addAll(endpoints);
      default:
        if (arg.startsWith('-')) throw ArgumentError('unknown option $arg');
        if (path != null) throw ArgumentError('expected one input score');
        path = arg;
    }
  }
  if (path == null) throw ArgumentError('expected an input score');
  final score = decodeMusicFile(path, File(path).readAsBytesSync());
  if (muted.any((i) => i >= score.parts.length)) {
    throw ArgumentError('expected a part in 1..${score.parts.length}');
  }
  return playbackReport(
    score.parts,
    speed: speed,
    mutedParts: muted,
    loopIds: loop,
    countIn: countIn,
  );
}

Map<String, Object> playbackReport(
  List<Score> parts, {
  double speed = 1,
  Set<int> mutedParts = const {},
  Set<String> loopIds = const {},
  bool countIn = false,
}) {
  // An importer can reuse an id in another part or generate no ids at all.
  // The scheduler supplies ids for anonymous notes on its playback copy.
  final positions = <(int, int, int), Map<String, String>>{};
  final missing = {...loopIds};
  String address(int part, PlaybackNote note) {
    final key = (part + 1, note.measureIndex + 1, note.voice + 1);
    final notes = positions.putIfAbsent(key, () => {});
    return notes.putIfAbsent(note.elementId, () {
      final id = '${key.$1}:${key.$2}:${key.$3}:${notes.length + 1}';
      missing.remove(id);
      return id;
    });
  }

  final plan = scheduleScore(
    parts,
    speed: speed,
    mutedParts: mutedParts,
    loopIds: loopIds,
    cursorId: address,
  );
  if (missing.isNotEmpty) {
    throw ArgumentError('unknown loop note: ${missing.join(', ')}');
  }
  final lead = countIn
      ? WorkshopPlayhead.countInLength(
          quarterBpm: plan.quarterBpm,
          beats: plan.meter.beats,
          beatUnit: plan.meter.beatUnit,
          speed: speed,
        )
      : 0.0;
  final cursor = plan.schedule
    ..sort((a, b) {
      final order = a.start.compareTo(b.start);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
  return {
    'speed': speed,
    'looping': plan.looping,
    'initialMeter': '${plan.meter.beats}/${plan.meter.beatUnit}',
    'initialQuarterBpm': plan.quarterBpm * speed,
    'countInSeconds': lead,
    'musicSeconds': plan.endSeconds,
    'firstPassSeconds': lead + plan.endSeconds,
    'cursor': [
      for (final event in cursor)
        {
          'note': event.id,
          'startSeconds': event.start,
          'endSeconds': event.end,
        },
    ],
    'parts': [
      for (final (index, stems) in plan.stemsByPart.indexed)
        {
          'part': index + 1,
          'instrument': parts[index].metadata.instrument,
          'muted': mutedParts.contains(index),
          'stems': [for (final stem in stems) _attacks(stem)],
        },
    ],
  };
}

List<Map<String, Object>> _attacks(ScoreStem stem) {
  var start = 0;
  final attacks = <Map<String, Object>>[];
  for (final strike in stem) {
    if (strike.midis.isNotEmpty) {
      attacks.add({
        'startMs': start,
        'durationMs': strike.ms,
        'midi': strike.midis,
        'stroke': strike.stroke.name,
        'gain': strike.gain,
        'skipMs': strike.skipMs,
        'trimMs': strike.trimMs,
      });
    }
    start += strike.ms;
  }
  return attacks;
}
