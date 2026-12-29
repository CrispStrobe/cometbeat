// Batch SFZ-instrument installer — for a catalog SFZ instrument (dozens/hundreds
// of samples), fetch the `.sfz`, download its ENTIRE sample tree from HF, cache
// it on disk (under $HOME/.cache/comet_beat/instruments/<id>/, which the
// Downloads manager surfaces + can free), and load it into a playable voice.
//
// dart:io only (the cache is a real directory tree); the web stub reports
// unsupported. Native builds can reopen installed WAV and glint-backed
// FLAC instruments by cache ID without another catalog request.
export 'instrument_installer_stub.dart'
    if (dart.library.io) 'instrument_installer_io.dart';
export 'instrument_installer_types.dart';
