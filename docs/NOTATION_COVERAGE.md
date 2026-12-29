# Notation and practice coverage

This is a source review of the public notation packages at the
[locked revision](../tool/siblings.lock) (`adf922d`). The matrix describes
which routes exist. A check of part counts alone cannot establish that a
format preserves every performance mark or page setting.

## Moving a score

The [reader](../lib/core/notation/music_file.dart) serves Song Book, the
music picker, Workshop ensemble import, `notaconv`, `tabconv`, `fingerconv`
and the notation path in `rendersong`. Use `dart run bin/mus.dart notation
--help` for the converter. The older `midi` command is an alias.

| Material | CLI | GUI | Limits |
| --- | --- | --- | --- |
| MusicXML, MXL | Read and write | Read and write | Use Workshop's MusicXML exports for embedded credits. Conversion can omit unknown XML extensions. |
| MIDI | Read and write | Read and write | Notation import separates note-bearing tracks. For controller events and the original tempo map, use the MIDI playback path in `rendersong` with a SoundFont. |
| ABC, MEI, kern, MSCX, MSCZ, LilyPond | Read and write multiple parts | Read and write multiple parts | Features vary by codec. ABC writes transposing parts at concert pitch. |
| GP3–5, GPX, GP, GPIF | Read. Use `tabconv` to write GP | Read. Workshop exports GP | Use Tab Workshop for string choices, tuning and techniques. A general score conversion can lose fretting. |
| GABC, MusicRender JSON | Read | Read | Use `musicrenderconv` for direct event conversion. GABC cannot represent general chords or rests. |
| Braille | Write BRF | Write BRF | Each part has its own section. |
| MOD, XM, S3M, IT | Convert via `notation` | Tracker and shared export tools | Module to MIDI defaults to one channel. Pass `--multi` for all sounding channels. The reverse bridge takes the top voice per part and quantizes durations. |
| PDF, SVG, PNG | Use the notation package's rendering tools | Workshop export | PDF prints the ensemble. SVG and PNG use the active staff or grand staff. |
| Scans, typed music and ASCII tab | The notation package has a dedicated OMR command | Scan import, Workshop text entry and Tab Workshop | Recognition depends on model and platform availability. |

Examples for a local score and an existing module

```sh
dart run bin/mus.dart notation duet.mxl duet.mscz --check-rhythm
dart run bin/mus.dart notation duet.mscz duet.brf
dart run bin/mus.dart notation arrangement.it arrangement.mid --multi
```

### Check a conversion

With `--check-rhythm`, the CLI reopens the encoded bytes in memory before
writing the output. If a reader fails, the part count changes or the
[written rhythm](../lib/core/notation/written_rhythm.dart) differs, the
command exits with an error and leaves the destination untouched. A rhythm
error identifies the first affected part and bar, counting from one.

The check compares staves in order, bar counts, numeric meters, bar lengths
and note onsets and durations in each of four voices. It includes pickups
and tuplets. A missing opening meter defaults to 4/4, as in Workshop.
Splitting a rest is harmless when the next note and the next bar still
start at the same time. Shortening a trailing rest can move the next
bar. A compressed rest counts for its full span. A chord counts as one
note. Moving a note to another voice can
fail the check even if it sounds the same.

Pitch, ties, lyrics, instrument names, tempo and repeats need a separate
review. For playback timing, compare [schedule reports](#inspect-workshop-playback).
For module input, the check starts after the channel selection and score
conversion. Braille and tracker module outputs do not support this option.

## Editing and playback

The [Workshop document](../lib/features/workshop/model/score_document.dart)
has two editable voices per staff. The
[playback scheduler](../lib/core/audio/score_schedule.dart) can play four.
Imported voices 3 and 4 remain in the score for playback and MusicXML
export. Their notes, rests and tuplet groups stay in their original bars.
The staff editor and grand staff view show the first two voices.

Workshop asks for confirmation before importing extra voices. Changing
rhythm or meter can move the editable notes into different bars while the
other voices stay put. When you choose **Export**, the format picker
names each affected part and the first bar with changed rhythm. It checks
through the last bar containing voice 3 or 4 in that part. For an imported
ensemble, it also checks the first staff's meter and bar boundaries. Moving
a different staff to the top can change timing for every part. A warning
can also reveal a change made during import. Compare that passage with
the original or undo the edit before saving. Keep the source file and
work on a copy.

The lyric field shows syllables sung on one note with an undertie (`‿`).
Use the same character to enter an elision. Copy and paste keep the
verses, hyphens and extenders with the copied notes.

### Updating a project track

In Workshop, choose **⋮ → Project tracks**. Select a score to
open it. If you have music or undo history in the editor, Workshop asks
before replacing it. Choose **Update** with the track name to save edits
back to that track. **Add to project** creates a separate track. A copy
with voices 3 or 4 stays independent until you open it from the list.

For scores with voices 3 or 4, you can change pitches in the first two
voices while preserving rhythm, ties and markings. Workshop checks every
staff and [reopens the proposed save](../lib/features/workshop/model/score_project_guard.dart)
through the project's MusicXML reader. It also checks existing credits,
instrument settings and the connections between staves. If a check fails,
the original track stays intact. Undo the change or add a new
track to keep a different rhythm. Adding voices 3 or 4 to a score that
had only one or two voices also requires a separate track.

If another editor has replaced the track, reopen it to work on the latest
version. Importing a new piece into Workshop also ends the old link.

### Ensemble layout

Opening an entire [ensemble](../lib/features/workshop/model/multi_part_layout.dart)
keeps system and page breaks, spacers and text frames at their written bar
numbers. Partial, cutaway and cue settings follow their staves when you
reorder or remove parts. Reordering clears brackets and barline groups.
Regroup the staves before exporting a piano part.

Workshop keeps a cross-staff chord while its two notes remain on adjacent
staves in the original order and have the same bar, onset and duration.
If you move one note out of time, Workshop drops the shared stem. Undo can
restore it. MusicXML can carry breaks and cross-staff chords on a braced
pair. Other layout details depend on the export format. Adding individual
parts to an existing score keeps the destination's page layout.

The GUI already uses theory functions for analysis, harmony exercises,
voice-leading checks and fingering. The notation package's dedicated CLI
handles engraving, score inspection and general timelines. CometBeat adds
module conversion, performance assessment, audio rendering and instrument
arrangement.

### Inspect Workshop playback

The [schedule command](../bin/schedule.dart) reads a score and prints JSON
using the same [scheduler](../lib/core/audio/score_schedule.dart) as Workshop.
It reads the input directly. Edits made in Workshop
will only appear if you export the edited score and inspect that file.

```sh
dart run bin/mus.dart schedule duet.mxl > full.json
dart run bin/mus.dart schedule duet.mxl --speed 0.75 --count-in \
  --loop 1:2:1:1..1:3:1:2 --mute 1 > practice.json
```

Look in `full.json` under `cursor` for the addresses to pass to `--loop`.
Each address gives the part, written bar, voice and note in that order.
All four numbers start at one. Count chords once and skip rests. In the
example, the selection starts at the first note in bar two and includes
the second note in bar three, both in the first voice of part one.
Use a single address for a one-note loop. Repeat visits use the same
address. The first occurrence of each endpoint sets the loop boundaries.

The example mutes part one so you can practice it against the other parts.
The first staff still controls timing, tempo changes and repeats. Repeat
`--mute` for additional parts. The available speeds are 0.5, 0.75 and 1.

If one part ends early, the scheduler adds full bars of silence to its
playback copy through the last bar of the longest part. Those rests have
no cursor address. The input file stays unchanged.

- `musicSeconds` is one pass. `firstPassSeconds` adds the optional count-in,
  which plays only once. `initialQuarterBpm` includes the speed adjustment.
- `cursor` lists the highlights in seconds from the start of the music.
  Add `countInSeconds` for elapsed time since pressing Play on the first pass.
- `parts[].stems` lists parallel streams of attacks in concert MIDI pitch.
  Each stream starts at music zero. Attack starts and durations use
  milliseconds. A tie can span several highlights with a single attack.
  `skipMs` and `trimMs` give the portions cut off at the loop boundaries.

## Tuning and practice

The [tuner](../lib/features/games/cello/tuner_screen.dart) uses a five-reading
median and a logarithmic pitch scale. A4 is adjustable in 1 Hz steps from
415 to 465 Hz. The ±2, ±5 and ±10 cent bands apply to the meter. A4 and the
band are saved locally. This setting does not retune accompaniment or change
game difficulty. The CLI's `listen --a4` sets its own reference.

With capture stopped, tap **Microphone** in the tuner or Play Along.
Grant permission to list inputs, then choose a microphone or **System
default**. The choice applies to both screens until you close the app.
The default follows system routing. When you select a specific device,
CometBeat checks its ID before each start, including after a reference tone.
Reconnect a missing input or choose another one to continue.

An interrupted microphone stream stops the tuner or ends a Play Along take
without grading it. During native capture with a specific input, CometBeat
also checks every three seconds that the device is still listed. Browsers
can ask for microphone access again during device discovery, so web capture
relies on the browser reporting a stream error or closure.

Choose an open string and tap **Play tone** to hear it for one second.
With no string selected, the tuner plays the calibrated A4. You can play
the tone without granting microphone access. If you're already listening,
the tuner pauses capture until the sound has faded. Stop, mute, leaving
the tuner or putting the app in the background cancels the restart.

The graph shows the last five seconds of measured pitch. The green band
uses the selected tolerance. **In tune** counts only readings with a detected
pitch. Silence leaves gaps. A pitch more than 50 cents from a selected
string falls outside the graph and still counts as a miss. Changing A4
or the target clears the trace. Changing tolerance updates the percentage
for the same readings. The tuner keeps these measurements in memory and
saves no microphone audio.

In **Tab Workshop**, choose **Tuner** from the editor menu or settings.
The tuner uses the active track's strings in physical order, including
re-entrant tunings such as ukulele and banjo. If the track has a capo,
remove it to tune the open strings first. Put it back on and select the
capo fret in the tuner to check the sounding pitches. Switching between
these views leaves the score and capo setting unchanged.

Greyed-out strings fall outside the detector's frequency range at the
current A4. For example, bass A1 reaches the 55 Hz lower limit at A4 = 440 Hz.
At A4 = 415 Hz it falls below the limit. The tuner never starts note entry
when you return to Tab Workshop. Turn it back on when you want to record
notes into the grid.

[Play Along](../lib/core/audio/play_along.dart) grades time on the target
pitch and uses the exercise's own tolerance. A sustained near-target miss
can carry a signed error. A short attack, an unrelated note or silence
does not establish which way to adjust. The coach shows the deviation
from the target even when an easy-mode hit is closer to the next semitone.

On the result screen, open **Pitch report**. Each position in the passage
has its own row, including repeated notes. The signed average shows a
tendency to play flat or sharp. Mean error averages the size of the
deviations. For example, alternating between 30 cents flat and 30 cents
sharp gives a signed average of zero and a mean error of 30 cents.
**Measured** is the share of scoring frames within 50 cents of the target
(70 in easy mode). Silence and unrelated pitches lower that percentage.
When no frames qualify, the report shows no measurement.

The report compares the last two completed takes when notes, timing,
tempo, octave rules, grading thresholds and A4 match. Each learner's game
progress retains the most recent take across launches for passages up to
512 notes. Longer takes remain available in memory until progress reloads.
**Export CSV** uses the platform's save, download or share action. It includes
the current take and any matching previous take, with empty error fields
for missing measurements. It contains no audio, learner name or device ID.

#### Compare a practice loop

In the staff view, tap the first and last notes of a passage. Tap the same
note twice to repeat just that note. You can select the passage before
starting or while playing. Playback starts at the beginning of the chart
and rewinds at the end of the selection. If backing is on, the recorded
stems or synthesized notes follow the selection on each pass. Clear the
loop during playback to continue from the current beat. The synth follows
the selected tempo and preserves rests. Recorded stems use song time.

The score shows the last two complete passes. For example, **Loop 2**
with **1 → 2/3** means you hit one note on the first pass and two of three
on the second. Play Along grades the last note before rewinding. It skips
a pass if you selected the loop midway through it or the app missed an
entire note. A silent microphone reading counts as a miss.

Choose **Stop** and then **Pitch report** to compare individual notes or
export the results as CSV. Loop passes award no stars and stay in memory
only. Tapping a note to clear the loop or starting another run clears the
comparison.

The [work plan](../PLAN.md#practice-performance-and-real-devices) tracks
the remaining practice and hardware checks.

### What to borrow from CrispTuner

[CrispTuner's feature list](https://github.com/CrispStrobe/CrispTuner/blob/main/README.md#features)
includes custom tunings, microphone selection, historical temperaments,
multiple detectors and a live spectrum. CometBeat now shares the practical
basics of adjustable A4, cents feedback, reference tones and pitch history.
Its tuner uses equal temperament.

| Practice need | CometBeat today | Recommendation |
| --- | --- | --- |
| Choose a USB microphone or headset | The tuner and Play Along share an input picker. The [CLI](../bin/listen.dart) accepts PCM16 on standard input, so the upstream recorder selects the device. | Check how each platform reports hot unplug and reconnect, especially browsers that may silently reroute audio. |
| Tune to a specific arrangement | Tab Workshop supplies the track's tuning and capo. The standalone tuner has ten string presets plus chromatic mode. [Tab conversion](../bin/tabconv.dart) supports additional instruments including bass. | Measure low-string accuracy on real instruments before lowering the detector floor. |
| Study historical tuning or inspect harmonics | The lesson targets and reference tones use equal temperament. The transcription pipeline uses pYIN offline. | Keep temperament and detector choices in the specialist tuner until a lesson needs them. Changing the reference tone alone would disagree with grading. |
