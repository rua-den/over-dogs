#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
ID=${1:?breed folder}; test -r "$ROOT/$ID/manifest.json"
T=$(mktemp -d); export XDG_DATA_HOME="$T/data"
mkdir -p "$T/atlas" "$XDG_DATA_HOME"
cp "$ROOT"/"$ID"/atlas/*.png "$T/atlas/"
cp "$ROOT/$ID/manifest.json" "$ROOT/proof.gd" "$T/"
printf 'config_version=5\n[application]\nconfig/name="Isolated OverDogs source proof"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$T/project.godot"
godot --headless --path "$T" --editor --import > "$T/import.log" 2>&1
godot --headless --max-fps 120 --path "$T" --script proof.gd
