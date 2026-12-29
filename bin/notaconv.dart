// Flutter-free conversion between tracker modules and editable scores.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/mod/module_convert.dart';
import 'package:comet_beat/core/audio/mod/module_doc.dart';
import 'package:comet_beat/core/audio/mod/module_notation.dart';
import 'package:comet_beat/core/notation/multi_part_export.dart'
    show ensembleToKern;
import 'package:comet_beat/core/notation/music_file.dart';
import 'package:comet_beat/core/notation/written_rhythm.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

const _modules = {
  'mod': ModuleFormat.mod,
  'xm': ModuleFormat.xm,
  's3m': ModuleFormat.s3m,
  'it': ModuleFormat.it,
};

String get _usage => '''
Usage: dart run bin/notaconv.dart <in> <out> [--channel N | --multi] [--steps-per-beat K] [--check-rhythm]
Input: ${musicFileExtensions.join(', ')} or MOD, XM, S3M, IT
Output: xml/musicxml, mxl, mid/midi, abc, krn/kern, mei, mscx/mscz,
        ly/lily/lilypond, brf (Braille), mod, xm, s3m, it
Module to MIDI uses the busiest channel by default. Use --multi for every
sounding channel or --channel N for one (zero based). Other notation outputs
keep every sounding channel unless --channel is specified.
Score to module takes the top voice of each part. The grid defaults to 4
steps per beat. Use tabconv for Guitar Pro output and modconv for modules.
--check-rhythm reopens a score output before writing. Reject changes to part
or bar counts, meter, bar length or note timing by voice. Excludes BRF and
module outputs. Does not compare pitches, tempo, ties or playback order.
''';

void main(List<String> args) {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.write(_usage);
    return;
  }
  try {
    final paths = <String>[];
    int? channel;
    var steps = 4;
    var multi = false;
    var checkRhythm = false;
    for (var i = 0; i < args.length; i++) {
      final arg = args[i];
      switch (arg) {
        case '--channel':
        case '--steps-per-beat':
          final n = ++i < args.length ? int.tryParse(args[i]) : null;
          if (n == null || n < (arg == '--channel' ? 0 : 1)) {
            throw ArgumentError('invalid value for $arg');
          }
          if (arg == '--channel') {
            channel = n;
          } else {
            steps = n;
          }
        case '--multi':
          multi = true;
        case '--check-rhythm':
          checkRhythm = true;
        default:
          if (arg.startsWith('-')) throw ArgumentError('unknown option $arg');
          paths.add(arg);
      }
    }
    if (paths.length != 2) throw ArgumentError('expected input and output');
    final result = convertNotation(
      paths.first,
      File(paths.first).readAsBytesSync(),
      paths.last,
      channel: channel,
      multi: multi,
      checkRhythm: checkRhythm,
      stepsPerBeat: steps,
    );
    File(paths.last).writeAsBytesSync(result);
    stdout.writeln('notaconv: ${paths.last} (${result.length} bytes)');
  } on ArgumentError catch (e) {
    stderr.writeln('notaconv: ${e.message}\n$_usage');
    exitCode = 2;
  } catch (e) {
    stderr.writeln('notaconv: $e');
    exitCode = 1;
  }
}

/// Convert in memory so decoding and validation finish before opening output.
Uint8List convertNotation(
  String input,
  Uint8List bytes,
  String output, {
  int? channel,
  bool multi = false,
  bool checkRhythm = false,
  int stepsPerBeat = 4,
}) {
  if (stepsPerBeat < 1) throw ArgumentError('invalid steps per beat');
  if (channel != null && multi) {
    throw ArgumentError('choose either --channel or --multi');
  }
  final ext = output.split('.').last.toLowerCase();
  final midi = ext == 'mid' || ext == 'midi';
  final module = _modules[ext];
  if (checkRhythm && (module != null || ext == 'brf')) {
    throw ArgumentError('--check-rhythm requires a readable score output');
  }
  final MultiPartScore score;
  List<String>? names;
  double? tempo;
  if (sniffModuleFormat(bytes) != null) {
    if (module != null) throw ArgumentError('use modconv for module output');
    final doc = parseAnyModule(bytes);
    if (doc.channelCount == 0) throw const FormatException('no channels');
    tempo = doc.initialTempo.toDouble();
    if (channel != null || midi && !multi) {
      final ch = channel ?? busiestChannel(doc);
      if (ch < 0 || ch >= doc.channelCount) {
        throw ArgumentError(
          'channel $ch out of range (0..${doc.channelCount - 1})',
        );
      }
      score = MultiPartScore([
        moduleChannelToScore(doc, ch, stepsPerBeat: stepsPerBeat),
      ]);
      names = ['Channel ${ch + 1}'];
    } else {
      final band = moduleToMultiPart(doc, stepsPerBeat: stepsPerBeat);
      score = band.score;
      names = band.partNames;
    }
  } else {
    if (channel != null) throw ArgumentError('--channel needs module input');
    score = decodeMusicFile(input, bytes);
  }
  if (score.parts.isEmpty) throw const FormatException('no parts to write');
  if (module != null) {
    final doc = multiPartToModuleDoc(
      score,
      stepsPerBeat: stepsPerBeat,
      format: module,
    );
    return convertDocTo(doc, module);
  }
  Uint8List checked(Uint8List data) {
    if (!checkRhythm) return data;
    final reopened = decodeMusicFile(output, data);
    if (reopened.parts.length != score.parts.length) {
      throw FormatException(
        'Part count changed from ${score.parts.length} to ${reopened.parts.length}',
      );
    }
    for (final (i, part) in score.parts.indexed) {
      final bar = WrittenRhythm(part).firstChangedBar(reopened.parts[i]);
      if (bar != null) {
        throw FormatException('Rhythm changed in part ${i + 1}, bar $bar');
      }
    }
    return data;
  }

  if (midi) {
    final data = score.parts.length == 1 && !multi
        ? scoreToMidi(score.parts.single, quarterBpm: tempo)
        : multiPartToMidi(score, quarterBpm: tempo);
    return checked(data);
  }
  final text = switch (ext) {
    'xml' ||
    'musicxml' ||
    'mxl' =>
      multiPartToMusicXml(score, partNames: names),
    'abc' => multiPartToAbc(score, partNames: names),
    'krn' || 'kern' => ensembleToKern(score, partNames: names),
    'mei' => multiPartToMei(score, partNames: names),
    'mscx' || 'mscz' => multiPartToMscx(score, partNames: names),
    'ly' ||
    'lily' ||
    'lilypond' =>
      multiPartToLilyPond(score, partNames: names),
    'brf' => multiPartToBraille(score, partNames: names),
    _ => throw ArgumentError('unsupported output .$ext'),
  };
  final data = switch (ext) {
    'mxl' => writeMusicXmlToMxl(text),
    'mscz' => writeMsczFromMscx(text),
    _ => utf8.encode(text),
  };
  return checked(data);
}
