#!/usr/bin/env bash
set -euo pipefail

ROM="${1:?usage: capture_blastem.sh ROM OUTPUT_PNG [SECONDS]}"
OUTPUT="${2:?usage: capture_blastem.sh ROM OUTPUT_PNG [SECONDS]}"
SECONDS_TO_WAIT="${3:-4}"

mkdir -p "$(dirname "$OUTPUT")"
DISPLAY_NUM="${DISPLAY_NUM:-$((RANDOM % 80 + 90))}"
STARTED_XVFB=0
XVFB_PID=""
EMU_PID=""

cleanup() {
    if [[ -n "$EMU_PID" ]]; then
        kill "$EMU_PID" 2>/dev/null || true
        wait "$EMU_PID" 2>/dev/null || true
    fi
    if [[ "$STARTED_XVFB" == 1 && -n "$XVFB_PID" ]]; then
        kill "$XVFB_PID" 2>/dev/null || true
        wait "$XVFB_PID" 2>/dev/null || true
    fi
}
trap cleanup EXIT

if [[ "${USE_EXISTING_DISPLAY:-0}" != 1 ]]; then
    Xvfb ":$DISPLAY_NUM" -screen 0 640x480x24 >/dev/null 2>&1 &
    XVFB_PID=$!
    STARTED_XVFB=1
    export DISPLAY=":$DISPLAY_NUM"
    sleep 1
fi

blastem -g "$ROM" >"${OUTPUT}.blastem.log" 2>&1 &
EMU_PID=$!
sleep 1
if command -v xdotool >/dev/null 2>&1; then
    # BlastEm may show a harmless vsync warning under Xvfb. Dismiss it inside
    # the isolated display so the evidence frame contains the emulator output.
    xdotool key Return >/dev/null 2>&1 || true
fi
sleep "$SECONDS_TO_WAIT"

if command -v scrot >/dev/null 2>&1; then
    scrot "$OUTPUT"
elif command -v import >/dev/null 2>&1; then
    import -window root "$OUTPUT"
else
    echo "neither scrot nor ImageMagick import is installed" >&2
    exit 1
fi

echo "captured $OUTPUT on $DISPLAY (isolated=$STARTED_XVFB)"
