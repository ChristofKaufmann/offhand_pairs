#!/bin/bash
# Runs the offhand scenarios in a real Luanti client inside a virtual X display
# and presses the keys each scenario asks for (hotbar slots, inventory, right
# mouse button, clicks) with xdotool.
# Needs: luanti, Xvfb, xdotool, ImageMagick.
# Usage: tests/run.sh <gameid> [display]   e.g. tests/run.sh mineclonia :82
# CREATIVE=true runs the creative-mode variant (creative inventory page).
set -u
GAME=${1:?usage: $0 <gameid> [display]}
DISP=${2:-:82}
CREATIVE=${CREATIVE:-false}
MOD_DIR=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
W=$TMP/world
mkdir -p "$W/worldmods" "$TMP/shots"
ln -s "$MOD_DIR" "$W/worldmods/offhand_pairs"
cp -r "$MOD_DIR/tests/offhandtest" "$W/worldmods/offhandtest"
printf 'gameid = %s\nbackend = sqlite3\ncreative_mode = %s\nenable_damage = true\n' "$GAME" "$CREATIVE" > "$W/world.mt"
printf 'screen_w = 1280\nscreen_h = 720\nenable_sound = false\nlanguage = en\nport = 30%03d\ncreative_mode = %s\nenable_damage = true\n' "${DISP#:}" "$CREATIVE" > "$TMP/client.conf"
LOG=$TMP/log.txt

Xvfb "$DISP" -screen 0 1280x720x24 >/dev/null 2>&1 & XP=$!
sleep 1
DISPLAY=$DISP luanti --go --world "$W" --name tester --config "$TMP/client.conf" --logfile "$LOG" >/dev/null 2>&1 & LP=$!

seen=""
for _ in $(seq 1500); do
	sleep 0.1
	grep -q "SUMMARY" "$LOG" 2>/dev/null && break
	r=$(grep -o "offhandtest\] ready [a-z0-9_]*" "$LOG" 2>/dev/null | tail -1 | awk '{print $3}')
	if [ -n "$r" ] && [ "$r" != "$seen" ]; then
		seen=$r
		WID=$(DISPLAY=$DISP xdotool search --class luanti 2>/dev/null | head -1)
		[ -n "$WID" ] && DISPLAY=$DISP xdotool windowfocus "$WID" 2>/dev/null
		line=$(grep -o "offhandtest\] ready .*" "$LOG" | tail -1)
		# key events: key@seconds presses a key, -key@seconds releases it,
		# button3 is the right mouse button, click:X:Y@seconds clicks at a
		# screen position, move:X:Y@seconds moves the mouse there,
		# shot@seconds takes a screenshot
		events=$(echo "$line" | sed 's/.* keys=\([^ ]*\).*/\1/' | tr , ' ')
		hold=$(echo "$line" | sed 's/.* hold=\([0-9.]*\).*/\1/')
		now=0; pressed=""
		for ev in $events; do
			k=${ev%@*}; t=${ev#*@}
			sleep "$(awk -v t="$t" -v n="$now" 'BEGIN { print (t > n ? t - n : 0) }')"
			now=$(awk -v t="$t" -v n="$now" 'BEGIN { print (t > n ? t : n) }')
			if [ "$k" = shot ]; then
				(DISPLAY=$DISP import -window root "$TMP/shots/$r.png") &
			elif [ "${k%%:*}" = click ]; then
				xy=${k#click:}
				DISPLAY=$DISP xdotool mousemove "${xy%:*}" "${xy#*:}" click 1
			elif [ "${k%%:*}" = move ]; then
				xy=${k#move:}
				DISPLAY=$DISP xdotool mousemove "${xy%:*}" "${xy#*:}"
			elif [ "$k" = button3 ]; then
				DISPLAY=$DISP xdotool mousedown 3; pressed="$pressed $k"
			elif [ "${k#-}" != "$k" ]; then
				DISPLAY=$DISP xdotool keyup "${k#-}"
			else
				DISPLAY=$DISP xdotool keydown "$k"; pressed="$pressed $k"
			fi
		done
		sleep "$(awk -v h="$hold" -v n="$now" 'BEGIN { print (h > n ? h - n : 0) }')"
		for k in $pressed; do
			if [ "$k" = button3 ]; then DISPLAY=$DISP xdotool mouseup 3; else DISPLAY=$DISP xdotool keyup "$k"; fi
		done
	fi
done
wait $(jobs -p | grep -vx -e "$LP" -e "$XP") 2>/dev/null   # pending screenshots
kill "$LP" 2>/dev/null; sleep 2; kill "$XP" 2>/dev/null
grep -E "offhandtest\] (result|allow|SUMMARY)|ERROR" "$LOG" | sed 's/^.*: //'
echo "Log and screenshots: $TMP"
grep -q "SUMMARY" "$LOG" && ! grep -q "FAIL" "$LOG"
