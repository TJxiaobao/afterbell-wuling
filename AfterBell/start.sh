#!/bin/sh
set -eu
cd "$(dirname "$0")"
AFTERBELL_PORT=${AFTERBELL_PORT:-28661}
if [ -z "${AFTERBELL_PIN:-}" ]; then
    AFTERBELL_PIN=$(od -An -N4 -tu4 /dev/urandom | awk '{printf "%06d", 100000 + ($1 % 900000)}')
fi
case "$AFTERBELL_PIN" in
    [0-9][0-9][0-9][0-9][0-9][0-9]) ;;
    *) echo "AFTERBELL_PIN must be six digits" >&2; exit 1 ;;
esac
export AFTERBELL_PIN
printf 'After Bell | UDP %s | PIN %s\n' "$AFTERBELL_PORT" "$AFTERBELL_PIN"
exec ./AfterBell.x86_64 --headless -- --server --port "$AFTERBELL_PORT"
