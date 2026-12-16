#!/usr/bin/env bash
# Takes out of a LAN Viewer web bundle what only the Web App needs. Run before check_web_bundle.sh.
#
#   tool/strip_lan_bundle.sh app/build/web
#
# - sqlite3.wasm, drift_worker.js: the browser library of the Web App.
# - The Google Identity Services URL: google_sign_in_web is compiled into every web build and its
#   constructor, run at plugin registration (not at initialize()), injects that script. There is no
#   way to leave a plugin out of one web build, so the exact URL becomes an empty inline script:
#   nothing is requested.
set -euo pipefail

web_out="${1:?usage: strip_lan_bundle.sh <build/web>}"
rm -f "$web_out/sqlite3.wasm" "$web_out/drift_worker.js"
find "$web_out" -type f -name '*.js' -print0 \
  | xargs -0 sed -i 's#https://accounts\.google\.com/gsi/client#data:text/javascript,#g'
