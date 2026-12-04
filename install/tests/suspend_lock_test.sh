#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts/system" "$tmp/bin"
cp "$root/src/scripts/lock.sh" "$tmp/scripts/lock.sh"
cp "$root/src/scripts/system/suspend.sh" "$tmp/scripts/system/suspend.sh"
printf 'MAIN_QML=/test/Shell.qml\nqs_ensure_cache() { :; }\n' > "$tmp/scripts/caching.sh"
cat > "$tmp/bin/quickshell" <<'MOCK'
#!/usr/bin/env bash
case "${*: -1}" in
    activateStatic) [ "${LOCK_REQUEST_FAIL:-0}" = 0 ] ;;
    secure) printf '%s\n' "${LOCK_SECURE:-false}" ;;
    *) exit 1 ;;
esac
MOCK
cat > "$tmp/bin/loginctl" <<'MOCK'
#!/usr/bin/env bash
printf 'suspend\n' >> "$CALLS"
MOCK
cat > "$tmp/bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
printf 'suspend\n' >> "$CALLS"
MOCK
printf '#!/usr/bin/env bash\nexit 0\n' > "$tmp/bin/sleep"
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" CALLS="$tmp/calls"
export LOCK_SECURE=false
if bash "$tmp/scripts/system/suspend.sh" >/dev/null 2>&1; then echo 'Suspended without secure lock' >&2; exit 1; fi
[ ! -e "$CALLS" ]
export LOCK_SECURE=true
bash "$tmp/scripts/system/suspend.sh" >/dev/null
[ "$(cat "$CALLS")" = suspend ]
rm "$CALLS"
export LOCK_REQUEST_FAIL=1
if bash "$tmp/scripts/system/suspend.sh" >/dev/null 2>&1; then echo 'Suspended after lock IPC failed' >&2; exit 1; fi
[ ! -e "$CALLS" ]
echo 'Suspend lock tests passed'
