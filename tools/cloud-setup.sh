#!/usr/bin/env bash
# Source this file in a shell, or pass a command to run with project tools.
set -e
base=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export GODOT_BIN="${GODOT_BIN:-/tmp/Godot_v4.4.1-stable_linux.x86_64}"
export ANDROID_HOME="${ANDROID_HOME:-/tmp/sdk}"
export VOLKHOV_TEMPLATE="${VOLKHOV_TEMPLATE:-/tmp/templates/android_release.apk}"
[[ -x "$GODOT_BIN" && "$("$GODOT_BIN" --version)" == 4.4.1.* ]] || { echo 'Set GODOT_BIN to Godot 4.4.1' >&2; return 1 2>/dev/null || exit 1; }
[[ -r "$VOLKHOV_TEMPLATE" && -x "$ANDROID_HOME/build-tools/35.0.0/apksigner" ]] || { echo 'Check VOLKHOV_TEMPLATE and ANDROID_HOME' >&2; return 1 2>/dev/null || exit 1; }
export PATH="$ANDROID_HOME/build-tools/35.0.0:$ANDROID_HOME/platform-tools:$PATH"
export PYTHONDONTWRITEBYTECODE=1
python -c 'import numpy, scipy.spatial, shapely; assert int(shapely.__version__.split(".")[0])>=2'
cd "$base/godot"
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
 if [[ $# -gt 0 ]]; then exec "$GODOT_BIN" "$@"; fi
 "$GODOT_BIN" --headless --check-only -s quay.gd
fi
