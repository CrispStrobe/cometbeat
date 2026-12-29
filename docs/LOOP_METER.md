# Loop Studio meter

[Work plan](../PLAN.md) · [Clock](../lib/core/audio/loop_timing.dart) · [Meter tests](../test/loop_meter_test.dart)

## Contract

A groove has one meter. All tracks, sections and progression bars share it. A section changes the enabled layers and variants. A track may repeat a shorter phrase without changing the bar lines.

Use one step per eighth note. Store tempo as quarter notes per minute across Loop Studio, the Audio Editor and Tracker. In 6/8 the player feels two dotted-quarter pulses. At 120 quarter notes per minute those pulses are 750 ms apart. A metronome displaying dotted-quarter tempo would show 80.

| Meter | Eighths per bar | Pulse starts, zero-based | Steps per two-bar pattern | Four-bar progression | Two bars at 120 BPM |
| --- | ---: | --- | ---: | ---: | ---: |
| 4/4 | 8 | 0, 2, 4, 6 | 16 | 32 | 4,000 ms |
| 3/4 | 6 | 0, 2, 4 | 12 | 24 | 3,000 ms |
| 6/8 | 6 | 0, 3 | 12 | 24 | 3,000 ms |

The meter must be explicit. A twelve-step row cannot distinguish 3/4 from 6/8. A 12-step track in a 4/4 groove is also valid.

## Timing, swing and seams

[LoopTiming](../lib/core/audio/loop_timing.dart) owns the eighth-note boundaries. Pitched cells use the difference between adjacent boundaries, drums use the onset, and playback highlights use the inverse lookup. At a loop boundary the step index returns to zero. The same downbeat starts the next pass of the section recorder.

- 4/4 retains the existing integer millisecond clock, including its rounding at non-preset tempos.
- For 3/4 and 6/8, round one bar to the nearest 10 ms and subdivide it on the same grid. At 44.1 kHz each 10 ms is 441 samples. Reusing the bar avoids drift between separately rendered passes. The bar can differ from ideal duration by at most 5 ms.
- In simple meter, delay odd eighths by the swing amount. Keep 6/8 straight so the second dotted-quarter pulse stays on step 3. Track swing never moves the end of a bar.
- For an unharmonized loop, tile symbolic cells, drum hits and velocities before rendering. Start the least common multiple with the two-bar pattern width. Keep the existing length choices up to that width. The maximum is 48 steps in 4/4 and 24 in either six-eighth grid. A 12-step pattern with an 8-step track therefore repeats cleanly over 24 steps.
- A progression takes its length from its chord bars. Resolve one chord per bar and tile two-bar overrides over complete pairs. Preserve the existing even-bar progression rule.

## Persistence and compatibility

The Drum Kit project model can store the meter now. A 4/4 clip keeps the original `drum` kind and timing fields. Other meters use `meteredDrum` with `timing.meter` set to `3/4` or `6/8`. Old readers fall back to the project's recorded PCM when they encounter the new kind. Timing determines the number of row entries, including silent trailing bars.

The [groove codec](../lib/core/audio/loop_engine.dart) checks the token prefix or project kind against the signature. A missing signature means 4/4 only in the legacy format.

| Meter | Share and slot token | Project document key and clip kind without master inserts | Groove JSON |
| --- | --- | --- | --- |
| 4/4 | `KU1.` | `groove` | Omit `meter` |
| 3/4 | `KU2.` | `meteredGroove` | `"meter": "3/4"` |
| 6/8 | `KU2.` | `meteredGroove` | `"meter": "6/8"` |

Audio Editor clips with a Loop Studio master rack use `grooveWithFx` for 4/4 and `meteredGrooveWithFx` for 3/4 or 6/8. The clip stores the ordered rack in `masterFx` alongside the groove data. Older readers use the recorded PCM for these clips. An unrecognized effect or a mismatch between the clip kind and meter also falls back to PCM. Editing, duplicating or relaunching the clip preserves the rack. Share and slot tokens still carry only the groove.

Save slots keep the full token string, including unsupported versions. A KU2 import checks captured cells, drum rows, dynamics, overrides, track lengths and automation before changing the open groove. The meter participates in snapshots, undo and render identities. Older clip readers can use the recorded PCM for an unfamiliar kind.

## Styles and meter changes

The style gallery offers **Waltz** in 3/4 and **Jig** in 6/8. Waltz places chords on the second and third beats. Jig accents the second dotted-quarter pulse with the snare. A preview uses the same [recipe generator](../lib/core/audio/loop_style_recipes.dart) as playback.

Selecting a different meter asks before starting a fresh band. Undo restores the previous parts, locks, section order and repeat counts. Redo recovers sections added in the new meter. The dice only choose styles in the current meter. With one matching style they roll a new seed for it.

KU2 can carry a blank grid with authored parts or a generated style. A generated style needs its recipe ID and seed. Each pinned track must use a recipe from the same meter, even when both signatures have twelve steps. Fills replace the final two bars. On a longer loop the preceding bars retain the current drum pattern. In the new meters, manually edited drums and melodies keep their edits through variations.

Dropping notes without a signature onto a 3/4 or 6/8 grid asks before assigning the current meter or trimming the pattern.

## Sharing beats and tunes

Loop Studio and Drum Kit share the time signature and per-hit volume. Both editors require a matching meter, even when two patterns have the same number of steps. Loop Studio pads shorter beats with silence and refuses beats longer than two bars. Drum Kit can expand to eight bars. A fixed-length grid only accepts beats that fit.

Advanced Tracker places each active drum on its own channel. A shared beat must match the open song’s meter. When opening a drum clip from the Audio Editor, Tracker uses the clip duration so silent trailing bars survive.

Loop Studio, Advanced Tracker, Score and Tab share up to two bars of melody in the selected meter. Each editor checks the signature before inserting a tune. Advanced Tracker shares the first melodic channel of the current pattern, including rests and note volumes. Loop Studio accounts for the receiving key when bringing absolute pitches back from Tracker. The beginner Tracker and Live Looper only accept 4/4 tunes.

## Opening a section in the Audio Editor

In Loop Studio’s arrangement strip, each pass takes the same width. Swipe to
scroll and hold a block to drag it into a different position. Tap a block to
select the corresponding lane, seek to the section’s start and mark all its
repeats in the Audio Editor. The timeline zooms out to fit a long section
when possible. Use its ruler for detailed edits.

The [section lookup](../lib/features/games/composition/loop_section_arrangement.dart)
checks the entire song in play order, including each pass’s groove, master
rack and start time. A lane moved as a unit still matches. If several lanes
match, the last one wins. Additional clips, trims, warping or gaps prevent
a match. Lane mix settings stay in the Audio Editor.

When no lane matches, Loop Studio offers to add the entire song as a new
track in one undo step. Cancelling leaves the arrangement unchanged. Groove
clips cannot store recorded or imported audio layers, so Loop Studio directs
those songs to audio export.

## Tracker timing

The native song stores the signature in `timing.meter`. Missing signatures default to 4/4. An unknown signature fails decoding. The Audio Editor uses the `meteredTracker` clip kind for 3/4 and 6/8 so older readers can fall back to the baked audio.

At two rows per quarter, one Tracker row matches one Loop Studio eighth. The grid and piano roll mark rows 0, 2 and 4 in each 3/4 bar and rows 0 and 3 in each 6/8 bar. A manual highlight override changes the display only. Playback and the count-in follow the song. A 12-step part inside a 4/4 groove still has eight rows per bar.

Score imports use four rows per quarter and split on whole bars. A 4/4 pattern holds 64 rows. A 3/4 or 6/8 pattern holds 60 rows, or five bars.

## Automation and editor behavior

One automation value covers an eighth step. Level, pan and filter keep their current straight clock so per-track swing does not move automation. A short lane wraps. Editing beyond its end first tiles its existing values to the rendered length. Persist that extended length, including step 23 of a 24-step loop. Changing a track length does not rewrite a lane.

Tune and beat grids and the recording window span two bars. The count-in spans one bar, with two dotted-quarter pulses in 6/8. Playback and automation use the rendered width. Beat labels group by pulse. Staff notation uses the explicit numerator and denominator.

Each chord template fills exactly one bar. Melody and bass variations keep strong beats on the pulse grid.

## Release checks for new styles

| Case | Expected result |
| --- | --- |
| Existing straight, swung, polymetric and progression fixtures | Identical KU1 bytes and rendered WAVs before and after the change |
| 3/4 and 6/8 at the same tempo | Equal two-bar durations, distinct pulses and exported time signatures |
| Last-step hit, ghost note and note crossing a bar line | Save slot, pasted token and project restore preserve the onset, dynamics and meter |
| Eight-step bass under a twelve-step drum part | All tracks and automation return to their starting phase at step 24 |
| Two chained sections with different repeat counts | Playback, recorded clip positions and exported frames agree at every boundary |
| Unsupported token or mixed-meter preset | Current groove and saved slots stay intact |
