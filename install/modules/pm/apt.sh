#!/usr/bin/env bash

# Experimental support for Kali Rolling. Do not infer support for Debian or
# other apt-based distributions: their Qt and Quickshell versions may differ.
if ! declare -f os_release_get >/dev/null; then
    source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/../os_release.sh"
fi

PM_BOOTSTRAP_TOOLS=(python3 jq curl git lspci unzip fc-cache xz)
PM_EXTRA_PKGS=(fonts-jetbrains-mono fonts-font-awesome xdg-user-dirs xdg-utils xwayland xdg-desktop-portal-wlr libadwaita-1-0 libgtk-4-1
    qml6-module-qtmultimedia qml6-module-qtcore qml6-module-qtqml-workerscript
    qml6-module-qtquick-effects qml6-module-qtquick-particles qml6-module-qtquick-shapes qml6-module-qt-labs-folderlistmodel)
PM_SDDM_EXTRA_PKGS=(qt6-svg-plugins)
PM_AUDIO_BUILD_PKGS=(build-essential pkg-config libpipewire-0.3-dev)

declare -A PM_PKG_MAP=(
    [lspci]=pciutils [fc-cache]=fontconfig [xz]=xz-utils [zbar]=zbar-tools
    [tesseract]=tesseract-ocr [tesseract-data-eng]=tesseract-ocr-eng
    [qt6-multimedia]=qml6-module-qtmultimedia [networkmanager]=network-manager
    [libpulse]=libpulse0 [python]=python3 [qt6-wayland]=qt6-wayland
    [qt6-declarative]=qml6-module-qtquick [qt6-svg]=qt6-svg-plugins
)

pm_supports_os() {
    local id
    id="$(os_release_get ID "$(os_release_path)")"
    [ "${id,,}" = kali ]
}

pm_prepare_repos() { sudo apt-get update; }
pm_apt_install() {
    local name
    for name in "$@"; do
        if [ "$name" = sddm ]; then
            sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
            return $?
        fi
    done
    sudo apt-get install -y "$@"
}
pm_bootstrap_helper() { :; }
pm_full_upgrade() { :; }
pm_resolve_name() { printf '%s\n' "${PM_PKG_MAP[$1]:-$1}"; }
pm_bootstrap_install() {
    local pkg names=()
    for pkg in "$@"; do names+=("$(pm_resolve_name "$pkg")"); done
    sudo apt-get install -y "${names[@]}"
}
pm_is_installed() {
    local pkg="$1" name status
    case "$pkg" in
        matugen)
            local bin version
            bin="$(command -v matugen 2>/dev/null || true)"
            [ -n "$bin" ] || bin="$HOME/.local/bin/matugen"
            version="$("$bin" --version 2>/dev/null | sed -nE 's/.* ([0-9]+)\..*/\1/p')"
            [ -n "$version" ] && [ "$version" -ge 4 ]; return ;;
        satty) command -v satty >/dev/null 2>&1 || [ -x "$HOME/.local/bin/satty" ]; return ;;
        adw-gtk-theme) [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/themes/adw-gtk3" ] || [ -d /usr/share/themes/adw-gtk3 ]; return ;;
    esac
    name="$(pm_resolve_name "$pkg")"
    status="$(dpkg-query -W -f='${db:Status-Status}' "$name" 2>/dev/null)" || return 1
    [ "$status" = installed ]
}
pm_missing_pkgs() {
    local pkg
    for pkg in "$@"; do [ -n "$pkg" ] && { pm_is_installed "$pkg" || printf '%s\n' "$pkg"; }; done
    return 0
}
pm_install_release_binary() {
    local pkg="$1" url="$2" digest="$3" tmp found status=1
    tmp="$(mktemp -d)" || return 1
    if curl -fsSL --connect-timeout 15 --retry 3 "$url" -o "$tmp/release.tar.gz" \
        && printf '%s  %s\n' "$digest" "$tmp/release.tar.gz" | sha256sum -c --status \
        && tar -xzf "$tmp/release.tar.gz" -C "$tmp"; then
        found="$(find "$tmp" -type f -name "$pkg" -print -quit)"
        if [ -n "$found" ] && chmod +x "$found" && "$found" --version >/dev/null 2>&1 \
            && mkdir -p "$HOME/.local/bin" && install -m 755 "$found" "$HOME/.local/bin/$pkg"; then
            status=0
        fi
    fi
    rm -rf "$tmp"
    return "$status"
}
pm_install_theme() {
    local tmp themes status=1
    tmp="$(mktemp -d)" || return 1
    themes="${XDG_DATA_HOME:-$HOME/.local/share}/themes"
    if curl -fsSL --connect-timeout 15 --retry 3 https://github.com/lassekongo83/adw-gtk3/releases/download/v6.5/adw-gtk3v6.5.tar.xz -o "$tmp/theme.tar.xz" \
        && printf '%s  %s\n' a81780fadfc432be0fc3d89c4ebb41aa28e4f032d42c36f9789c57dd10cfa41c "$tmp/theme.tar.xz" | sha256sum -c --status \
        && mkdir -p "$themes" && tar -xJf "$tmp/theme.tar.xz" -C "$themes" \
        && [ -d "$themes/adw-gtk3" ]; then status=0; fi
    rm -rf "$tmp"
    return "$status"
}
pm_install_batch() {
    local pkg names=() rest=()
    PM_BATCH_LEFT=("$@")
    for pkg in "$@"; do
        case "$pkg" in
            matugen|satty|adw-gtk-theme) rest+=("$pkg") ;;
            *) names+=("$(pm_resolve_name "$pkg")") ;;
        esac
    done
    if [ ${#names[@]} -eq 0 ] || pm_apt_install "${names[@]}"; then
        PM_BATCH_LEFT=("${rest[@]}")
    fi
}
pm_install_pkg() {
    local pkg="$1" arch
    arch="$(uname -m)"
    case "$pkg" in
        matugen)
            [ "$arch" = x86_64 ] || { echo 'Matugen release is only available for x86_64.' >&2; return 1; }
            pm_install_release_binary matugen https://github.com/InioX/matugen/releases/download/v4.2.0/matugen-4.2.0-x86_64.tar.gz a2e3b50e49ed6439999ba3c252ed04fabd98ee4e9d12e5e5dff2e66370569751 ;;
        satty)
            local digest
            case "$arch" in
                x86_64) digest=96bb0951186a86544d6815db88d89895a0f90927431b0a54dbc3d2da2785c1c2 ;;
                aarch64) digest=b810ec7513f330be1062c39fbe612da767d90afa202396b193d8860ace51c7e7 ;;
                *) echo 'Satty has no release for this architecture.' >&2; return 1 ;;
            esac
            pm_install_release_binary satty "https://github.com/gabm/Satty/releases/download/v0.23.0/satty-${arch}-unknown-linux-gnu.tar.gz" "$digest" ;;
        adw-gtk-theme) pm_install_theme ;;
        *) pm_apt_install "$(pm_resolve_name "$pkg")" ;;
    esac
}
pm_remove_pkg() { :; }
pm_remove_conflicting_pkg() { :; }
pm_upgrade_quickshell() { sudo apt-get install -y --only-upgrade quickshell; }

pm_enable_display_manager() {
    local dm="$1" init="$2" binary
    [ "$dm" = sddm ] && [ "$init" = systemd ] || return 1
    binary="$(command -v sddm)" || return 1
    printf '%s\n' "$binary" | sudo tee /etc/X11/default-display-manager >/dev/null || return 1
    sudo systemctl enable --force sddm.service
}

pm_configure_sddm_session() {
    local os virt
    os="$(os_release_get ID "$(os_release_path)")"
    virt="$(systemd-detect-virt 2>/dev/null || true)"
    [ "${os,,}" = kali ] && [ "$virt" = oracle ] || return 0
    sudo install -d /usr/local/libexec /etc/sddm.conf.d || return 1
    sudo tee /usr/local/libexec/serpantinum-sddm-wayland-session >/dev/null <<'EOF'
#!/bin/sh
case "$1" in
    sway|/usr/bin/sway)
        export XDG_SESSION_DESKTOP=sway
        [ ! -r "$HOME/.xsessionrc" ] || . "$HOME/.xsessionrc"
        ;;
esac
exec /usr/share/sddm/scripts/wayland-session "$@"
EOF
    sudo chmod 755 /usr/local/libexec/serpantinum-sddm-wayland-session || return 1
    printf '[Theme]\nCurrent=material-you\nThemeDir=/usr/share/sddm/themes\n\n[Wayland]\nSessionCommand=/usr/local/libexec/serpantinum-sddm-wayland-session\n' | sudo tee /etc/sddm.conf.d/zz-serpantinum-kali.conf >/dev/null
}
