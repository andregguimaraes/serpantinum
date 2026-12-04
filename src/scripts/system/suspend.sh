#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK_SCRIPT="$(cd "$SCRIPT_DIR/.." && pwd)/lock.sh"

if ! bash "$LOCK_SCRIPT" --static; then
    message="Unable to confirm the screen is locked; suspend was cancelled."
    echo "$message" >&2
    if command -v notify-send &>/dev/null; then
        notify-send -u critical "Serpantinum" "$message" || true
    fi
    exit 1
fi

if command -v systemctl &>/dev/null && [ -d /run/systemd/system ]; then
    systemctl suspend && exit 0
fi

if command -v loginctl &>/dev/null; then
    loginctl suspend && exit 0
fi

if command -v dbus-send &>/dev/null; then
    dbus-send --system --print-reply --dest=org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager.Suspend boolean:true 2>/dev/null && exit 0
fi

if command -v zzz &>/dev/null; then
    zzz && exit 0
fi

if [ -w /sys/power/state ]; then
    echo mem > /sys/power/state
fi
