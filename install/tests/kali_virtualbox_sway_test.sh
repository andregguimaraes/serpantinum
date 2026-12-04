#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
export HOME="$temp"
source "$root/install/modules/deploy.sh"
os_release_path() { echo /ignored; }
os_release_get() { echo "${TEST_OS:-kali}"; }
systemd-detect-virt() { echo "${TEST_VM:-oracle}"; }
printf 'export EXISTING=value\n' > "$HOME/.xsessionrc"
configure_kali_virtualbox_sway niri
! grep -q serpantinum "$HOME/.xsessionrc"
TEST_VM=kvm configure_kali_virtualbox_sway sway
! grep -q serpantinum "$HOME/.xsessionrc"
TEST_OS=debian configure_kali_virtualbox_sway sway
! grep -q serpantinum "$HOME/.xsessionrc"
configure_kali_virtualbox_sway sway
configure_kali_virtualbox_sway sway
[ "$(grep -c '^# BEGIN serpantinum' "$HOME/.xsessionrc")" = 1 ]
result="$(XDG_SESSION_DESKTOP=sway bash -c 'source "$HOME/.xsessionrc"; printf "%s:%s:%s" "$EXISTING" "$WLR_RENDERER" "$QT_QUICK_BACKEND"')"
[ "$result" = 'value:pixman:software' ]
result="$(XDG_SESSION_DESKTOP=xfce bash -c 'source "$HOME/.xsessionrc"; printf "%s:%s" "${WLR_RENDERER-unset}" "${QT_QUICK_BACKEND-unset}"')"
[ "$result" = 'unset:unset' ]
edit_kali_virtualbox_sway remove
[ "$(cat "$HOME/.xsessionrc")" = 'export EXISTING=value' ]
echo 'Kali VirtualBox Sway tests passed'
