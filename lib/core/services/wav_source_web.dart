import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// The web player accepts a data URI for generated audio.
class WavSource extends UrlSource {
  WavSource(Uint8List bytes)
      : super('data:audio/wav;base64,${base64Encode(bytes)}');
}
