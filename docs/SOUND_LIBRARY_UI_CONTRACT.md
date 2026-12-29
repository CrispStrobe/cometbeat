# Sound Library browser

## Entry points

With Studio tools enabled, open the folder on Home to browse **Your music**.
Projects and Templates can change the active project. Instruments and Samples
use the same `InstrumentLibraryStore` as the editors. The Catalog tab loads
the sound collections when opened and keeps the license filters available.
A sample added there appears under Samples with its original rate and source.

Advanced Tracker opens `showMyInstrumentsSheet` from the instrument pool and
the channel voice menu. A pool pick sets the active instrument for new notes.
A channel pick changes that channel and leaves the pool selection alone.
Both destinations use the same assignment function for library voices and
SoundFont presets. The shared picker exposes the catalog, file import,
the music library, Mod Archive, SoundFonts and sound creation tools.

## Saved chains and dragging

Home’s **Saved chains** tab lists presets saved from any effects rack. The
copy button puts the complete chain text on the clipboard, including bypassed
stages. Open a rack to save, apply or delete a preset. Saving a chain omits
automation, so the picker warns when the current rack contains automation.

At widths of 1,100 logical pixels or more, open **Saved chains** in the Audio
Editor or **Sound Library** in Advanced Tracker. The browser sits beside the
editor. Drag a chain onto a lane or channel header to replace its effects.
Tracker also accepts a voice on a channel header. Undo restores the previous
voice and any explicit instrument assignments in the song’s patterns.
Moving away before releasing cancels the drop. Phones keep the rack and
channel pickers.

## Platform support

Local SF2 files work in the browser. SF3 also needs a Vorbis decoder. The
installed app can cache General MIDI downloads and persist SoundFont preset
references. On web the picker explains the download limit and offers a local
file. Samples remain available on web. SFZ sample-set installation requires
the installed app.

## The engine surface (all in `lib/core/audio/`, stable)

### 1. Built-in procedural voices — `tracker_engine.dart`
- `kTrackerInstruments : List<InstrumentOption>` supplies the built-in voices.
- `InstrumentOption { String id; TrackerInstrument Function() build; SoundCategory get category; }`
  — `build()` is cheap (no synthesis until `renderChannel`).
- `soundLibraryByCategory() : Map<SoundCategory, List<InstrumentOption>>` — the
  entries grouped for the browser. Iterate `SoundCategory.values` for section order.
- `enum SoundCategory { tonal, plucked, chiptune, drum, recorded }` +
  `soundCategoryOf(TrackerInstrument)` (classify a built instrument).

### 2. Bundled CC0 samples — `sound_library.dart`
- `kBundledPercussion : List<BundledSampleInfo>` — the VCSL CC0 one-shots.
- `BundledSampleInfo { id, assetPath, category, baseMidi }`.
- Build one (app reads the asset bytes first):
  ```dart
  final data = await rootBundle.load(info.assetPath);
  final inst = bundledSampleInstrument(info, data.buffer.asUint8List());
  ```
  `assets/sounds/percussion/` is already registered in `pubspec.yaml`.

### 3. SoundFont (GM) instruments — `sf2/sf2.dart` + `sf2/sf2_remote.dart`
- Parse (bytes already in hand): `Sf2SoundFont.parse(bytes)` →
  `.presets : List<Sf2Preset>` (each `{name, bank, program, zones}`) and
  `.samples`.
- Build a playable key-split voice: `sf2InstrumentFromPreset(sf, preset, id: '…')`
  → `Sf2Instrument` (a `TrackerInstrument`).
- On-demand download (avoids bundling ~140 MB):
  ```dart
  final sf = await downloadSoundFont(kFluidR3Gm, fetch: myHttpGet, cache: myCache);
  ```
  - `fetch` = `Future<Uint8List> Function(Uri)` — back with `http` (you already
    added `http` for the score library).
  - `cache` = implement `SoundFontCache` with `path_provider` (read/write by id).
  - The permissive-license gate runs BEFORE fetching; confirm the ~140 MB size
    with the user first (`kFluidR3Gm.approxBytes`). Show `kFluidR3Gm.attribution`
    in the Sources & credits screen (MIT).

## Audition and assignment

- **Audition:** build the instrument and render a short preview note, then play it
  on your existing sample-preview loop player (the `_samplePreview` you added for
  "A4 load+preview WAV"):
  ```dart
  final buf = inst.renderChannel(
    [const TrackerCell(midi: 60), TrackerCell.empty, TrackerCell.empty, TrackerCell.empty],
    const TrackerTiming(rows: 4, stepsPerBeat: 2),
  ); // Float64List → your preview player
  ```
- **Assign to a slot:** add the built instrument to the song's pool and point the
  channel/active instrument at it — reuse the paths you already have
  (`setChannelInstrument` / the instrument panel's `TrackerSong.instruments` +
  `TrackerCell.instrument` / `copyInstrument`). A bundled/SF2 instrument is just a
  `TrackerInstrument`, so it drops into the pool like any other.

## Picker behavior and verification

- `test/catalog_browse_sheet_test.dart` covers the project browser, scoped
  catalog, installation and the return to Samples. It injects a content source
  and a short generated WAV so the test needs no network.
- `test/my_instruments_sheet_test.dart` checks voice previews, sample rates,
  category filters and the built-in list after creating an effect.
- `test/advanced_tracker_screen_test.dart` checks assignment to a pool or
  channel and the current song's export credits.
- `test/sound_browser_dock_test.dart`, `test/daw_browser_drop_test.dart` and
  `test/tracker_browser_drop_test.dart` exercise drag targets, cancellation,
  saved chain updates, undo and phone controls.
- `test/fx_preset_transfer_test.dart` saves and reloads one chain across
  Tracker, Loop Studio, Tab and Score, including a bypassed effect and a
  fractional gain. It reopens Tab and checks Score’s MusicXML output.
- `test/soundfont_sheet_test.dart` passes a local fixture and a fake download
  function. Passing `download: null` exercises the local-file-only UI.

## SoundFont sheet

`showSoundFontSheet` returns the chosen `TrackerInstrument` or null on cancel.
The shared picker calls it when a host provides `onSoundFontSelected`.

- Handles `.sf2` directly and `.sf3` via the platform glint Vorbis decoder
  (auto-selected); a compressed font on a platform with no decoder shows a
  friendly in-sheet error (mentions `.sf2`) rather than failing.
- File pick is `file_selector` (`.sf2`/`.sf3`); audition renders middle C through
  the ambient `AudioService` (a no-op if none is provided).
- Returns the full **key/velocity-split** GM voice as a plain `TrackerInstrument`,
  so it drops into `TrackerSong.instruments` like any other sound.
- **Headless facade** (if you want to skip the sheet UI):
  `lib/core/audio/sf2/soundfont_loader.dart` — `loadSoundFont(bytes)` →
  `LoadedSoundFont` (`.presets`), `soundFontInstrument(loaded, preset)`,
  `soundFontPresetLabel(preset)`.
- Tests: `test/soundfont_loader_test.dart` (facade + real-font dev check) and
  `test/soundfont_sheet_test.dart` (widget flow) are the pattern.

## Related engine APIs

- `tracker_instrument_codec.dart` provides `instrumentToJson`,
  `instrumentFromJson` and their string variants for embedded voices.
  Check `isSerializableInstrument` before storing a voice.
- `resolveSavedVoice` reopens a SoundFont reference on supported platforms
  or returns the embedded instrument at the engine playback rate.
- `renderDrum` in `synth.dart` renders the eight `Drum` voices.
- `moduleDocFromSong(song)` preserves a sample's waveform and effect column
  for the module converters in `tracker_song_module.dart`.
