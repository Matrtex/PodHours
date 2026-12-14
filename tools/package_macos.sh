#!/usr/bin/env bash
set -euo pipefail

arch="${1:?Missing target architecture}"
image="${2:?Missing output DMG path}"
if [[ "$(uname -m)" != "$arch" ]]; then
  printf 'The native launch check needs a %s runner.\n' "$arch" >&2
  exit 1
fi

scratch="$(mktemp -d)"
stage="$scratch/stage"
mount="$scratch/volume"
mkdir "$stage" "$mount"
trap 'rm -r -- "$scratch"' EXIT

app="$stage/PodsStats.app"
ditto build/DD/Build/Products/Release/PodsStatsMac.app "$app"
codesign --force --sign - --entitlements apple/Config/PodsStatsMac.entitlements --timestamp=none "$app"
ln -s /Applications "$stage/Applications"
hdiutil create -srcfolder "$stage" -volname PodHours -format UDZO -ov "$image"
for attempt in 1 2 3; do
  sleep 2
  if hdiutil verify "$image"; then
    break
  fi
  if [[ "$attempt" -eq 3 ]]; then
    exit 1
  fi
done
for attempt in 1 2 3; do
  if hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$image"; then
    break
  fi
  sleep 2
  if [[ "$attempt" -eq 3 ]]; then
    exit 1
  fi
done
trap 'hdiutil detach "$mount" && rm -r -- "$scratch"' EXIT

app="$mount/PodsStats.app"
codesign --verify --deep --strict "$app"
name="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")"
binary="$app/Contents/MacOS/$name"
actual="$(xcrun lipo -archs "$binary")"
printf 'Mounted app executable: %s (%s)\n' "$name" "$actual"
[[ "$actual" == "$arch" ]]
[[ "$(readlink "$mount/Applications")" == /Applications ]]

"$binary" > "$scratch/startup.log" 2>&1 &
pid=$!
sleep 5
if ! kill -0 "$pid" 2>/dev/null; then
  cat "$scratch/startup.log" >&2
  printf 'Packaged app exited during native startup.\n' >&2
  exit 1
fi
kill "$pid"
wait "$pid" || [[ "$?" -eq 143 ]]
printf 'Native startup passed: %s\n' "$arch"
