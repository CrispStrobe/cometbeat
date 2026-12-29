#!/usr/bin/env bash
# Xcode 27 remains the default. Only manual dispatch can request the
# standard macOS runner while Apple still accepts SDK 26 (ITMS-90725).
set -euo pipefail
uptime
memory_pressure -Q
df -h .
major=27
if [[ "$XCODE26_FALLBACK" == true ]]; then
  if [[ $(date -u +%Y%m%d) -ge 20270401 ]]; then
    echo "::error::Xcode 26 fallback expired in April 2027"
    exit 1
  fi
  major=26
fi
xc=$(ls -d /Applications/Xcode_"$major"*.app | sort -V | tail -1)
sudo xcode-select -s "$xc/Contents/Developer"
xcodebuild -version
sdk=$(xcrun --sdk "$1" --show-sdk-version)
echo "$1 SDK $sdk"
[[ "${sdk%%.*}" -ge "$major" ]]
