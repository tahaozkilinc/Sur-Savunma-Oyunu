#!/bin/bash
# Tum dusman modellerini uretir ve oyuna aktarir (Blender Python yolu: $BPY)
cd "$(dirname "$0")/.."
BPY=${BPY:-/opt/blender/bin/python}
for g in "clay_soldier clay_runner clay_shield clay_thrower" "clay_bomber clay_shaman clay_brute ice_soldier" "clay_captain ice_golem boss_king" "boss_bull boss_ice archer"; do
  $BPY art/units.py $g 2>&1 | grep -E 'Error|line' &
done; wait
timeout 60 godot --headless --path . -s tools/import_units.gd 2>&1 | grep -E 'ucgen|ERROR'
timeout 60 godot --headless --path . --import > /dev/null 2>&1
