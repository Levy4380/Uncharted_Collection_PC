#!/usr/bin/env bash
# Linux: starts the port launcher (launcher/uc_launcher.py) with the native build. RecompLauncher
# runs this file with the same --play arguments the Windows build's "Uncharted Launcher.exe" takes.
# Where the build is: the game's data folder when RecompLauncher's setup built it there
# (setup-linux.sh, RECOMPLAUNCHER_DATA/bin), else out/ (bash build.sh, a checkout of the sources).
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
built=${RECOMPLAUNCHER_DATA:+$RECOMPLAUNCHER_DATA/bin}
if [[ -n $built && -x $built/gow3-probe ]]; then
    export GOW3_BIN_DIR=$built
elif [[ ! -x $here/out/gow3-probe ]]; then
    echo "No native build: set the game up again in RecompLauncher, or run bash build.sh in $here." >&2
    exit 1
fi
exec python3 "$here/launcher/uc_launcher.py" "$@"
