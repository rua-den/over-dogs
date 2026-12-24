#!/usr/bin/env python3
"""Build file://-safe audit inventory from actual Godot resources. --check enforces no drift."""
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
G = ROOT / "game"
read = lambda name: json.loads((G / "data" / (name + ".json")).read_text())
dogs, items = read("dogs")["dogs"], read("gear")["items"]

def board_path(p):
    return "../../" + p.relative_to(ROOT).as_posix() if p.is_file() else None

def icon(id):
    stem = G / "assets" / "gear" / "icon" / id
    return next((board_path(stem.with_suffix(ext)) for ext in (".webp",".svg") if stem.with_suffix(ext).is_file()), None)

data = {
    "dogs": [{"id": d["id"], "name": d["name"], "breed": d["breed"], "art": d["art"],
              "portrait": board_path(G / "assets" / "portraits" / (d["art"] + ".webp")),
              "layers": {i["id"]: v for i in items if (v := board_path(G / "assets" / "gear" / d["art"] / (i["id"] + ".png")))}
              } for d in dogs],
    "items": [{"id": i["id"], "name": i["name"], "slot": i["slot"], "icon": icon(i["id"])} for i in items],
    "captures": {}, # Native captures live in local session; never attach a private image by default.
    "run8": board_path(ROOT / "art/source/vang-run8-v1/review.html"),
}
out = "'use strict';\n// Generated from game/data and game/assets by make-audit.py.\nconst NATIVE_AUDIT = " + json.dumps(data, ensure_ascii=False, indent=2) + ";\n"
f = HERE / "audit-inventory.js"
if sys.argv[1:] == ["--check"]:
    if not f.is_file() or f.read_text() != out: raise SystemExit("Stale audit-inventory.js: run make-audit.py")
    print(f"PASS inventory: {len(dogs)} dogs x {len(items)} items, {sum(len(d['layers']) for d in data['dogs'])} fitted Idle cells")
elif not sys.argv[1:]: f.write_text(out)
else: raise SystemExit("usage: make-audit.py [--check]")
