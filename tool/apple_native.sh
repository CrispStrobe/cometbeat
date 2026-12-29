#!/usr/bin/env bash
# Flutter path pods may skip prepare_command. Stage the matching native
# libraries explicitly in the CI checkout before CocoaPods resolves them.
set -euo pipefail
platform=$1
plugin=../CrispEmbed/flutter/crispembed
version=$(awk '/^version:/{print $2}' "$plugin/pubspec.yaml")
case "$version/$platform" in
  0.17.21/ios) sha=a40953699f588ce7cb884a21324cc001218fe6cf328dca6051bd9a4cf87db7a3 ;;
  0.17.21/macos) sha=2a8bdbcb199ecd128de72bc84947a457435c20946969da6f0e3780822b6cf14d ;;
  *) echo "Missing release digest for CrispEmbed $version/$platform" >&2; exit 1 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 "https://github.com/CrispStrobe/CrispEmbed/releases/download/v$version/crispembed-$platform-arm64.tar.gz" -o "$tmp/lib.tgz"
echo "$sha  $tmp/lib.tgz" | shasum -a 256 -c -
tar -xzf "$tmp/lib.tgz" -C "$tmp"
dest="$plugin/$platform/Libs"
mkdir -p "$dest"
if [ "$platform" = ios ]; then
  find "$tmp" -name libcrispembed-static.a -exec cp {} "$dest/" \;
  test -s "$dest/libcrispembed-static.a"
else
  find "$tmp" -name '*.dylib' -exec cp -P {} "$dest/" \;
  sh "$plugin/macos/flatten_dylibs.sh" --check "$dest"
  test -s "$dest/libcrispembed.dylib"
fi
for notice in NOTICE.marker NOTICE.teleocr Apache-2.0.txt; do
  if [ -f "$tmp/$notice" ]; then
    cp "$tmp/$notice" "$plugin/$platform/Notices/$notice"
  fi
done
