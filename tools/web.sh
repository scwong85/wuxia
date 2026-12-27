#!/usr/bin/env bash
# Builds the browser version into build/web. With "serve" it then offers it on http://localhost:8060
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
"${GODOT:-godot}" --headless --export-release Web build/web/index.html
test -s build/web/index.pck
python3 tools/patch_worker.py
if [[ "${1:-}" == serve ]]; then python3 -m http.server 8060 --directory build/web; fi
