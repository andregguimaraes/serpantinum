#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$tmp/input/usr/bin"
printf '#!/bin/sh\nexit 0\n' > "$tmp/input/usr/bin/ski"
tar -czf "$tmp/ski-x86_64-linux.tar.gz" -C "$tmp/input" .
sha256sum "$tmp/ski-x86_64-linux.tar.gz" | sed 's|  .*/|  |' > "$tmp/SHA256SUMS"
export TEST_TMP="$tmp"
source "$root/install/modules/ski.sh"
t() { printf '%s' "$1"; }
ski_installed_version() { :; }
ski_release_json() {
    if [ "${TEST_NO_SUMS:-0}" = 1 ]; then
        printf '%s\n' '{"tag_name":"v1","assets":[{"name":"ski-x86_64-linux.tar.gz","browser_download_url":"https://example.invalid/ski-x86_64-linux.tar.gz"}]}'
    else
        printf '%s\n' '{"tag_name":"v1","assets":[{"name":"ski-x86_64-linux.tar.gz","browser_download_url":"https://example.invalid/ski-x86_64-linux.tar.gz"},{"name":"SHA256SUMS","browser_download_url":"https://example.invalid/SHA256SUMS"}]}'
    fi
}
curl() {
    local url= out= arg
    for arg in "$@"; do
        if [ "$out" = next ]; then out="$arg"; continue; fi
        [ "$arg" = -o ] && { out=next; continue; }
        case "$arg" in https://*) url="$arg";; esac
    done
    case "$url" in
        */SHA256SUMS) [ "${TEST_DOWNLOAD_FAIL:-0}" = 0 ] || return 1; cp "$TEST_TMP/SHA256SUMS" "$out" ;;
        */ski-x86_64-linux.tar.gz) cp "$TEST_TMP/ski-x86_64-linux.tar.gz" "$out" ;;
        *) return 1;;
    esac
}
ski_stage_install() { touch "$TEST_TMP/installed"; }
FAILED_PKGS=()
install_ski >/dev/null
[ -f "$tmp/installed" ]
rm "$tmp/installed"
for scenario in missing download mismatch; do
    FAILED_PKGS=()
    export TEST_NO_SUMS=0 TEST_DOWNLOAD_FAIL=0
    case "$scenario" in
        missing) TEST_NO_SUMS=1 ;;
        download) TEST_DOWNLOAD_FAIL=1 ;;
        mismatch) printf '%064d  ski-x86_64-linux.tar.gz\n' 0 > "$tmp/SHA256SUMS" ;;
    esac
    if install_ski >/dev/null 2>&1; then echo "Unexpected success: $scenario" >&2; exit 1; fi
    [ ! -e "$tmp/installed" ]
    [ "${FAILED_PKGS[*]}" = ski ]
done
# Fresh installations and absent/invalid settings default to off, while explicit choices persist.
source "$root/install/modules/version.sh"
[ "$(get_telemetry_enabled)" = false ]
mkdir -p "$(dirname "$VERSION_FILE")"
printf 'ENABLE_TELEMETRY="true"\n' > "$VERSION_FILE"
[ "$(get_telemetry_enabled)" = true ]
printf 'ENABLE_TELEMETRY="false"\n' > "$VERSION_FILE"
[ "$(get_telemetry_enabled)" = false ]
printf 'ENABLE_TELEMETRY="unknown"\n' > "$VERSION_FILE"
[ "$(get_telemetry_enabled)" = false ]
python3 - "$root/src/scripts/update" "$tmp/updater" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, sys.argv[1])
from paths import UpdatePaths
from telemetry import read_telemetry_config

state = Path(sys.argv[2])
state.mkdir()
paths = UpdatePaths.resolve(state_dir=state)
assert not read_telemetry_config(paths)[0]
for value, expected in (("true", True), ("false", False), ("unknown", False)):
    paths.version_state_file.write_text(f'ENABLE_TELEMETRY="{value}"\n')
    assert read_telemetry_config(paths)[0] is expected
PY
printf 'Security installer tests passed\n'
