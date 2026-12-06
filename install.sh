#!/usr/bin/env bash
set -euo pipefail

version=4.7.2
root_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
project="$root_dir/godot"
bin_dir="${CASSINO_BIN_DIR:-$HOME/.local/bin}"

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

[[ $(uname -s) == Linux ]] || fail "This installer supports Linux. See docs/install.md for the Godot Editor method."
[[ -f "$project/project.godot" ]] || fail "Run this script from a complete copy of the repository."

matches_version() {
    local installed_version
    installed_version=$("$1" --version 2>/dev/null) || return 1
    [[ "$installed_version" == "$version.stable"* ]]
}

engine=""
if [[ -n ${GODOT_BIN:-} ]]; then
    engine=$(command -v -- "$GODOT_BIN") || fail "GODOT_BIN does not point to an executable."
    matches_version "$engine" || fail "GODOT_BIN must be Godot $version stable."
else
    for name in godot4 godot; do
        if candidate=$(command -v "$name") && matches_version "$candidate"; then
            engine="$candidate"
            break
        fi
    done
fi

if [[ -z "$engine" ]]; then
    case $(uname -m) in
        x86_64)
            arch=x86_64
            checksum=cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4
            ;;
        aarch64|arm64)
            arch=arm64
            checksum=5dd0d86405cf7e8adf79fb6377b38ba682a2846cb378ffe5364f38c01ad29b9d
            ;;
        *) fail "Automatic engine download supports Linux x86-64 and ARM64. Set GODOT_BIN to Godot $version stable for your machine." ;;
    esac

    filename="Godot_v$version-stable_linux.$arch"
    engine_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cassino-after-hours"
    engine="$engine_dir/$filename"
    if [[ ! -x "$engine" ]] || ! matches_version "$engine"; then
        for tool in curl sha256sum unzip; do
            command -v "$tool" >/dev/null || fail "Install $tool, then run this script again."
        done
        mkdir -p -- "$engine_dir"
        download=$(mktemp -d "$engine_dir/download.XXXXXXXX")
        trap 'rm -rf -- "$download"' EXIT
        printf 'Downloading Godot %s from the official release.\n' "$version"
        curl --fail --location --retry 3 --silent --show-error \
            "https://github.com/godotengine/godot-builds/releases/download/$version-stable/$filename.zip" \
            --output "$download/godot.zip"
        printf '%s  %s\n' "$checksum" "$download/godot.zip" | sha256sum --check --status ||
            fail "Godot download failed checksum verification."
        unzip -p "$download/godot.zip" "$filename" > "$download/godot"
        chmod 755 "$download/godot"
        matches_version "$download/godot" || fail "Could not run Godot $version on this machine."
        mv -f -- "$download/godot" "$engine"
    fi
fi

# Write absolute paths so the launcher also works outside the checkout.
engine=$(realpath -- "$engine")
project=$(realpath -- "$project")
mkdir -p -- "$bin_dir"
bin_dir=$(realpath -- "$bin_dir")
launcher="$bin_dir/cassino-after-hours"
if [[ -e "$launcher" || -L "$launcher" ]] &&
   { [[ ! -f "$launcher" || -L "$launcher" ]] || ! grep -Fxq '# Cassino After Hours launcher' "$launcher"; }; then
    fail "A different file is already installed at $launcher. Set CASSINO_BIN_DIR to use another directory."
fi

printf 'Importing Cassino After Hours. The first import can take a few minutes.\n'
"$engine" --headless --path "$project" --editor --import --quit

launch_tmp=$(mktemp "$bin_dir/.cassino-after-hours.XXXXXXXX")
{
    printf '%s\n' '#!/usr/bin/env bash' '# Cassino After Hours launcher'
    printf 'engine=%q\nproject=%q\n' "$engine" "$project"
    cat <<'LAUNCHER'
if [[ ! -x "$engine" || ! -f "$project/project.godot" ]]; then
    printf '%s\n' 'Run install.sh again from the Cassino After Hours checkout.' >&2
    exit 1
fi
exec "$engine" --path "$project" "$@"
LAUNCHER
} > "$launch_tmp"
chmod 755 "$launch_tmp"
mv -f -- "$launch_tmp" "$launcher"

printf '\nInstalled. Start the game with:\n  %q\n' "$launcher"
