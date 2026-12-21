#!/usr/bin/env bash
# RecompLauncher's Easy Setup step on Linux (recomplauncher.json, "prepare"): builds the native game
# from this folder's sources into the game's data folder, so the release folder only holds sources
# and the build sits where the launcher keeps builds.
# Usage: setup-linux.sh --out <folder>   (the launcher passes {data})
# Prints "progress <0..1> <text>" lines for the setup screen; ucndc-linux.sh plays from <folder>/bin.
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
cd -- "$here"

data=
while (( $# )); do
    case $1 in
    --out) data=$2; shift 2 ;;
    --out=*) data=${1#--out=}; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
    esac
done
if [[ -z $data ]]; then echo 'Usage: setup-linux.sh --out <folder>' >&2; exit 2; fi
mkdir -p "$data"
data=$(cd -- "$data" && pwd)

# What the build needs from the system, said all at once so the player installs it in one go.
missing=()
command -v cc >/dev/null || command -v gcc >/dev/null || command -v clang >/dev/null || missing+=('a C compiler (gcc or clang)')
command -v cmake >/dev/null || missing+=(cmake)
command -v ninja >/dev/null || missing+=(ninja)
command -v git >/dev/null || missing+=(git)
command -v python3 >/dev/null || missing+=(python3)
if ! command -v pkg-config >/dev/null; then
    missing+=(pkg-config)
else
    for lib in vulkan sdl3 libavcodec libavutil libswscale; do
        pkg-config --exists "$lib" || missing+=("$lib (development files)")
    done
fi
if (( ${#missing[@]} )); then
    printf 'Missing: %s.\n' "$(IFS=,; echo "${missing[*]}" | sed 's/,/, /g')"
    echo 'Install them with your distribution'"'"'s package manager, then press Set Up again.'
    exit 1
fi

# The build's identity: this release (VERSION, written when the source package is made) or the
# commit, and the build script. The same identity with the programs in place: nothing to do.
if [[ -f VERSION ]]; then
    version=$(<VERSION)
else
    version=$(git rev-parse HEAD 2>/dev/null || echo unknown)
fi
key="$version $(sha256sum build.sh | cut -c1-16)"
bin=$data/bin
stamp=$data/build.id
if [[ -f $stamp && $(<"$stamp") == "$key" && -x $bin/gow3-probe && -f $bin/gpu/libgow3gpu.so ]]; then
    echo 'progress 1 Already built'
    exit 0
fi
# Taken away before building, so a build cut short never looks finished.
rm -f -- "$stamp"

# Newer fmt and Vulkan headers than many distributions have (fmt 11, Vulkan 1.4): the package carries
# their sources (packaging/linux/package_setup.sh). Built once into the data folder; CMake finds them
# through CMAKE_PREFIX_PATH before the system's.
# A checkout of the repository has no package: the sources packaging/linux/package_setup.sh fetched
# into out/deps are used instead, when they're there.
fmt_src=$here/third_party/linux-deps/fmt
vkh_include=$here/third_party/linux-deps/vulkan-headers/include
if [[ ! -d $fmt_src && -d $here/out/deps/fmt-src ]]; then
    fmt_src=$here/out/deps/fmt-src
    vkh_include=$here/out/deps/vkh-src/include
fi
if [[ -d $fmt_src ]]; then
    prefix=$data/deps/prefix
    if [[ ! -f $prefix/lib/libfmt.a ]]; then
        echo 'progress 0.02 Building fmt'
        cmake -S "$fmt_src" -B "$data/deps/fmt-build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
            -DFMT_TEST=OFF -DFMT_DOC=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_INSTALL_PREFIX="$prefix" >/dev/null
        ninja -C "$data/deps/fmt-build" install >/dev/null
    fi
    mkdir -p "$prefix/include"
    cp -r "$vkh_include/." "$prefix/include/"
    export CMAKE_PREFIX_PATH=$prefix${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}
fi

echo 'progress 0.05 Building the game for Linux (the first time takes several minutes)'
# LTO off, as the port's own Linux build: GCC's LTO runs make on files in TMPDIR, and the launcher's
# temp folder sits in the library ("Recomp Library"), whose space breaks that makefile.
GOW3_LTO=${GOW3_LTO:-OFF} GOW3_BUILD_DIR=$data/build bash build.sh

echo 'progress 0.95 Putting the game in place'
mkdir -p "$bin/gpu"
install -m755 "$data/build/gow3-probe" "$data/build/gow3-gpu-capabilities" "$bin/"
install -m755 "$data/build/gpu/libgow3gpu.so" "$bin/gpu/"
printf '%s' "$key" > "$stamp"
echo 'progress 1 Built'
