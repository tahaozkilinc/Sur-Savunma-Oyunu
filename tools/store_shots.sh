#!/bin/bash
# App Store ekran goruntulerini uretir: ios/store/<dil>/N.png (1290x2796, 6.9 inc iPhone).
# FONT=kalin.ttf tools/store_shots.sh GECICI_KLASOR
set -e
cd "$(dirname "$0")/.."
export T="$1"; mkdir -p "$T"
one(){ xvfb-run -a godot --audio-driver Dummy --path . -s tools/store_shots.gd --resolution 1290x2796 --fixed-fps 30 -- "--out=$T" "$@" 2>&1 | grep -E 'SCRIPT|Parse' || true; }
export -f one
for l in tr en; do
  echo "--loc=$l --name=1 --bot --seed=3 --level=13 --as=13 --hero=warrior --at=95"
  echo "--loc=$l --name=2 --bot --seed=5 --level=10 --as=10 --hero=warrior --at=205"
  echo "--loc=$l --name=3 --menu=hero"
  echo "--loc=$l --name=4 --bot --seed=3 --level=27 --as=27 --hero=warrior --at=100"
  echo "--loc=$l --name=5 --menu=map"
done | xargs -P4 -d '\n' -I{} bash -c 'one {}'
python3 tools/store_frames.py "$T"
