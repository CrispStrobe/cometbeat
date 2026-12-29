# Curriculum and game tasks

[Main work plan](../PLAN.md) · [Concept map](../lib/core/curriculum/concept_map.dart) · [History](HISTORY.md)

## Learning and review

- [ ] **H2** Observe how children return to a lesson using Continue and find Studio tools on new and existing installs. Record mis-taps and decide the default for returning players.
- [ ] **H10** Map each remaining review namespace to a dedicated runner. Start with sorting or play-along, accept `reviewItemIds` and verify that the round presents only due items and updates each result once.
- [ ] Compare the [curriculum](../lib/core/curriculum/curriculum.dart) and [coverage report](../lib/core/curriculum/coverage_gaps.dart) against the game registry. For each new concept, pair a short lesson with a practice round and a review item. Run `test/curriculum_coverage_test.dart`.
- [ ] Scope a higher-level syllabus with original examples of form, harmony and analysis. Track the source and license of each example. Test that a learner can move from a marked passage to a matching exercise.
- [ ] Audit first-run tutorials for new games in English and German. Test skip, replay, narration and silent mode, then check small phone widths with `test/layout_audit_test.dart`.
- [ ] Test whether grouping the reading games by clef or skill shortens the route to a chosen exercise without hiding due reviews.

## Practice and instrument games

- [ ] Profile [Note Highway](NOTE_HIGHWAY.md) on a low-end phone with audio running. Measure dropped frames and input lag on a long score. Check keyboard range stability, hand assignment on imported scores and recovery from noisy microphone input.
- [ ] Prototype generated sight reading at a fixed clef, meter and level. Reproduce rounds from a seed, avoid immediate repeats and compare grading on early, late and omitted notes.
- [ ] Test an ear-only melody recall round with three to five notes and a duration game that asks for the longest note. Check scoring without a time limit at the first level.
- [ ] Evaluate split-hand rhythm and movement call-and-response rounds. Compare independent timing for the two hands and provide touch input for players who cannot use motion.
- [ ] Scope violin, viola and bass exercises with instrument-specific tuning, clef and fingering tables. Check open strings, first-position prompts and transitions to a full score.
- [ ] Test the path from an improvised drum or grid part through quantization to an editable track and score. Compare the original timing with the cleaned take and verify undo.
- [ ] Evaluate a color-coded note entry mode with a second visual cue for each color. Round-trip a short melody through MusicXML and MIDI.

## Family and classroom

- [ ] Prototype a parent view showing practice frequency, mastered skills and due reviews for one selected learner. Check switching, empty states and restored learners on a shared device.
- [ ] Sketch a teacher workflow for assigning a piece, receiving a pupil's file and reviewing progress. Decide what can remain on the device before scoping rosters, accounts or LMS integration.
