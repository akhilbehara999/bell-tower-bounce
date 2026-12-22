#!/usr/bin/env bash
# Build three aligned unsigned APKs from the official Godot release template.
# Never put production signing keys or credentials in this source tree.
set -euo pipefail
project="$(cd "${1:-$(dirname "$0")/..}" && pwd)"
mkdir -p "${2:-$project/dist/android}"
output="$(cd "${2:-$project/dist/android}" && pwd)"
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-}}"
: "${JAVA_HOME:?Set JAVA_HOME to a Java 21 JDK}"
: "${ANDROID_SDK_ROOT:?Set ANDROID_SDK_ROOT to the Android SDK directory}"
: "${GODOT_BIN:=godot}"
: "${ANDROID_RELEASE_TEMPLATE:?Set ANDROID_RELEASE_TEMPLATE to the official Godot 4.8 android_release.apk}"
ANDROID_RELEASE_TEMPLATE="$(realpath "$ANDROID_RELEASE_TEMPLATE")"
tools="$ANDROID_SDK_ROOT/build-tools/36.1.0"
for f in "$tools/aapt" "$tools/zipalign" "$tools/apksigner"; do
  test -x "$f" || { echo "Missing: $f" >&2; exit 1; }
done
"$GODOT_BIN" --version | grep -F '4.8.stable.official.6b1d9928d'
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/project" "$work/config/godot" "$work/data" "$work/cache"
tar --exclude=.godot --exclude=.git --exclude=dist -C "$project" -cf - . | tar -C "$work/project" -xf -
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
cat >"$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_SDK_ROOT"
SETTINGS
python3 - "$work/project/export_presets.cfg" "$ANDROID_RELEASE_TEMPLATE" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
s=p.read_text()
sections=s.split("[preset.")
for i,section in enumerate(sections):
    if 'platform="Android"' in section:
        # .options follows the main section, so update it separately below.
        assert 'name="Android ' in section
    if 'architectures/arm64-v8a=' in section:
        assert 'package/signed=false' in section
        assert 'version/code=2' in section and 'version/name="1.1.0"' in section
        section = section.replace('custom_template/release=""', f'custom_template/release="{sys.argv[2]}"')
        sections[i]=section
p.write_text("[preset.".join(sections))
PY
"$GODOT_BIN" --headless --path "$work/project" --editor --import
for spec in 'Android ARM64|arm64-v8a|arm64' 'Android ARMv7|armeabi-v7a|armv7' 'Android x86_64|x86_64|x86_64'; do
  IFS='|' read -r preset abi label <<<"$spec"
  raw="$work/$label-raw.apk"
  apk="$output/Bell-Tower-Bounce-1.1.0-Android-$label-unsigned.apk"
  "$GODOT_BIN" --headless --path "$work/project" --export-release "$preset" "$raw"
  test -s "$raw"
  "$tools/zipalign" -f -P 16 4 "$raw" "$apk"
  "$tools/zipalign" -c -P 16 4 "$apk"
  unzip -tq "$apk"
  "$tools/aapt" dump badging "$apk" >"$work/badging-$label.txt"
  grep -F "package: name='com.akgames.belltowerbounce' versionCode='2' versionName='1.1.0'" "$work/badging-$label.txt"
  grep -F "native-code: '$abi'" "$work/badging-$label.txt"
  actual_abis="$(unzip -Z1 "$apk" | sed -n 's,^lib/\([^/]*\)/.*\.so$,\1,p' | sort -u)"
  test "$actual_abis" = "$abi"
  # Release signing is a separate authorized operation.
  if "$tools/apksigner" verify "$apk" >/dev/null 2>&1; then
    echo "Unexpected signed APK: $apk" >&2; exit 1
  fi
  printf 'Verified unsigned, aligned, ABI %s: %s\n' "$abi" "$apk"
done
(cd "$output" && sha256sum *-unsigned.apk > SHA256SUMS.txt)
