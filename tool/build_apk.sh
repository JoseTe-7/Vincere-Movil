#!/usr/bin/env bash
# Builds the Android APK with the offline web Viewer bundle inside it (SPEC §6, PLAN 5.1).
#
#   tool/build_apk.sh            # debug APK
#   tool/build_apk.sh --release  # release APK
#   tool/build_apk.sh --release --split-per-abi  # one release APK per CPU architecture
#
# 1. `flutter build web --release --no-web-resources-cdn` (lan flavor): CanvasKit and the other engine
#    resources are copied into build/web instead of being loaded from Google's CDN, because
#    the Camera has no Internet and browsers fetch everything from it.
# 2. Check the bundle references no external host (tool/check_web_bundle.sh).
# 3. Copy app/build/web to app/android/app/src/main/assets/web_viewer/ (Android native
#    assets, git-ignored), minus debug symbols. Not Flutter assets: the web build would then
#    contain the previous bundle recursively.
# 4. `flutter build apk`. MainActivity extracts the bundle to filesDir at runtime.
set -euo pipefail

mode="--debug"
split=()
for arg in "$@"; do
  case "$arg" in
    --release) mode="--release" ;;
    --debug) mode="--debug" ;;
    # One APK per CPU architecture (release only): arm64 alone is less than half the size.
    --split-per-abi) split=(--split-per-abi) ;;
    *) echo "Unknown argument: $arg (expected --debug, --release or --split-per-abi)" >&2; exit 2 ;;
  esac
done

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app_dir="$repo_root/app"
web_out="$app_dir/build/web"
assets_dir="$app_dir/android/app/src/main/assets/web_viewer"

cd "$app_dir"

# Build-time settings (Google Drive sign-in, remote-access relay). Without GOOGLE_SERVER_CLIENT_ID
# the APK cannot sign in to Google at all, which looks like "only the owner can connect": the owner
# runs from Android Studio with the define, everybody else gets the APK from here. Provide them with
# app/dart_defines.json (see dart_defines.example.json) or the environment variables of the same name.
dart_defines=()
if [ -f "$app_dir/dart_defines.json" ]; then dart_defines+=(--dart-define-from-file=dart_defines.json); fi
if [ -n "${GOOGLE_SERVER_CLIENT_ID:-}" ]; then dart_defines+=("--dart-define=GOOGLE_SERVER_CLIENT_ID=$GOOGLE_SERVER_CLIENT_ID"); fi
if [ -n "${RELAY_URL:-}" ]; then dart_defines+=("--dart-define=RELAY_URL=$RELAY_URL"); fi
if [ "${#dart_defines[@]}" -eq 0 ]; then
  echo "WARNING: no GOOGLE_SERVER_CLIENT_ID / dart_defines.json: Google Drive sign-in will not work in this APK." >&2
fi

# The bundle the Camera serves is the offline `lan` flavor: no Google defines, no drift web files.
echo "==> flutter build web --release --no-web-resources-cdn (lan flavor)"
flutter build web --release --no-web-resources-cdn --dart-define=VINCERE_WEB_FLAVOR=lan
bash "$repo_root/tool/strip_lan_bundle.sh" "$web_out"

# The bundle must not reach out to the Internet.
bash "$repo_root/tool/check_web_bundle.sh" "$web_out"

echo "==> Copying $web_out -> $assets_dir"
rm -rf "$assets_dir"
mkdir -p "$assets_dir"
cp -R "$web_out/." "$assets_dir/"
# CanvasKit debug symbols (~9 MB) are only useful to engine developers.
find "$assets_dir" -name '*.symbols' -delete

echo "==> flutter build apk $mode ${split[*]:-}"
flutter build apk "$mode" "${split[@]}" ${dart_defines[@]+"${dart_defines[@]}"}
