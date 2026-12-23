#!/usr/bin/env python3
"""Build and independently verify a portable Godot 4 Vàng Idle wardrobe preview."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess

from PIL import Image

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
DIRECTIONS = ["down", "left", "right", "up"]
SLOTS = ["vest", "paws", "band", "collar"]
ITEMS = {
    "vest": ["field-vest"],
    "paws": ["soft-paws", "leather-paws", "runner-paws"],
    "band": ["cloth-band", "blue-band", "guard-band"],
    "collar": ["red-collar", "reed-collar", "tin-collar"],
}
ASSET_ID = "vang-battle"


def ensure(good, why):
    if not good:
        raise ValueError(why)


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def write(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def exact_png(path, digest, owner):
    source = path.resolve()
    ensure(source.is_relative_to(owner) and source.is_file(), f"Missing or out-of-tree source {path.name}")
    data = source.read_bytes()
    ensure(hashlib.sha256(data).hexdigest() == digest, f"Source checksum mismatch: {path.name}")
    # Do not silently repack, resize or strip alpha from shipping source images.
    with Image.open(source) as im:
        ensure(im.format == "PNG" and (im.mode == "RGBA" or (path.name == "vang-battle.png"
               and im.mode == "P" and "transparency" in im.info)) and im.size == (256, 512),
               f"Not a true-alpha 2x4 native sheet: {path.name}")
        im.load()
        im = im.convert("RGBA")  # for in-memory verification only; original PNG is copied unchanged
        for y in range(4):
            for x in range(2):
                cell = im.crop((x*128, y*128, x*128+128, y*128+128))
                lo, hi = cell.getchannel("A").getextrema()
                ensure(lo == 0 and hi > 0, f"Opaque or empty frame in {path.name}: {x},{y}")
        return im.copy()


def normalize(proto):
    layers = (proto / "art/gear-vang-idle-v1").resolve()
    ensure(layers.is_relative_to(proto), "Layer root escapes prototype")
    data = read(layers / "manifest.json")
    catalog = read(proto / "battle/idle-catalog.json")
    ensure(data["identity"] == ASSET_ID and data["age"] == "juvenile" and data["actions"] == ["idle"],
           "Only signed juvenile Vàng Idle is fitted")
    ensure(data["directions"] == catalog["directions"] == DIRECTIONS and data["frames"] == 2
           and data["cell"] == [128, 128] and data["pivot"] == [64, 119]
           and data["attachmentOrigin"] == [0, 0] and data["paintOrder"] == SLOTS,
           "Wardrobe grid, direction, origin, pivot, or paint order changed")
    ensure(catalog["version"] == 1, "Unexpected battle Idle atlas schema")
    clip = catalog["clips"][ASSET_ID]
    ensure(clip["file"] == f"art/battle-idle-v1/{ASSET_ID}.png" and clip["cell"] == 128
           and clip["pivot"] == data["pivot"], "Base Idle reference geometry changed")
    ensure(set(data["items"]) == {item for ids in ITEMS.values() for item in ids},
           "Not the exact 10 validated Vàng Idle layer IDs")
    timings = {face: clip.get("facingMs", {}).get(face, clip["ms"]) for face in DIRECTIONS}
    scales = {face: clip.get("facingScale", {}).get(face, 1) for face in DIRECTIONS}
    ensure(all(len(ms) == 2 and all(type(v) is int and 16 <= v <= 4000 for v in ms)
               for ms in timings.values()), "Expected two real-duration poses per facing")
    ensure(all(type(s) in (int, float) and 0.5 <= s <= 1.5 for s in scales.values()),
           "Invalid facing scale")
    sources = {"base": proto / clip["file"]}
    images = {"base": exact_png(sources["base"], data["sourceSHA256"], proto)}
    checksums = {"base": data["sourceSHA256"]}
    for slot, ids in ITEMS.items():
        for item in ids:
            info = data["items"][item]
            ensure(info["file"] == f"{item}.png" and info["slot"] == slot,
                   f"Unexpected path/slot in item {item}")
            sources[item] = layers / info["file"]
            checksums[item] = info["sha256"]
            images[item] = exact_png(sources[item], info["sha256"], layers)
    native = {"schema": 1, "identity": ASSET_ID, "sourceAge": "juvenile", "action": "idle",
              "directions": DIRECTIONS, "cell": 128, "pivot": data["pivot"], "attachmentOrigin": [0, 0],
              "frames": 2, "durationMs": timings, "facingScale": scales, "paintOrder": SLOTS,
              "slots": ITEMS, "sourceSHA256": checksums,
              "sourceManifestSHA256": hashlib.sha256((layers / "manifest.json").read_bytes()).hexdigest()}
    return native, sources, images


def prepare(out, native, sources, images):
    out.mkdir(parents=True, exist_ok=True)
    for name in ("atlases", "frames", "verification"):
        (out / name).mkdir()
    for name, source in sources.items():
        shutil.copyfile(source, out / f"atlases/{name}.png")
    write(out / "native-wardrobe.json", native)
    for src in ("project.godot", "preview.tscn", "preview.gd", "wardrobe.gd", "verify.gd", "build.gd"):
        shutil.copyfile(HERE / src, out / src)

    # An independent compositor; all 8 base poses x bare, each layer alone, and two full outfits.
    # Duplicate-slot input is intentionally reversed to prove documented precedence.
    cases = {"bare": [], **{item: [item] for item in sources if item != "base"},
             "full-one": ["red-collar", "cloth-band", "soft-paws", "field-vest"],
             "full-two": ["tin-collar", "guard-band", "runner-paws", "field-vest"],
             "duplicate": ["tin-collar", "red-collar", "runner-paws", "soft-paws", "unknown"]}
    case_layers = {case: [item for slot in SLOTS
                          for item in [next((item for item in ITEMS[slot] if item in chosen), None)] if item]
                   for case, chosen in cases.items()}
    write(out / "verification/cases.json",
          {case: {"chosen": choice, "layers": case_layers[case]} for case, choice in cases.items()})
    for case, selected in case_layers.items():
        result = images["base"].copy()
        for item in selected:
            result.alpha_composite(images[item])
        result.save(out / f"verification/{case}.png")


def run(godot, out, args, log):
    result = subprocess.run([godot, "--headless", "--path", str(out), *args],
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
    (out / log).write_text(result.stdout, encoding="utf-8")
    ensure(result.returncode == 0 and "ERROR:" not in result.stdout,
           f"Godot failed: {log}\n" + result.stdout[-6000:])
    return result.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path, help="new or empty standalone preview directory outside this repository")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--prototype", type=Path, default=REPO / "prototypes/p0a5-04")
    args = parser.parse_args()
    proto, out = args.prototype.resolve(), args.destination.resolve()
    ensure(not out.is_relative_to(REPO) and not out.is_relative_to(proto), "Use a destination outside input/repository")
    ensure(not out.exists() or (out.is_dir() and not any(out.iterdir())), "Use a new or empty destination")
    native, sources, images = normalize(proto)
    prepare(out, native, sources, images)
    run(args.godot, out, ["--editor", "--import"], "editor.log")
    run(args.godot, out, ["--script", "res://build.gd"], "banks.log")
    print(run(args.godot, out, ["--script", "res://verify.gd"], "verification.log"), end="")
    run(args.godot, out, ["--quit-after", "12"], "preview.log")
    print("Open the generated project:", out / "project.godot")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, subprocess.TimeoutExpired) as error:
        raise SystemExit(str(error)) from error
