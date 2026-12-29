import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

/// On Linux and Apple platforms audioplayers writes BytesSource to a
/// temporary file. The OS may have evicted the directory since the last note.
class WavSource extends BytesSource {
  WavSource(super.bytes) : super(mimeType: 'audio/wav');

  @override
  Future<void> setOnPlayer(AudioPlayer player) async {
    try {
      await super.setOnPlayer(player);
    } on PathNotFoundException {
      if (!Platform.isLinux && !Platform.isMacOS && !Platform.isIOS) rethrow;
      // Keep directory lookups off the normal path. Retry once if a missing
      // path interrupted the file write.
      final directory = await getTemporaryDirectory();
      await directory.create(recursive: true);
      await super.setOnPlayer(player);
    }
  }
}
