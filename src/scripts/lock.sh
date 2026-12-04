#!/usr/bin/env bash

source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/caching.sh"
qs_ensure_cache "lock"

case "$1" in
    --static) action="activateStatic" ;;
    --reauth) action="restartAuth" ;;
    *) action="activate" ;;
esac

if ! timeout 3 quickshell -p "$MAIN_QML" ipc call lock "$action"; then
    echo "Could not request a screen lock." >&2
    exit 1
fi

[ "$action" = restartAuth ] && exit 0

# The IPC call only requests the lock. Wait for the compositor to report a
# secure session lock and for the lock surfaces to be displayed on all screens.
for ((attempt = 0; attempt < 50; attempt++)); do
    secure="$(timeout 2 quickshell -p "$MAIN_QML" ipc call lock secure 2>/dev/null || true)"
    [ "$secure" = true ] && exit 0
    sleep 0.1
done
echo "Could not confirm that the screen is locked." >&2
exit 1
