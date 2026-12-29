#!/usr/bin/env bash
# Resolve sibling packages without changing existing development checkouts.
# --check reports missing paths and revision drift without fetching anything.
# --checkout-only (CI) additionally requires the exact locked revisions.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-install}
case "$mode" in
  install|--check|--checkout-only) ;;
  *) echo "Usage: $0 [--check|--checkout-only]" >&2; exit 2 ;;
esac
failed=0
while read -r name revision; do
  case "$name" in
    crisp_notation) marker=packages/crisp_notation/pubspec.yaml ;;
    CrispEmbed) marker=flutter/crispembed/pubspec.yaml ;;
    onnx_runtime_dart) marker=pubspec.yaml ;;
    *) echo "Unknown sibling $name" >&2; exit 1 ;;
  esac
  [[ "$revision" =~ ^[0-9a-f]{40}$ ]] || exit 1
  dir="../$name"
  if [[ ! -e "$dir" && "$mode" != --check ]]; then
    # Stage in a temporary directory so an interrupted fetch is retryable.
    tmp=$(mktemp -d "../.$name.XXXXXXXX")
    git -C "$tmp" init -q
    git -C "$tmp" remote add origin "https://github.com/CrispStrobe/$name.git"
    git -C "$tmp" fetch --quiet --depth=1 --no-tags origin "$revision" </dev/null
    git -C "$tmp" checkout -q --detach FETCH_HEAD
    [[ ! -e "$dir" ]] || exit 1
    mv "$tmp" "$dir"
  fi
  if [[ ! -f "$dir/$marker" ]]; then
    echo "Missing $dir/$marker" >&2
    failed=1
    continue
  fi
  actual=$(git -C "$dir" rev-parse HEAD 2>/dev/null || echo unknown)
  printf '%-18s %s\n' "$name" "$actual"
  if [[ "$actual" != "$revision" ]]; then
    echo "  Expected $revision for CI and releases. Leaving your checkout untouched."
    if [[ "$mode" != install ]]; then failed=1; fi
  fi
done < tool/siblings.lock
[[ "$failed" == 0 ]] || exit 1
if [[ "$mode" == install ]]; then flutter pub get; fi
