#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR/app"
flutter pub get
dart_defines=()
if [ -f dart_defines.json ]; then dart_defines+=(--dart-define-from-file=dart_defines.json); fi
if [ -n "${GOOGLE_SERVER_CLIENT_ID:-}" ]; then dart_defines+=("--dart-define=GOOGLE_SERVER_CLIENT_ID=$GOOGLE_SERVER_CLIENT_ID"); fi
if [ -n "${RELAY_URL:-}" ]; then dart_defines+=("--dart-define=RELAY_URL=$RELAY_URL"); fi
flutter build apk --debug ${dart_defines[@]+"${dart_defines[@]}"}
echo "APK: $ROOT_DIR/app/build/app/outputs/flutter-apk/app-debug.apk"
