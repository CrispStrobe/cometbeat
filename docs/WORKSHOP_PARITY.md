# Workshop → editor parity — conceptual directions

Companion to the Composition Workshop phase log (G1–G7), now folded into
[HISTORY.md](HISTORY.md). That log records *what we built*. This one asks *why
the remaining gaps exist* and
argues an order of attack. Ideas and directions — not a task list yet.

Convention (unchanged): we do **not** name or allude to other products anywhere
in code or docs, and we never frame the design as matching anyone. Interchange
**formats** are named only by their standard name / file extension. Below,
"the desktop reference class" means full-featured notation programs generically.

---

## Current Score and Tab coverage

See [notation coverage](NOTATION_COVERAGE.md) for the current CLI and GUI
format matrix. It supersedes the older format limits in the original gap analysis.

The [Score Workshop inspector](../lib/features/workshop/screens/composition_workshop_screen_inspector.dart)
offers categorized insertion actions and a grace-note editor for ordered pitches
and grace style. The [Score document](../lib/features/workshop/model/score_document.dart)
also supports inline clefs, a second voice and tempo changes. The test suite
exercises the insertion palette and grace-note editor, and checks that a single
grace note survives multipart assembly.

The [Project tracks menu](NOTATION_COVERAGE.md#updating-a-project-track)
opens score tracks and offers separate actions to update a linked track
or add a copy. Workshop checks scores containing read-only voices through
the project codec before opening them or accepting an update.

Marquee selection picks the part and voice with the most enclosed elements.
Tapping a note selects its owning part and voice. Note dragging changes pitch
within that part and voice. A drop on another part is canceled.
Score supports the percussion clef in its staff and part pickers and in the
change dialog. Tab Workshop owns tablature editing, including drum tab. The
[root plan](../PLAN.md#score-and-tab) tracks interchange fixtures and the
remaining editing work.

## Playing a score

The [Score Workshop transport](../lib/features/workshop/workshop_playback.dart)
uses the first staff's tempo changes, repeats and bar starts for the whole
ensemble, even when that staff is muted. Each voice plays on its own track.
The cursor follows both voices, and transposing instruments sound at concert
pitch. A tie sustains the matching pitches while the cursor moves to the next
notehead. When only some pitches are tied, they keep their original dynamics
and bowing while the other tones sound again. A rest breaks the tie.

Opening and saving MusicXML preserves individual chord ties, notehead
shapes, stem direction, arpeggio direction and tremolo marks in either voice.
When editing a chord, inserting a pitch keeps existing notehead shapes and
fingerings with their original pitches. The Tie control clears a partial tie.
Turning it on again ties all matching pitches to the next note.

In split mode, a note or rest can have several written pieces across a
barline. Selecting any piece highlights all of them and loops the full
duration. Copy, drag and delete act on a single item. Notes tied by hand
remain individually selectable. A tuplet moves to the next bar as a group
when it fits there. Clef changes inside nested tuplets follow the sounding
duration, including hidden timing changes. If the editor cannot split a note
exactly with the available values, it keeps the note intact, even when it
exceeds the bar length.

The Play button and **Play with an instrument** use the same timing,
concert pitches, dynamics and per-part effects. Silent bars delay a voice’s
entrance. The player mixes each part’s voices before applying its effects,
then combines the parts. Lowering a part’s gain keeps it quieter in the mix.
The instrument preview plays the whole score and lets sampled notes ring
out. The transport stops at the cursor boundary.

A practice loop resumes held accompaniment at the selected beat. A fading
pluck keeps decaying, a tied note keeps its original dynamics, and an
ornament starts on the pitch due at that beat. A staccato note that has
already ended stays silent. The player tapers the cut edges over up to
three milliseconds. Both playback modes keep written rests at the end,
including empty metered bars and multi-measure rests.

Selecting one bar inside a repeat loops its first pass. The count-in follows
the tempo and meter at the selection. Its metronome clicks bypass instrument
sounds and effects. The first beat is accented. Every pass uses the same
rendered music until Stop, with the live project mixer applied on each pass.

Select the built-in **Cello** sound to hear the difference between **pizz.**
and **arco**. A pizzicato mark switches that voice to a synthesized pluck
until arco restores the bow. Loops inherit the written state at their start.
Under a slur, consecutive bowed notes with the same number of pitches share
a continuous bow stroke. A rest or a fresh loop starts a new stroke.
The instrument preview uses the same cello synthesis. Other instrument
choices and recorded samples keep their own sound.

Tremolo beams repeat the written pitches. Trills, short trills, mordents,
turns and inverted turns use the key at the note, including mid-score key
changes. Explicit trill accidentals override the key. The cursor stays on
the written note while the ornament plays.

## Playing a score in the Audio Editor

Score Workshop follows the written tempo changes. A score clip in the
Audio Editor keeps its saved quarter-note duration throughout the clip.
Sending an edit back to the clip preserves that duration.

When all parts have the same number of bars, the first staff sets bar
starts and repeat order for the ensemble. Parts with different bar counts
play from the same starting point and follow their own bars and repeats.
Rests before an entrance and after the last note count toward clip length.

Projects save the notation and supported instrument presets together.
Older projects with an unvoiced score use the default piano. For an
external SoundFont, the project keeps the audio and editable notation.
You can listen without the bank. After reopening and editing the notes,
select the external instrument again to hear the new notes in that sound.

## Sharing a score

In the Song Book, tap **Edit a copy** beside a built-in piece or choose it
from a saved song's menu. Save in Score Workshop creates a separate entry.
Discard leaves the library unchanged. The original keeps its scan and its
place in any songbooks.

To share offline, export **MusicXML** or **MusicXML (compressed)** and
transfer the file to the other learner. Import it in the Song Book or open
it in Score Workshop. **Sources & credits** lists the works and their
available web links after saving. Exporting one instrument includes only
its sources. Shared credits stay with every part that uses them.

CometBeat stores a readable notice and a table of credit assignments in
MusicXML miscellaneous fields. The original copyright stays in the score.
Other editors may discard those fields. Other export formats do not carry
the CometBeat table.

For new material, **Browse teaching scores** in the Song Book searches
the online catalog by title or melody. It offers supported scores marked
public domain or CC0, plus CC BY scores with a named creator. CometBeat
checks the downloaded score's embedded credits too. Save a copy for later
offline use.

## Reviewing fingerings

Open the part menu and choose a bowed instrument skill level or guitar under
**Fingering suggestions**. The review shows the part, voice, bar and pitch.
Notes with existing fingerings start unchecked. Check a note to replace its
digits, or change a digit to include that note. Bowed suggestions have separate
controls for string numbers and bow directions. Cancel leaves the score intact.
Apply saves the checked notes together, so one Undo restores the previous marks.

In Studio, select notes and choose **Edit fingerings** in the inspector.
Use **0** for an open string, **T** for thumb and **–** for an unmarked chord
tone. Clear removes the digits on the checked notes. MusicXML preserves which
chord tones carry the digits. Bow locks and the skill level are editor settings.
The resulting marks travel with the score.

## Cross-part note transfer

**Move selection to part** moves a contiguous selection to a chosen part and
voice. It inserts the run after the destination selection or appends it if that
voice has no selection. The moved elements receive fresh IDs, and the editor
selects the run in the destination voice.

Both parts must have the same transposition. The move carries notes, rests,
durations, note properties and credits. It remaps fully contained markings and
rejects moves that would break a tie, tuplet or spanning mark, exceed the
destination capacity or carry a structural marking. Each part keeps its own
meter and rhythm policy.

Score history records part edits and structural commands in chronological
order. It retains up to 100 undo steps and restores the parts in place. A
transfer uses one history step to restore both parts, the active part, voices
and selections.

## Original gap analysis from July 2026

A full inventory of the editor (2026-07-16) listed ~28 things the desktop
reference class has that we lack. Read as a list, that's a multi-year backlog.
Read causally, it collapses. **Four root causes explain almost all of it**, and
three of them are ours, not the renderer's.

The most important context for everything below:

> **`crisp_notation` already models nearly everything we're "missing".**
> `TupletSpan`, `Measure.voice2`, `keyChange`/`timeChange`/`clefChange`/
> `tempoChange` per measure, `startRepeat`/`endRepeat`/`volta`/navigation marks,
> grace notes, ornaments, notehead shapes, arpeggio, tremolo, ottavas, pedals,
> chord symbols, figured bass, annotations — all public, all engraved, all
> round-tripping through MusicXML.

We are not blocked on the library. We are blocked on **our own document model**,
which cannot *express* what the renderer can already *draw*. That reframes the
work from "build a notation program" to "stop throwing away what we already
have."

### Cause 1 — measures are derived, not real *(the load-bearing one)*

`ScoreDocument` is a **flat `List<EditorElement>` per part**; bars only come into
existence in `_packMeasures`, which greedily fills them at build time
(`score_document.dart:874`). A bar has no identity — it's a transient artifact of
packing. Everything that needs to *point at a bar* is therefore impossible:

| Missing feature | Why it's actually blocked |
|---|---|
| Mid-score key / time / clef / tempo changes | Nowhere stable to anchor a change; bar indices shift when you edit note 1 |
| Repeats, voltas, D.C./D.S./coda, barline styles | Same — they're bar-anchored properties |
| Insert / append / delete bar | Bars aren't objects, so they can't be operated on |
| Notes splitting + tying across barlines | The packer short-fills instead (`:811`) — a known silent wrong |
| Tuplets | A rhythmic container the flat packer can't express |
| Voices 2–4 | The packer assumes exactly one stream |
| Time sig limited to 2/4, 3/4, 4/4; key to ±4 fifths | Document-level singletons, so the pickers stay tiny |

That's **7 of the 28**, one cause. It also drives a second cluster: because
position is a *list index*, selection is an index range — which is why selection
can't be discontiguous and can't cross parts, and why the clipboard is per-part.

**Direction.** Promote the bar to a first-class object and make position a
**musical address `(bar, voice, tick)`** instead of a list index. Concretely:
a measure spine of `Bar` objects, each holding per-voice element lists, each with
a stable id. Selection becomes a **set of element ids**; the caret becomes an
address, not "after element *i*". This is the single highest-leverage change in
the whole document — it doesn't add features so much as *stop preventing* them,
and it maps 1:1 onto the `Measure` the renderer already wants.

It should come **before** the feature work it unblocks, not after, or we pay for
each feature twice.

#### The plan for Cause 1 (designed 2026-07-16; corrects three guesses above)

A design pass against the real code overturned three things this doc originally
assumed. All three are verified, not argued:

1. **The screen is already id-based** — so "a 2400-line consumer must be
   rewritten" is false. `selectIndex`, `measureIndexOf` and `moveByIdToMeasure`
   have **zero callers in `lib/`** (test-only); the *only* index-typed call site
   in the app is `moveByIdToIndex` (`composition_workshop_screen.dart:894`), and
   `computeDropSlot` **already returns `beforeId`** beside `index` (`:346`). The
   screen touches `.elements` exactly twice (`:489`, `:1038`), both pure
   in-order iteration with no index arithmetic. Selection needs no renderer work
   either: `highlightedIds` is already a `Set<String>`.
2. **~~Its own worktree~~ → land it on `main` in slices.** This doc's original
   advice was the risky part. Against **353 commits in 7 days** (12 workshop
   commits in 48h), a long-lived branch rewriting the hottest file accumulates
   exactly the conflicts nobody can mechanically resolve. What makes small
   merges possible: **spine + reflow reproduces `_packMeasures`' output
   byte-for-byte**, so the representation change is externally invisible and
   each slice merges same-day.
3. **~~Snapshot → command model~~ → don't.** A command/inverse model buys memory
   efficiency (irrelevant at the 256-note cap), coalescing, and collaborative
   editing (not a goal). It costs a correct inverse for *every* mutation, and
   undo bugs are **silent data loss**. It's the highest-risk, lowest-reward item
   here and the classic place this refactor dies. The actual user-facing bug —
   deleting an instrument is unrecoverable — is fixed by **lifting the snapshot
   stack from `ScoreDocument` up to `MultiPartDocument`** (snapshot all parts +
   names + transpositions + brackets), bounding it (~100; unbounded today), and
   restoring **in place** so the identity-derived caches stay sound. Add a
   `_transact(() {…})` helper so a compound edit is one undo step — ~10 lines,
   and the one genuine win the command model offered. Screen migration: two
   lines (`_doc.canUndo`/`undo` → `_mpd.*`).

**Rhythm is the subtle part.** Greedy spill and stable bar identity are
different editing paradigms and we need both — you cannot simultaneously have
"this key change is anchored to bar 5" and "a note in bar 1 reflows every
barline". So make it explicit policy on the document: `RhythmPolicy.spill`
(default, Sandbox — today's greedy reflow, byte-identical output) and
`RhythmPolicy.split` (Studio — an overflowing note splits into tied notes across
the barline; bars keep identity).

The implementation keeps one editor element per entered note. During reflow
each generated continuation receives its own ID and a reference to the source
element. The first piece retains the original ID, lyrics and dynamics. The
document discards the mapping whenever it invalidates the score. This lets a
meter change remove a barline tie without changing the editable note.

**Under-full bars stay legal and unpadded** — "always full, pad the remainder"
would violate the Sandbox constraint (type 3 quarters in 4/4, get an unrequested
rest). Under-full becomes an addressable intentional state; Studio can badge it.
**Over-full bars** stay tolerated in the model (import must never fail) and are
prevented at the command level.

**The slice sequence** (0–3 and 6–8 never touch the screen, so they land while
other agents edit it; keep each under ~300 lines, rebase daily):

| # | Slice | Screen? |
|---|---|---|
| 0 | **Golden characterization tests** for `buildScore()` output ✅ **DONE** | no |
| 1 | Extract `_packMeasures` into a pure `reflow()` ✅ **DONE** | no |
| 2 | ~~`Bar` + `List<Bar>` as source of truth~~ **— see the refinement below** | — |
| 3 | Id-set selection internally; `selectByIds` becomes exact | no |
| 4 | `ScoreAddress` + bar-addressing API; caret as address | 2 lines |
| 5 | Global bounded undo + `_transact` | 2 lines |
| 6 | Mid-score changes → `buildScore` mapping (clef + key + time ✅ **DONE** + UI) | no |
| 7 | `RhythmPolicy.split` + `notate(Fraction)` + tie groups (default off) | no |
| 8 | Voice 2 → `Measure.voice2` | no |

#### Refinement (2026-07-16): element-id anchors, not a bar-spine flip

Doing slice 1 exposed the real cost of slice 2 as originally drawn: **~60
index-based mutation sites across 25 methods** all treat `_elements` as a flat
mutable list (`insert`/`removeAt`/`[i]=`/`removeRange`). Flipping the source of
truth to `List<Bar>` means rewriting all of them at once — the highest-risk edit
in the codebase — and, worse, it may be the **wrong** architecture: under the
default `RhythmPolicy.spill`, bars are reflowed on every edit, so a bar has *no
stable identity to anchor to*. A "key change on bar 5" is ill-defined the moment
bar 5's contents shift.

The cheaper, correct mechanism for a spill-mode editor is to **anchor
bar-attributes to an element id** (a side-map on the existing flat document) and
let `buildScore` stamp them onto whichever bar that element reflows into. The id
moves with its note, so the attribute rides re-barring for free — exactly the
property a bar index can't give. **This needs no mutator rewrite and no
source-of-truth flip.** Slice 6 (mid-score clef, shipped) proves it: a
`Map<String,Clef> _clefChanges` + a post-reflow pass in `buildScore`, with an
empty-map fast path so every golden stays byte-identical. Key/time changes
follow the same shape (time additionally teaches `reflow` to switch capacity at
the anchor — the one extra wrinkle).

So **slice 2 is retired** in favour of this. A first-class `Bar` object only
becomes worth its cost when we build `RhythmPolicy.split` (slice 7, Studio),
where bars genuinely keep identity; until then the flat model + id-anchors
carries every Sandbox feature at a fraction of the risk.

##### Notation-depth roadmap (tracked)

The element-id-anchor mechanism (model + UI, byte-identity-guarded) is closing
the notation-depth gaps one at a time:

- [x] **Mid-score clef** — `685ced2` (model), UI in `81a38c7`.
- [x] **Mid-score key** — `0e0f736`.
- [x] **Mid-score time** — `3b78b1d` (the one wrinkle: `reflow` switches
  capacity at the anchor).
- [x] **Repeat barlines** (start/end) — `959f99f` (model) + `ad85a1a` (UI);
      also affects playback (crisp_notation expands repeats).
- [x] **Voltas + navigation** (1st/2nd endings; D.C./D.S./coda/segno/fine) —
      `70bca0b`. `_voltas`/`_navigation` post-reflow stamps; UI in the "Change
      from here…" dialog (now 5 rows).
- [x] **Tuplets** — `e63730e` (model) + `daaa443` (UI). `List<Tuplet>`; reflow
      packs members at their scaled duration; `_withTuplets` emits the
      `TupletSpan` per bar; "³" range toggle. Round-trips.
- [x] **Slice 3 — discontiguous id-set selection** — `ca52d58`. `_anchor`/
      `_focus` → `Set<String>` + focus id; `selectByIds` is now exact (marquee no
      longer widens); edits iterate the set, block-move refuses discontiguous.
- [x] **`RhythmPolicy.split`** — `7ffe193` (model) + `5fda285` (UI). An over-long
      note ties across the barline (`notate()` decomposition, top-level +
      tested); spill stays the default + byte-identical; ⋮-menu toggle.
- [x] **Full meters + circle of fifths + picker crash-guard** — `7d954be` (these
      were UI caps only; `_dropdown` self-heals an off-list value).
- [x] **Ornaments** (trill / short trill / mordent / turn / inverted turn) —
      `194fa66` (model) + `5459e60` (UI). A per-note `Ornament?` FIELD on
      `EditorElement` (not a side-map — rides the element snapshot for free);
      "Ornament: …" palette row. Round-trips.

**The two design causes still open** — these are the big buckets, not notation
attributes:

- [ ] **Cause 2 — input modes** (§"Cause 2 — the editor has no modes"): an
      explicit insert-vs-select state machine so keyboard-first entry works and
      the value strip stops being dual-purpose.
- [ ] **Cause 3 — the inspector** (§"Cause 3 — depth has nowhere to live"): a
      selection-driven properties panel. The palette popup is straining under the
      count of attributes now — this is the scalable home for them.

**Ranked risks for the remaining work.** (1) *`reflow` byte-identity is
load-bearing* — every additive feature keeps its empty-anchor fast path so the
packing goldens (`test/score_document_packing_golden_test.dart`) stay green;
pickup capacity depends on `isFirst`, a subtle trap. (2) **`buildGrandStaff` is a
second, independent packing path** that does NOT get the id-anchor stamps
(`_withMidScoreChanges`/`_withTuplets` run only on the single-staff `buildScore`)
— voice 2 / grace notes must decide whether grand-staff mode shows them. (3)
`maxNotes = 256` is a flat-count cap. (4) Split continuations get derived ids
(`<id>s2`) so they aren't independently selectable — fine for a tied tail.

The editor engraves two voices. Imported voices 3 and 4 remain
[read-only in their original bars](NOTATION_COVERAGE.md#editing-and-playback).

**Deferred work** includes engraving and editing voices 3 and 4,
multi-rest/measure-repeat/navigation, cross-part
selection (needs `MultiPartDocument` to own selection), and the shelf itself
(slice C is shelf-agnostic — that's E).

Realistic size: slices 0–3 are the de-risking core and ~40% of the work; slice 2
is the one that can't be rushed.

### Cause 2 — the editor has no modes

There is no note-input mode. The staff is *always* live for placement, so there's
no safe pointer state for navigating or inspecting (marquee-mode is the
workaround). Worse, the value strip is **dual-purpose**: picking a duration both
arms the next note *and* retroactively rewrites the selection (`_pickValue:850`).
The reference class universally separates two states — *input* (caret advances,
typing enters notes) and *select/object* (clicking selects, palettes apply to the
selection). That separation is what makes keyboard-first entry possible at all.

**Direction.** An explicit input-mode state machine, with the caret as a musical
address (Cause 1 pays for this). Mode is always visible in the status line. This
is what turns the existing shortcut set (A–G, 1–5, R) from a convenience into an
actual entry method — you can't do fluent keyboard entry while every click is a
note placement.

### Cause 3 — depth has nowhere to live

Every property lives in one `⌃` popup that only appears for a **single**-note
selection. That's why the last 15 element types have no UI: there's no surface to
put them on, and nobody wants toolbar button #40. Note the shape of this problem
— it's not 15 features, it's one missing surface.

**Direction.** A **selection-driven inspector** (a panel/sheet reflecting whatever
is selected). It scales to arbitrary element types at ~zero marginal UI cost, and
it's the standard answer in the reference class for exactly this reason. Pair it
with categorized palettes for *insertion* (dynamics, lines, repeats, text), the
inspector for *modification*.

### Cause 4 — the canvas defeats a renderer that's already correct

The lag is **not** the engine, and (after `22f9e5f`) it is **not** single-part.
`crisp_notation` carefully routes every interactive setter — `ghostTarget`,
`caret`, `highlightedIds`, `suppressElementIds` — to `markNeedsPaint`, and
early-returns on a value-equal document. Single-part hover therefore costs **zero
layouts**, correctly. Multi-part costs **~4 full layouts per rebuild, across 2
frames**, because our canvas defeats each guard in turn:

1. **A fresh `Future` every build.** `multi_part_canvas.dart:108` passes
   `MusicFonts.load(...)` inline to `FutureBuilder`; `music_font.dart:110`
   returns `Future.value(cached)` — a **new instance** each call, never `==`. So
   `FutureBuilder` resubscribes and rebuilds a second time, on a second frame.
   The snapshot is then **ignored** (`builder: (context, _)`) — it reads
   `metadataOrNull` instead. This buys nothing and doubles everything.
2. **`PageMetrics` has no `==`.** `page_layout.dart:12` declares no
   `operator ==`, so the fresh instance at `multi_part_canvas.dart:122` fails the
   render object's identity guard → `markNeedsLayout()` on *every* build, even a
   pure hover. This also makes the deep `MultiPartScore ==` walk pure waste: it
   correctly concludes "equal, skip relayout", and then `metrics` forces the
   relayout anyway.
3. **A discarded probe layout.** `multi_part_canvas.dart:190` runs a full
   `layoutMultiPartPages` and throws away everything but one height double.
4. **`buildMultiPart()` is the one un-memoized builder** — its `ScoreDocument`
   sibling has `_scoreCache`/`_invalidate` (`score_document.dart:205`);
   `MultiPartDocument` has no equivalent, so it re-allocates every `Measure` and
   element per call (`multi_part_document.dart:173`).
5. **`_onMpDragUpdate` was missed by `22f9e5f`** (`:511`) — it `setState`s
   unconditionally, so multi-part note-drag costs ~4 full layouts *per pixel*.
   Its single-part twin `_onElementDragUpdate:802` is correctly guarded.

**Direction.** The fix is to *stop calling layout*, not to make layout faster —
1, 2, 4, 5 are each a handful of lines and together should take multi-part hover
from ~4 layouts per tick to **zero**. Then decouple the canvas from screen-level
`setState` (a `ValueNotifier` for hover/caret + a `ValueListenableBuilder` around
the canvas only) so pointer traffic can't rebuild the parts strip and input bar.

**The remaining ceiling is a genuine library ask.** `crisp_notation` has **no
incremental layout**: one keystroke in bar 400 of a 12-part score re-engraves all
parts × all measures × 2–3 passes (`multi_system.dart:99-140`, `:412`). Fixes
1–5 make our *interaction* free; they don't make a large *edit* cheap. A
dirty-measure-range API (or reusing the "natural" pass across edits) is the
scaling story for big scores — worth opening as a contract, but **only after**
1–5, because right now we'd be optimizing an engine we're calling 4× more than
we need to.

---

## The thing that isn't on the feature list: we can't round-trip our own saves

Worth separating out, because it reads as a papercut and isn't. `Save` writes
MusicXML into the Song Book (`_save:1431`), but `loadScore` is **lossy by
construction**: voice 1 only, **chord → first pitch only**, ties and
articulations dropped (`score_document.dart:747`, `:765`).

So **save → reopen silently destroys the user's work.** There is no native
document format and no lossless round-trip. Before any parity feature: a score
editor you can't reliably save and reopen isn't one, and every feature we add
above this line inherits the data loss. Cheap-ish, and it's the credibility
floor.

(Adjacent, same theme — now largely FIXED: MusicXML/`.mxl`, **MIDI, and ABC**
export all parts. MIDI + ABC went through our own `core/notation/
multi_part_export.dart` (`multiPartToMidi` = format-1 SMF one track/part;
`multiPartToAbc` = one `V:` voice/part). Only MEI / kern / MuseScore / LilyPond
still export the **active part only** — their library writers take a single
`Score`; the export sheet flags which. Those four remain a library ask.)

---

## The strategic tension worth naming

This is a music-education app for ages 6+. **Parity with the desktop reference
class is the wrong goal if it's read as parity of *surface*.** A kid opening the
Workshop should not meet an inspector, a mode switch, and a 40-button palette.

The goal is **capability parity with progressive disclosure** — already the
stated intent in WORKSHOP_PLAN.md ("simple by default … yet scales"), but the
architecture is what makes it honest. Two shelves on one document:

- **Sandbox** — today's surface, ~unchanged. Glyph strip + piano. No modes.
- **Studio** — inspector, input modes, palettes, page view, full meters/keys.

One document model, one renderer, two densities. This is also the *reason* Causes
1–3 are worth paying for: a first-class measure spine and an inspector are
invisible to the kid surface and load-bearing for the other one. Feature work
that can't hide itself behind a shelf toggle should be viewed with suspicion.

---

## Suggested order of attack

Ordered by *unblocking*, not by size.

- **A · Make it fast** ✅ **SHIPPED** (`1d9c804`) — Cause 4, fixes 1–5. Multi-part
  hover/drag now costs **zero layouts** (verified by counters through the real
  rebuild path). The discarded probe measured **~155–247ms per rebuild**; that
  was the lag. The engine ceiling (no incremental layout) is untouched and is
  now the *only* remaining perf story — see G.
- **B · Make it trustworthy** ✅ **SHIPPED** (`20fa35e`) — `loadScore` is now the
  exact inverse of `buildScore` for everything the element stream can hold, so
  **save → reopen is lossless** (chords, ties, articulations, dynamics and the
  pickup all used to be destroyed); and the export sheet now names what each
  format drops instead of silently writing one part of four. Voices, tuplets and
  mid-score changes are still dropped on load — those the flat model genuinely
  can't express, and they're C's job, not a bug here.
- **C · Make the document real** ✅ **RESOLVED — a different way than planned.**
  The measure-spine flip (Cause 1) was **retired** once slice 1 exposed its real
  cost (~60 mutation sites rewritten at once) and that it's the wrong
  architecture for a spill-mode editor (reflowed bars have no stable identity to
  anchor to). It turned out we **don't need the flip** to cash in D: bar
  attributes anchor to an **element id** (a side-map on the flat doc) and
  `buildScore` stamps them onto whichever bar the note reflows into. Slice 0
  (goldens) + slice 1 (pure `reflow()`) landed; everything else in the slice
  table is superseded by the id-anchor refinement. A first-class `Bar` only
  earns its keep for `RhythmPolicy.split` (done app-side without it). See the
  "Refinement" box under Cause 1.
- **D · Cash in the unlock** ✅ **SHIPPED (the notation-depth batch).** Mid-score
  clef/key/time, repeats, voltas + navigation, tuplets, full meters + keys,
  cross-bar splitting (`RhythmPolicy.split`), discontiguous id-set selection, and
  ornaments — all via id-anchors / `reflow` on the flat model, each
  byte-identity-guarded. The Score document also supports grace notes,
  mid-bar clef changes, a second voice and tempo marks.
- **E · Studio entry** includes keyboard shortcuts, input modes, the inspector
  and insertion palettes. See [current coverage](#current-score-and-tab-coverage).
- **F · Playback** supports synchronized voices, repeats, per-part mute, effects
  and practice loops. See [Playing a score](#playing-a-score).
- **G · Scale** ◐ **the layout ceiling is SHIPPED; the rest is open.** The
  large-score lag was fixed in crisp_notation (`198ef17`): justification is now
  regula-falsi (~3.8× fewer system layouts) instead of a fixed 24-step bisection.
  **Still open:** no incremental/dirty-range layout (each edit re-engraves the
  whole score's cheap natural pass — not worth a contract yet), the 256-note cap,
  page/print view, PDF.

---

## Open questions for the maintainer

1. ~~**Is Studio actually wanted?**~~ **Decided 2026-07-16: yes — two shelves.**
   Sandbox (today's kid surface, ~unchanged) + Studio (full capability), on one
   document and one renderer. So C–E are green-lit, and the shelf toggle is a
   design constraint on every later feature, not an afterthought.
2. **Where does the notation depth get taught?** If Studio exists, it's a second
   product surface with its own learnability burden — does it get primers /
   tutorials like the games do?
3. **How big is a realistic score?** The incremental-layout ask (G) is only worth
   opening if people write 30+ bars × 4+ parts. If real use is 8 bars × 2 parts,
   fixes A1–A5 end the performance story permanently.
