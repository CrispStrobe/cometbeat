import 'dart:io';

/// The FFI plugin is a separate shared library on CMake targets. Use the
/// installed bundle path on desktop, and the APK loader on Android.
String? get bundledGlintLibrary {
  if (Platform.isAndroid) return 'libglint_vorbis.so';
  if (Platform.isLinux) {
    return '${File(Platform.resolvedExecutable).parent.path}/lib/libglint_vorbis.so';
  }
  if (Platform.isWindows) {
    return '${File(Platform.resolvedExecutable).parent.path}\\glint_vorbis.dll';
  }
  return null;
}

/// Prefer the app's plugin over standalone installations. Apple builds
/// normally expose the plugin symbols through DynamicLibrary.process().
Iterable<String> glintLibraryCandidates() sync* {
  final bundled = bundledGlintLibrary;
  if (bundled != null) yield bundled;
  if (Platform.isMacOS) {
    yield 'libglint_vorbis.dylib';
    yield 'glint_vorbis.framework/glint_vorbis';
    yield 'libglint.dylib';
    yield 'glint.framework/glint';
  } else if (Platform.isIOS) {
    yield 'glint_vorbis.framework/glint_vorbis';
    yield 'glint.framework/glint';
  } else if (Platform.isAndroid || Platform.isLinux) {
    if (Platform.isLinux) yield 'libglint_vorbis.so';
    yield 'libglint.so';
  } else if (Platform.isWindows) {
    yield 'glint_vorbis.dll';
    yield 'glint.dll';
  }
}
