#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" OS_RELEASE_FILE="$TMP/os-release"
mkdir -p "$HOME"
printf 'ID=kali\nID_LIKE=debian\n' > "$OS_RELEASE_FILE"
source "$ROOT/install/modules/pm.sh"
[ "$PM_NAME" = apt ]
pm_supports_os
[ "$(pm_resolve_name networkmanager)" = network-manager ]
[ "$(pm_resolve_name tesseract-data-eng)" = tesseract-ocr-eng ]
[ "$(pm_resolve_name lspci)" = pciutils ]
printf 'ID=debian\n' > "$OS_RELEASE_FILE"
if pm_supports_os; then echo 'Debian must not be accepted as tested Kali' >&2; exit 1; fi
printf 'ID=kali\nID_LIKE=debian\n' > "$OS_RELEASE_FILE"
# Model dpkg's distinction between installed and unpacked packages.
dpkg-query() {
    case "${*: -1}" in
        kitty) printf installed ;;
        jq) printf unpacked ;;
        *) return 1 ;;
    esac
}
[ "$(pm_missing_pkgs kitty jq tesseract)" = $'jq\ntesseract' ]
mkdir -p "$HOME/.local/bin"
printf '#!/bin/sh\nexit 0\n' > "$HOME/.local/bin/satty"
chmod +x "$HOME/.local/bin/satty"
pm_is_installed satty
mkdir -p "$HOME/.local/share/themes/adw-gtk3"
pm_is_installed adw-gtk-theme
sudo() { printf '%s\n' "$*" > "$TMP/sudo-args"; }
pm_apt_install sddm qt6-svg-plugins
[ "$(cat "$TMP/sudo-args")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y sddm qt6-svg-plugins' ]
pm_apt_install kitty
[ "$(cat "$TMP/sudo-args")" = 'apt-get install -y kitty' ]
printf 'Kali package manager tests passed\n'
