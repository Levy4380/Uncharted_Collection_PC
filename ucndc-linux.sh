#!/usr/bin/env bash
# Linux: starts the port launcher (launcher/uc_launcher.py) with the native build in out/ (bash
# build.sh). RecompLauncher's local build (recomplauncher.json in this folder) runs this file with
# the same --play arguments the Windows build's "Uncharted Launcher.exe" takes.
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
if [[ ! -x $here/out/gow3-probe ]]; then
    echo "No native build in $here/out: run bash build.sh first." >&2
    exit 1
fi
exec python3 "$here/launcher/uc_launcher.py" "$@"
