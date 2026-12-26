#!/bin/bash
# Takes the screenshots for the README in a real Luanti client inside a virtual
# X display (Mineclonia only) and draws the colored lines with draw_lines.py.
# Needs: luanti, Xvfb, xdotool, ImageMagick, rsvg-convert, python3.
# Usage: tests/screenshots.sh [display]
# Output: a temp dir; look at the images, then copy them to screenshots/.
set -u
DISP=${1:-:86}
MOD_DIR=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
W=$TMP/world
mkdir -p "$W/worldmods" "$TMP/raw" "$TMP/out"
ln -s "$MOD_DIR" "$W/worldmods/offhand_pairs"
cp -r "$MOD_DIR/tests/offhandshow" "$W/worldmods/offhandshow"
printf 'gameid = mineclonia\nbackend = sqlite3\ncreative_mode = false\nenable_damage = false\n' > "$W/world.mt"
# twice the usual size for sharp images; draw_lines.py relies on these positions
printf 'screen_w = 2560\nscreen_h = 1440\nhud_scaling = 2\ngui_scaling = 2\nenable_sound = false\nlanguage = en\nport = 30%03d\nenable_damage = false\nfps_max = 20\nmobs_spawn = false\n' "${DISP#:}" > "$TMP/client.conf"
LOG=$TMP/log.txt

Xvfb "$DISP" -screen 0 2560x1440x24 >/dev/null 2>&1 & XP=$!
sleep 1
export DISPLAY=$DISP
luanti --go --world "$W" --name tester --config "$TMP/client.conf" --logfile "$LOG" >/dev/null 2>&1 & LP=$!
for _ in $(seq 180); do sleep 0.5; grep -q "offhandshow\] ready" "$LOG" 2>/dev/null && break; done

key() { xdotool keydown "$1"; sleep 0.12; xdotool keyup "$1"; }
xdotool windowfocus "$(xdotool search --class luanti | head -1)"
# the name of the selected item is shown for some seconds
key 1; sleep 4; import -window root "$TMP/raw/slot1.png"
key 2; sleep 4; import -window root "$TMP/raw/slot2.png"
key 1; sleep 0.5; key i; sleep 1.5; import -window root "$TMP/raw/inventory.png"
kill "$LP" 2>/dev/null; sleep 2; kill "$XP" 2>/dev/null

grep -E "ERROR" "$LOG" | head -5
grep -q "offhandshow\] ready" "$LOG" || { echo "The scene was not ready in time, log: $LOG"; exit 1; }
python3 "$MOD_DIR/tests/draw_lines.py" "$TMP/raw" "$TMP/out" && echo "Screenshots: $TMP/out"
