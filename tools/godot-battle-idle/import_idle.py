#!/usr/bin/env python3
"""Build a portable Godot 4 SpriteFrames preview from the battle renderer's exact atlas catalog."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess

DIRS = ["down", "left", "right", "up"]
STOCK = {"vang-battle", "milo", "golden-retriever", "border-collie", "pug", "dachshund",
         "siberian-husky", "pembroke-corgi"}  # Last two are existing tutorial guests.
OPTIONAL = {
    "co-vang", "beagle", "cardigan", "phu-quoc",
    "chihuahua", "dalmatian", "samoyed", "poodle", "schnauzer", "na",
}
FOES = {"rat", "beetle", "crow", "bog-toad", "wisp", "root-guardian", "kiln-crab"}
ID = re.compile(r"[a-z0-9][a-z0-9-]{0,45}")
ART = re.compile(r"art/(?:battle-idle-v1/[a-z0-9-]+\.png|roster-v003/atlas/(?:lab/[a-z0-9-]+|milo/idle)\.png)")


def ensure(condition, message):
    if not condition:
        raise ValueError(message)


def normalize_clips(proto, catalogfile, coverage):
    if catalogfile:
        catalog = json.loads(catalogfile.read_text(encoding="utf-8"))
        ensure(catalog["version"] == 1 and catalog["directions"] == DIRS, "Unknown battle atlas catalog version/directions")
        clips = catalog["clips"]
        required = STOCK | OPTIONAL if coverage == "full" else STOCK
        ensure(required <= clips.keys(), "Missing required Idle asset IDs: " + ", ".join(sorted(required - clips.keys())))
        ensure(clips.keys() <= STOCK | OPTIONAL, "Unrecognized dog Idle asset ID")
        foes = catalog.get("foes", {})
        ensure(foes.keys() == FOES, "Foe catalog must contain exactly the expected non-dog IDs: "
               + ", ".join(sorted(FOES - foes.keys())))
        ensure(not (clips.keys() & foes.keys()), "Foe and dog asset IDs must be disjoint")
        for foe_id, item in foes.items():
            ensure(item["file"] == f"art/battle-idle-v1/{foe_id}.png",
                   "Foe cannot reuse dog art: " + foe_id)
        return {**{key: {**val, "faction": "dog"} for key, val in clips.items()},
                **{key: {**val, "faction": "foe"} for key, val in foes.items()}}
    # Existing stable main proof only. The tool must not mistake run/stand/static for an Idle bank.
    ensure(coverage != "full", "Full coverage requires the battle renderer's idle-catalog.json")
    from_main = json.loads((proto / "art/roster-v003/canonical-manifest.json").read_text(encoding="utf-8"))
    ensure(from_main["directions"] == DIRS, "Unexpected canonical atlas order")
    clips = {}
    for entry in from_main["roster"]:
        for clip in entry["clips"]:
            if clip["action"] != "idle" or not clip["loop"]:
                continue
            cell = clip["cellPx"]
            frames = clip["frames"]
            down = sorted((f for f in frames if f["direction"] == "down"), key=lambda f: f["index"])
            pivot, ms = down[0]["pivot"], [f["ms"] for f in down]
            expected = [
                (d, i, [i * cell, y * cell, cell, cell], pivot, m)
                for y, d in enumerate(DIRS) for i, m in enumerate(ms)
            ]
            actual = sorted(
                ((f["direction"], f["index"], f["rect"], f["pivot"], f["ms"]) for f in frames),
                key=lambda f: (DIRS.index(f[0]), f[1]),
            )
            ensure(actual == expected, "Canonical idle cannot be mapped exactly: " + entry["id"])
            clips[entry["id"]] = {
                "file": "art/roster-v003/" + clip["asset"]["file"],
                "cell": cell, "pivot": pivot, "ms": ms, "faction": "dog",
            }
    ensure(len(clips) == 6, "Baseline must yield the six existing real Idle clips")
    return clips


def prepare(proto, clips, out):
    ensure(not out.exists() or (out.is_dir() and not any(out.iterdir())), "Use a new or empty destination")
    sources = {}
    for dog_id, item in clips.items():
        ensure(ID.fullmatch(dog_id), "Invalid Idle identity: " + dog_id)
        ensure(ART.fullmatch(item["file"]), "Unapproved Idle archive path: " + item["file"])
        source = (proto / item["file"]).resolve()
        ensure(source.is_relative_to(proto), "Atlas unexpectedly escapes prototype root: " + item["file"])
        sources[dog_id] = source
        scale = item.get("facingScale", {})
        ensure(isinstance(scale, dict) and scale.keys() <= set(DIRS) and all(
            type(v) in (int, float) and 0.50 <= v <= 1.50 for v in scale.values()
        ), f"{dog_id} has invalid per-facing display metadata")
        cell, pivot, ms = item["cell"], item["pivot"], item["ms"]
        ensure(type(cell) is int and cell in (128, 256), f"{dog_id} cell must be 128/256")
        ensure(isinstance(pivot, list) and len(pivot) == 2 and all(type(i) is int and 0 <= i < cell for i in pivot),
               f"{dog_id} pivot outside frame")
        ensure(isinstance(ms, list) and 2 <= len(ms) <= 8 and all(type(i) is int and 16 <= i <= 4000 for i in ms),
               f"{dog_id} must supply 2+ timed Idle frames (ms)")
        overrides = item.get("facingMs", {})
        ensure(isinstance(overrides, dict) and overrides.keys() <= set(DIRS) and all(
            isinstance(values, list) and len(values) == len(ms)
            and all(type(i) is int and 16 <= i <= 4000 for i in values)
            for values in overrides.values()
        ), f"{dog_id} per-facing timings must cover the same true poses")
    missing = [clips[dog_id]["file"] for dog_id, source in sources.items() if not source.is_file()]
    ensure(not missing, "Missing (" + str(len(missing)) + ") Idle files: " + ", ".join(missing))
    out.mkdir(parents=True, exist_ok=True)
    preview_height = max(550, 175 + (len(clips) - 1) // 6 * 155)
    (out / "project.godot").write_text(
        'config_version=5\n[application]\nconfig/name="Over Dogs Idle Sprite Import"\n'
        'run/main_scene="res://preview.tscn"\n[display]\nwindow/size/viewport_width=810\n'
        f'window/size/viewport_height={preview_height}\n'
        '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
        'environment/defaults/default_clear_color=Color(0.09, 0.18, 0.15, 1)\n'
        'textures/default_filters/use_nearest_mipmap_filter=false\n', encoding="utf-8",
    )
    # The editor resolves main_scene even during its first texture import.
    # A temporary valid scene is overwritten by the verifier after assets load.
    (out / "preview.tscn").write_text('[gd_scene format=3]\n\n[node name="AssetImport" type="Node2D"]\n', encoding="utf-8")
    (out / "atlases").mkdir()
    (out / "sprites").mkdir()
    for dog_id, source in sources.items():
        target = out / f"atlases/{dog_id}.png"
        shutil.copyfile(source, target)
        clips[dog_id]["sha256"] = hashlib.sha256(target.read_bytes()).hexdigest()
        clips[dog_id]["resource"] = f"res://atlases/{dog_id}.png"
    manifest = {"schema": 1, "directions": DIRS, "clips": clips}
    (out / "import_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def call(godot, out, args, log):
    p = subprocess.run([godot, "--headless", "--path", str(out), *args], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    (out / log).write_text(p.stdout, encoding="utf-8")
    if p.returncode:
        print(p.stdout, end="")
        raise SystemExit(p.returncode)
    return p.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path, help="new/empty directory outside the source prototype")
    parser.add_argument("--prototype", type=Path, default=Path(__file__).resolve().parents[2] / "prototypes/p0a5-04")
    parser.add_argument("--catalog", type=Path, help="defaults to battle/idle-catalog.json if it exists")
    parser.add_argument("--coverage", choices=["stock", "full"], default="stock")
    parser.add_argument("--baseline", action="store_true", help="use only six original Idle atlases; never a shipping gate")
    parser.add_argument("--godot", default="godot")
    a = parser.parse_args()
    proto, out = a.prototype.resolve(), a.destination.resolve()
    catalog = a.catalog or proto / "battle/idle-catalog.json"
    ensure(a.baseline or catalog.is_file(), "Missing battle idle-catalog.json (use --baseline for a pre-integration six-clip test)")
    ensure(out != proto and not out.is_relative_to(proto), "Destination must be outside the prototype tree")
    clips = normalize_clips(proto, None if a.baseline else catalog, a.coverage)
    prepare(proto, clips, out)
    shutil.copyfile(Path(__file__).with_name("verify_import.gd"), out / "verify_import.gd")
    editor = call(a.godot, out, ["--editor", "--import"], "editor-import.log")
    ensure("ERROR:" not in editor and "SCRIPT ERROR:" not in editor, "Godot editor import reported an error; see editor-import.log")
    print(call(a.godot, out, ["--script", "res://verify_import.gd"], "sprite-import.log"), end="")
    # A new process guarantees the authored preview references can actually be loaded from disk.
    smoke = call(a.godot, out, ["--quit-after", "12"], "scene-open.log")
    ensure("ERROR:" not in smoke and "SCRIPT ERROR:" not in smoke, "Native preview reopen reported an error; see scene-open.log")
    print(f"Preview {out / 'project.godot'} ({len(clips)} real Idle characters; {'BASELINE ONLY' if a.baseline else a.coverage.upper() + ' gate'})")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError) as error:
        raise SystemExit(str(error)) from error
