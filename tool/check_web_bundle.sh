#!/usr/bin/env bash
# Fails when a LAN Viewer web bundle would reach out to the Internet (SPEC §6).
#
#   tool/check_web_bundle.sh app/build/web
#
# Only for the `lan` flavor (--dart-define=VINCERE_WEB_FLAVOR=lan): the Web App talks to Google.
# Run tool/strip_lan_bundle.sh on the bundle first.
# Two Google URLs are compiled in as defaults and are neutralized, so they are removed before the
# search (exact strings only, never whole domains):
# - www.gstatic.com/flutter-canvaskit in flutter.js: only used when useLocalCanvasKit is false.
# - fonts.gstatic.com/s/ in main.dart.js: default fontFallbackBaseUrl, overridden in
#   web/flutter_bootstrap.js.
set -euo pipefail

web_out="${1:?usage: check_web_bundle.sh <build/web>}"
external='gstatic\.com|googleapis\.com|accounts\.google\.com|youtube\.com/iframe_api|fonts\.google|unpkg\.com|jsdelivr\.net'
neutralized='https://www\.gstatic\.com/flutter-canvaskit|https://fonts\.gstatic\.com/s/'

echo "==> Checking the web bundle for external hosts"
grep -q '"useLocalCanvasKit":true' "$web_out/flutter_bootstrap.js" \
  || { echo "ERROR: flutter_bootstrap.js does not use local CanvasKit." >&2; exit 1; }
grep -q 'fontFallbackBaseUrl' "$web_out/flutter_bootstrap.js" \
  || { echo "ERROR: flutter_bootstrap.js does not override fontFallbackBaseUrl." >&2; exit 1; }
hits="$(find "$web_out" -type f ! -name '*.symbols' -print0 \
  | xargs -0 sed -E "s#${neutralized}##g" | grep -aoE ".{0,60}(${external}).{0,60}" || true)"
if [ -n "$hits" ]; then
  echo "$hits" >&2
  echo "ERROR: the web bundle references an external host." >&2
  exit 1
fi
echo "    clean"
