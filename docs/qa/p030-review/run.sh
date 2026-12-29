#!/usr/bin/env bash
# A read-only evidence collector. Outputs never become game assets. No publish credentials.
set -euo pipefail
ref=4eaffcb60fc055fbcf2862887104b385c9df25e9
test "$(git rev-parse "$ref:game")" = "$(git rev-parse HEAD:game)"
git diff --exit-code "$ref" -- game
out="$RUNNER_TEMP/proof"
export GLES_VERSION_OVERRIDE=3.0 LIBGL_ALWAYS_SOFTWARE=1 GODOT_SILENCE_ROOT_WARNING=1
mkdir -p "$out"
git rev-parse "$ref" "$ref:game" > "$out/source.txt"
url=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
curl -fsSL --retry 2 "$url/Godot_v4.8-stable_linux.x86_64.zip" -o "$RUNNER_TEMP/godot.zip"
unzip -p "$RUNNER_TEMP/godot.zip" Godot_v4.8-stable_linux.x86_64 > "$RUNNER_TEMP/godot"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$RUNNER_TEMP/godot" | sha256sum -c -
chmod +x "$RUNNER_TEMP/godot"
godot="$RUNNER_TEMP/godot"
# Isolate original project snapshot from native imports/generating editor UIDs.
mkdir "$RUNNER_TEMP/original"
git archive "$ref" game | tar xf - -C "$RUNNER_TEMP/original"
python3 game/tools/web/prepare_lossless_cache.py prepare --source "$RUNNER_TEMP/original/game" --work-dir "$RUNNER_TEMP/prep" --godot "$godot" > "$out/prepare.log"
export XDG_DATA_HOME="$RUNNER_TEMP/prep/data" XDG_CONFIG_HOME="$RUNNER_TEMP/prep/config" XDG_CACHE_HOME="$RUNNER_TEMP/prep/cache"
templates="$XDG_DATA_HOME/godot/export_templates/4.8.stable"
mkdir -p "$templates" "$RUNNER_TEMP/dist"
curl -fsSL --retry 2 "$url/Godot_v4.8-stable_export_templates.tpz" -o "$RUNNER_TEMP/templates.tpz"
unzip -p "$RUNNER_TEMP/templates.tpz" templates/web_nothreads_release.zip > "$templates/web_nothreads_release.zip"
printf '%s  %s\n' db4f4b1b66353f7e33e0f190dc2e608e50970a1995e8ad9628e8d2852e57105a "$templates/web_nothreads_release.zip" | sha256sum -c -
"$godot" --headless --path "$RUNNER_TEMP/prep/game" --export-release 'Web Playtest' "$RUNNER_TEMP/dist/index.html" > "$out/export.log" 2>&1
python3 game/tools/web/prepare_lossless_cache.py verify-cache --work-dir "$RUNNER_TEMP/prep" > "$out/post-export.log"
printf '%s  %s\n' ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0 "$RUNNER_TEMP/dist/index.wasm" | sha256sum -c -
python3 game/tools/web/package_web.py "$RUNNER_TEMP/dist" --site-release > "$out/package.log"
wc -c "$RUNNER_TEMP/dist/index.pck" > "$out/size.txt"
sha256sum "$RUNNER_TEMP/dist/index.pck" > "$out/pck.sha256"
test "$(wc -c < "$RUNNER_TEMP/dist/index.pck")" -le 23750000
# Genuine native framebuffer and native physical geometry. Keep native source distinct from release export.
"$godot" --headless --editor --path game --import > "$out/native-import.log" 2>&1
for mode in 'small vi' 'small en' 'large vi' 'large en'; do
  read -r size lang <<< "$mode"
  dest="$out/native-$size-$lang"; mkdir -p "$dest"
  xvfb-run -a -s '-screen 0 1440x1200x24 -nolisten tcp' "$godot" --path game --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/test_expedition_ui.gd -- "$dest" "$size" "$lang" win > "$dest/run.log" 2>&1
  grep -q 'PASS Expedition UI' "$dest/run.log"
  test -s "$dest/yard.png" && test -s "$dest/yard-entry-modes.png" && test -s "$dest/setup.png"
done
for design in 'vi 320 568' 'en 320 568' 'vi 412 915' 'en 412 915' 'vi 1280 720'; do
  read -r lang width height <<< "$design"
  dest="$out/design-$lang-$width"; mkdir -p "$dest"
  xvfb-run -a -s '-screen 0 1600x1200x24 -nolisten tcp' "$godot" --path game --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script "$PWD/docs/qa/p030-review/probe.gd" -- "$dest" "$lang" "$width" "$height" > "$dest/run.log" 2>&1
  python3 -c 'import sys,json; d=json.load(open(sys.argv[1])); assert not d["failures"] and d["render"]!="headless" and len(d["captures"])>=8,d' "$dest/design-receipt.json"
done
npm install --prefix "$RUNNER_TEMP/js" --ignore-scripts --no-audit --no-fund --no-save playwright@1.55.0 pngjs@7.0.0
export NODE_PATH="$RUNNER_TEMP/js/node_modules"
"$RUNNER_TEMP/js/node_modules/.bin/playwright" install chromium
for combo in 'small vi 320x568 touch' 'large en 412x915 mouse'; do
  read -r size lang screen input <<< "$combo"
  dest="$out/web-$size-$lang"; mkdir -p "$dest"
  node game/tools/web/expedition-browser-proof.cjs "$RUNNER_TEMP/dist" game/tests/fixtures/c16-pilot/0/save.json "$out/native-$size-$lang/geometry.json" "$dest" "$lang" "$screen" "$input"
done
