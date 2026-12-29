# CometBeat work plan

[Curriculum and game tasks](docs/PLAN.md) · [History and archived design notes](docs/HISTORY.md)

## Release and upgrade checks

- [ ] **R0** Install CometBeat 1.0.4 (12) from TestFlight on iPhone, iPad and Mac. Check an upgrade from build 11 with existing songs and learner profiles.
- [ ] **R1** After adoption of 1.0.4 or newer, switch Ze Bellas to `ZeBellas-mp3.sfz` in music-db. Stage referenced samples, re-emit the catalog and check unauthenticated downloads. Sweep all keys with `bin/rendersong.dart` and compare onsets with WAV to within one frame.
- [ ] **R2 / T2** Exercise OMR on a real iPhone and an Apple silicon Mac with the same score image. Check that the signed native libraries load and the recognized notes open in Workshop.
- [ ] Before the April 2027 SDK cutoff, run both Apple release workflows with Xcode 27 and a fresh build number. Verify the simulator launch and retire the Xcode 26 fallback.
- [ ] **R3** Test a neural narration voice in a TestFlight lesson on macOS. If it falls back to the device voice, check `tool/bundle_macos_tts.sh` and verify the signed libraries.
- [ ] **Storage upgrade** On iOS, Android and web with existing profiles, upgrade, switch learners, open a large project and restore a backup. Verify songs, stars, review data, days, tutorial flags and audio after a cold restart. Repeat with low disk space or browser quota.
- [ ] **File delivery** On iPhone and iPad, open a multi-part score in another app, cancel the picker and check share-sheet fallback. Check that the iPad popover stays anchored.
- [ ] **T1** Trial a Flutter SDK upgrade in a clean workspace. Check constraints for flutter_soloud, sqlite3, xml, intl and web. Update workflow pins together, run the full suite, build web and macOS, and dry-run both store releases.
- [ ] Before enabling WebAssembly, verify that the selected `flutter_tts` version passes Flutter's Wasm dry run. Test device voice enumeration and narration in the browser.
- [ ] **B1** When the backups volume is available, inspect the staged Advanced Tracker screen and test in `../mus-tracker-ux`. Compare the drum-kit and tab bridges at `f675d514` with current interop. Preserve unique behavior and run tracker, advanced tracker and module tests before deciding whether to merge.
- [ ] **B2** Before reusing the profiling harness at `67b0c51d`, have its Workshop check observe the editor's play and stop controls. Run a four-editor profile on an idle Mac before deciding whether to retain the harness.
- [ ] **B2** Check provenance and redistribution terms for `Gubbledenut/ABC_TuneBooks` and `econrad003/music-abc` before considering either for the catalog. Keep the references in `e7405cc2` available when retiring `feature/asset-catalog`.

## Practice, performance and real devices

- [ ] Check A4 at 415, 440 and 465 Hz with a calibrated input. Try all three tolerance bands, a semitone boundary, silence and an octave jump. Check the tuner dialog at large text sizes in English and German.
- [ ] On a device, play short Play Along loops with recorded stems and synthesized backing. Listen for gaps, clicks or drift over ten passes. Clear the loop mid-note, stop during a seek and repeat with the synth at 50% and 75% tempo.
- [ ] On iOS, Android and web, try the tuner with speakers and headphones. Check that the selected string plays at the calibrated pitch, the trace excludes speaker feedback and listening resumes only when appropriate. Try Stop, muting, switching apps and leaving the tuner during playback.
- [ ] On phones, desktop and web, select an external microphone in the tuner and verify that Play Along uses it. Deny permission, switch to system default, unplug during a take and reconnect. Check that an interrupted take awards no stars and note any silent rerouting by the platform.
- [ ] Measure low-string accuracy and processing time on a phone before offering bass tunings. Include E1 and B0 at 415 Hz calibration.

Use the [stem separation guide](docs/STEM_SEPARATION.md) and `test/practice/real_song_probe_test.dart` with a frame-aware glint build. Measure physical footprint at each stage.

- [ ] **P1** Expose `segment_seconds` in the CrispASR separator session, update the binding and shorten mobile segments. Keep Mini-BS-RoFormer below 1 GB on six minutes of audio and within 1 dB SDR of the baseline.
- [ ] **P2** Check the large-block cache on iOS. Expose incremental decoding in glint, update native and WASM builds and decode in blocks in `practice_song_split_io.dart`. Target an htdemucs peak below 0.9 GB without allocator flags.
- [ ] **P3** On iOS, measure additional physical memory during six minutes of sing-along with a mapped vocal stem. Check both DIO and a cached CREPE model against 100 MB. Verify sustained notes across three-second boundaries and reset during transcription.
- [ ] **P4** Split a six-minute MP3 on iPhone or iPad. Play, loop and slow to 50%. Check that an eleven-minute import shows `PracticeSongTooLong` and the OS keeps the app running.
- [ ] **P5** After CrispASR #568, compare Metal vocals against CPU output. Include a licensed sung multitrack in the evaluation and collect timings on an idle host.
- [ ] **H1** Test 96 bars of streamed band audio on a phone. Jump, loop, mute, change tempo and style, then cycle keys. Switch both roles between a synth, a large SoundFont and an installed SFZ bank. Measure peak memory and check for clicks, gaps, delayed muting and highlight drift.
- [ ] Test melody search with a hummed opening in another key. Check pitch stability on cello and guitar strings, chord guesses on strums, and microphone release on cancel.
- [ ] Tune [speaker echo cancellation](docs/AEC_TIER3B.md) on iOS and Android. Compare double-talk detection, residual suppression and adaptive learning rate on a 1024-sample block. Keep changes opt-in until measured.

## Workstation and project editing

- [ ] **H4 / WS-X5** Run the Tracker MIDI picker on iOS, Android, macOS, Windows, Linux and a Web MIDI browser. Record a held note, unplug while holding it, reconnect the same port and record again. Check virtual ports where available and verify permissions.
- [ ] **WS-X5** Reproduce the Score MIDI regression on a physical controller. Enter a chord in the active part, undo the last pitch and check suppression during playback and Select mode.
- [ ] **WS-X5** Audition MIDI step entry with swing on a physical controller in Loop Studio. Check input when switching to a drum track and reconnecting from a pitched track.
- [ ] **WS-X5** Use a physical controller to create a Score clip from the Audio Editor and edit existing Score and Tracker clips. Check that Send preserves the intended lane, clip start and trim. Check Tracker cancellation and undo.
- [ ] When a Kaggle batch CPU slot is available, confirm access to the Flutter 3.44.4 runtime dataset, submit the offline MIDI runner and inspect the analysis and test logs. [Runtime input](https://www.kaggle.com/datasets/chr1s4/cometbeat-flutter-3444-offline-cpu) · [Test snapshot](https://www.kaggle.com/datasets/chr1s4/cometbeat-midi-check-inputs)
- [ ] **S2** Check microphone recording, the count-in and live section transitions at 137 BPM on a device in [3/4 and 6/8](docs/LOOP_METER.md). Compare the last played beat with the exported WAV.

## Score and tab

- [ ] On a phone, open a four-voice score from [Project tracks](docs/NOTATION_COVERAGE.md#updating-a-project-track). Change a pitch, update the track and reopen the saved project. Compare playback and lyrics with the source. Check that changing the meter leaves the track intact and that Undo allows another update.
- [ ] Check the [ensemble layout](docs/NOTATION_COVERAGE.md#ensemble-layout) on a device with a braced piano part, a cue staff and a page break. Compare the Workshop canvas, exported PDF and reopened MusicXML after moving a staff and undoing the move.
- [ ] Reopen a two-part MSCZ on a device and check part names and non-ASCII lyrics. Compare it with the original after converting through [the CLI](docs/NOTATION_COVERAGE.md#check-a-conversion).
- [ ] Check on a touch device that selecting a continuation in the second voice highlights every piece and loops the full note. Verify that the inspector can clear an imported partial chord tie.
- [ ] Reopen a [score clip with an external SoundFont](docs/WORKSHOP_PARITY.md#playing-a-score-in-the-audio-editor) on a device without the bank. Check the saved audio, edit a note and reassign the instrument after loading the bank. Verify the edited note and timing after a second save.
- [ ] Use a platform screen reader to navigate Browse score by part, bar, voice and note. Check focus after changing parts and returning to the staff. Verify note and accidental pronunciation in English and German.
- [ ] **SE-C1 / C5** Audition a saved two-voice score with the [built-in cello](docs/WORKSHOP_PARITY.md#playing-a-score) on a device. Listen for the change from pizzicato to arco, connected slurs and the timing of tremolos and ornaments. Start a loop halfway through a sustained pluck and listen for clicks or a second attack. Check both voices after undo and reload.
- [ ] **SE-C6** [Share a duet](docs/WORKSHOP_PARITY.md#sharing-a-score) between two devices through their offline file pickers. Open both credit links after reconnecting and check that each leads to the correct source.
- [ ] Evaluate [tab labeling](docs/TAB_LABELER_ROADMAP.md) with movement and span penalties, EGSet12 and string-shift augmentation. Compare agreement before choosing structured training.

## Backing band and recognition

- [ ] **H11 / BB-X1** Validate the catalog candidates against hand-checked anchors. Confirm publication approval before emitting the exact charts and ensure zero quarantined rows reach the catalog. Measure reliability separately for any derived charts.
- [ ] **BB-X2 / X3 / X4** Build editable charts from a recording, photographed sheet or live input. Test known rendered changes, generated chart photos and an eight-bar synthetic strum. Report uncertain bars for correction.
- [ ] **BB-X5** Test adaptive accompaniment against a scripted solo and backing track. Measure lag and false changes under speaker bleed before enabling live input.
- [ ] **BB-X7** Export an editable project with one track per role. Reopen each track in its own editor and check the same chord changes and timing.
- [ ] **BB-H2** Compare magnitude compression before chroma folding on the eight-song probe. Keep only changes that improve both exact and root scores while preserving the original energy and near-silence gates.
- [ ] **BB-H7 / H4** Document the training set and rights for [replacement chord weights](docs/BTC_TRAINING_HANDOVER.md). Compare against the eight-song baseline and resolve distribution rights before enabling BTC in the chart flow.
- [ ] **BB-H6 / H5** Evaluate symbolic chart extraction offline. Compare a consolidated GGUF runtime only if parity and packaging measurements justify the switch.

## Tracker playback and formats

- [ ] Check fixture independence for `fx/musical.mod` and `fx/effects.mod` using external readers or arithmetic assertions. Investigate FT2 `T00` and verify reference agreement before adding a gate.
- [ ] Compare residual vibrato, tremolo, panbrello depth and note release against [effect coverage](docs/REPLAYER_EFFECT_COVERAGE.md). Use envelope and stereo travel measurements alongside spectrum comparisons.
- [ ] Decide whether to split `TrackerCell.volume` at the next format revision. Specify default volume and volume-column effects separately and test old saves.
- [ ] Run `bin/bench_render.dart` on long IT/XM and synthetic stereo songs with native flow. Keep peak RSS below 500 MB and check quality with `bin/oracle_ab.dart`.
- [ ] Prioritize gaps from the [module audit](mod_pending.md) using real fixtures. Check per-channel IT MIDI macros, OPL2 envelopes, cross-format effect memory, native headers, flow editing, velocity splits and gain/pan controls.
- [ ] Compare [tracker UI proposals](docs/TRACKER_GUI_HANDOFF_IDEAS.md) against the current editor. Exercise envelope, sample loop and per-pattern length changes through a module round trip.

## Models, platform support and catalog

- [ ] Validate signed [speech libraries](docs/TTS_MACOS.md) on each native target and test the WASM fallback. Check loader-relative dependencies in the packaged app.
- [ ] Compare [ONNX score recognition](docs/OMR_ONNX_HANDOVER.md) against ggml on the same fixtures before enabling browser inference.
- [ ] Benchmark [transcription improvements](docs/TRANSCRIPTION_SOTA_HANDOFF.md) for metrical quantization, multi-instrument separation and drum pattern timing. Compare voice assignment and notation quality on labeled cases.
- [ ] Reproduce the [voice conversion comparison](docs/SVC_SITE_B_HANDOVER.md) with the exported graph and three runtimes. Check Site B and gate maximum absolute error below `1e-5`.
- [ ] Follow the [catalog review](docs/CORPUS_LICENSING.md) for quarantined files, individual sample licenses and attribution through edit, save and share. Obtain review before adding country-restricted sources or enabling ShareAlike material.
- [ ] Verify a maintainer-supplied payment URL before enabling `DonationConfig`.
