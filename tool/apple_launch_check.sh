#!/usr/bin/env bash
# Run on a fresh macOS CI runner after exporting the signed archive.
set -euo pipefail
export PATH="/usr/bin:$PATH"
echo "Runner capacity before launch check"
uptime
memory_pressure -Q
df -h .
case "$1" in
  ios)
    # Choose the latest installed iPhone runtime for the selected Xcode SDK.
    sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
    udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
prefix = "com.apple.CoreSimulator.SimRuntime.iOS-" + sys.argv[1] + "-"
choices = [(tuple(map(int, key.split("iOS-")[1].split("-"))), device["udid"])
           for key, devices in json.load(sys.stdin)["devices"].items()
           if key.startswith(prefix) for device in devices
           if device["name"].startswith("iPhone")]
if not choices:
    sys.exit("No iPhone for SDK " + sys.argv[1])
print(max(choices)[1])' "${sdk%%.*}")
    # CrispEmbed's static archive targets real iPhones only. Keep the
    # signed IPA intact and omit that archive for this simulator launch.
    spec=../CrispEmbed/flutter/crispembed/ios/crispembed.podspec
    project=ios/Runner.xcodeproj/project.pbxproj
    tmp=$(mktemp -d)
    cp "$spec" "$tmp/spec"
    cp "$project" "$tmp/project"
    restore_simulator_inputs() {
      cp "$tmp/spec" "$spec"
      cp "$tmp/project" "$project"
      rm -rf "$tmp"
      if [[ ${booted:-no} == yes ]]; then xcrun simctl shutdown "$udid"; fi
    }
    trap restore_simulator_inputs EXIT
    if [[ $(uname -m) == x86_64 ]]; then
      # The speech framework has only arm64 slices. The device IPA
      # already contains the signed framework, verified before this step.
      sed '/crispasr\.xcframework/d' "$tmp/project" > "$project"
    fi
    sed -e 's/s\.vendored_libraries =/s.preserve_paths =/' \
        -e '/^  s\.user_target_xcconfig = {/,/^  }/d' "$tmp/spec" > "$spec"
    env -u GEM_HOME -u GEM_PATH -u RUBYOPT pod install --project-directory=ios
    # Booting the simulator before compiling starves Xcode on small hosts.
    uptime
    memory_pressure -Q
    nice -n 10 flutter build ios --simulator --debug --no-pub
    booted=yes
    xcrun simctl bootstatus "$udid" -b
    xcrun simctl install "$udid" build/ios/iphonesimulator/Runner.app
    launch=$(xcrun simctl launch "$udid" "$BUNDLE_ID")
    echo "$launch"
    pid=${launch##* }
    sleep 15
    xcrun simctl spawn "$udid" launchctl list |
      awk -v pid="$pid" -v app="$BUNDLE_ID" '$1 == pid && index($0,app) {print; alive=1} END {exit !alive}'
    ;;
  macos)
    # The App Store archive requires a receipt. Test a separately signed
    # copy on the disposable runner, preserving the release sandbox.
    app="$RUNNER_TEMP/CometBeat.app"
    ditto "$2" "$app"
    codesign --force --sign - --entitlements macos/Runner/Release.entitlements "$app"
    "$app/Contents/MacOS/CometBeat" &
    pid=$!
    sleep 15
    kill -0 "$pid"
    kill "$pid"
    ;;
  *) exit 2 ;;
esac
echo "CometBeat was running after 15 seconds"
