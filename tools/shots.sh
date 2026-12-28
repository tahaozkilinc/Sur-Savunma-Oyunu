#!/bin/sh
# tools/shots.sh CIKTI_KLASORU 5,20,60 [bot modu]
mkdir -p "$1"
xvfb-run -a godot --audio-driver Dummy --path . -s tools/shots.gd --resolution ${RES:-540x1170} --fixed-fps 30 -- --bot=$3 --seed=1 --hero=${HERO:-warrior} --out="$1" --at=$2 $EXTRA 2>&1 | grep -E '^t=|BOT|ERROR|at:'
