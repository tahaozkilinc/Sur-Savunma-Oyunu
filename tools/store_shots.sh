#!/bin/bash
# App Store ekran goruntulerini uretir: ios/store/<dil>/N.png (1290x2796, 6.9 inc iPhone).
# FONT=kalin.ttf tools/store_shots.sh GECICI_KLASOR [yalniz]
# 1-4: oyun icinde kurulan savas anlari (store_scene.gd), 5: normal oyun, 6: kahraman sayfasi.
set -e
cd "$(dirname "$0")/.."
export T="$1"; mkdir -p "$T"
one(){ f=$1; shift; xvfb-run -a godot --audio-driver Dummy --path . -s tools/$f.gd --resolution 1290x2796 --fixed-fps 30 -- "--out=$T" "$@" 2>&1 | grep -A3 -E 'SCRIPT|Parse' || true; }
export -f one
{
  echo "store_scene --scene=spin --seed=4 --level=1 --as=16 --hero=warrior --step=3 --only=4"
  echo "store_scene --scene=boss --seed=4 --level=10 --as=16 --hero=warrior --only=2"
  echo "store_scene --scene=fire --seed=4 --level=25 --as=20 --hero=mage --step=5 --only=9 --kinds=ice_soldier,clay_soldier,ice_soldier,clay_shield"
  echo "store_scene --scene=volley --seed=4 --level=17 --as=20 --hero=ranger --at=3.2,6 --only=2"
  for l in tr en; do
    echo "store_shots --loc=$l --name=5 --bot --seed=3 --level=13 --as=13 --hero=warrior --at=112"
    echo "store_shots --loc=$l --name=6 --menu=hero"
  done
} | xargs -P4 -d '\n' -I{} bash -c 'one {}'
python3 tools/store_frames.py "$T"
