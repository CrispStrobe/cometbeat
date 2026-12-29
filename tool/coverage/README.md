# Coverage harness

`flutter test --coverage` aborts the **entire** run with
`Cannot add event while adding stream` the moment one test spawns an
isolate/process (our CLI round-trips, live-audio, procedural streamers). That
made a whole-suite coverage number impossible to collect directly.

`run.sh` routes around it: it excludes the known spawners, runs the rest in
batches under coverage, and if a batch still aborts (an unknown spawner) falls
back to per-file so only that one file is lost. `merge.py` then merges the lcov
parts (DA + BRDA by max hit) into `coverage/merged.info` and prints the worst-
covered files and the files no test loads.

The harness returns a failure if any VM file still fails after retries.
Inspect `coverage/parts/failed.txt` and `coverage/harness.log`. Manual CI
coverage runs also exercise the spawners without the collector. Browser
tests run separately in Chrome.

```bash
# from the repo root (wrap with the broken-Ruby env from CLAUDE.md if needed)
bash tool/coverage/run.sh          # ~45-75 min: writes coverage/parts/*.info
python3 tool/coverage/merge.py     # merges + reports; writes coverage/merged.info
```

Add `--branch-coverage` inside `run.sh`'s `run_cov` to also collect BRDA (branch)
records; `merge.py` already merges them.

## Baseline (2026-07-27)

Whole-`lib/` line coverage was **80.0%** (61,890 / 77,385 lines, 532 / 601
files loaded). The worst-covered files are almost all FFI / native-transcription
/ ONNX-model-store / plugin wrappers (integration-tested, not unit-testable) and
platform export-shell barrels; the pure-logic gaps the map surfaced were closed
to 100% file-by-file.

**Full findings, the per-file results table, the methodology, the two coverage
traps, and the unit-testable-ceiling analysis are in
[`docs/COVERAGE_REPORT.md`](../../docs/COVERAGE_REPORT.md).**

`coverage/` itself is gitignored; only this tooling is tracked.
