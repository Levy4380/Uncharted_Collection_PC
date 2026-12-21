#!/usr/bin/env bash
# Builds dist/ucndc_pc-<version>-linux-x86_64.tar.gz: the release file RecompLauncher installs on
# Linux. It holds the sources (with the submodules and their patches), recomplauncher.json and
# setup-linux.sh; Easy Setup builds the game on the player's PC into the game's data folder.
# The name says linux and has no "source"/"src" in it: RecompLauncher skips source packages.
# Usage: bash packaging/linux/package_setup.sh
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."

version=$(git describe --tags --always)
name=ucndc_pc-$version-linux-x86_64
stage=out/package-setup/$name
rm -rf "$stage"
mkdir -p "$stage" dist

# The working tree's files git knows or would add (new files not committed yet too), and each
# submodule's: the fsr-vulkan patches build.sh applies are already in, so the package builds without
# git history. A submodule's own folder entry is a link in git, so tar takes files only.
{
    git ls-files -z -co --exclude-standard
    git submodule foreach --quiet --recursive 'git ls-files -z | sed -z "s|^|$displaypath/|"'
} | tar --null --no-recursion -cf - -T - | tar -xf - -C "$stage"
printf '%s\n' "$version" > "$stage/VERSION"

# fmt and the Vulkan headers setup-linux.sh builds against, at the versions this port is built with.
# Taken from out/deps (where they were fetched before), fetched there when missing.
fetch() {
    local dir=$1 tag=$2 url=$3
    [[ -d out/deps/$dir ]] || git clone --quiet --depth 1 --branch "$tag" "$url" "out/deps/$dir"
}
fetch fmt-src 11.1.4 https://github.com/fmtlib/fmt.git
fetch vkh-src v1.4.372 https://github.com/KhronosGroup/Vulkan-Headers.git
linux_deps=$stage/third_party/linux-deps
mkdir -p "$linux_deps/fmt" "$linux_deps/vulkan-headers"
tar -C out/deps/fmt-src --exclude=.git -cf - . | tar -xf - -C "$linux_deps/fmt"
cp -r out/deps/vkh-src/include out/deps/vkh-src/LICENSE.md "$linux_deps/vulkan-headers/"

archive=dist/$name.tar.gz
tar -czf "$archive" -C "$stage" .
echo "Built $PWD/$archive ($(du -h "$archive" | cut -f1))"
