"""Verify the isolated patch019 -> lossless-factor-only packaging change.
Usage: python verify.py untouched-patch019.pck candidate.pck [--public]
Requires Pillow with WebP support. Takes only authentic unmodified Godot 4.8 packs.
"""
import argparse
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "site-package-cap"))
from scene_id_guard import read_pck_payloads, _scene_id


def require(ok, message):
    if not ok:
        raise ValueError(message)


def uid_map(raw):
    (count,) = struct.unpack_from("<I", raw)
    pos, result = 4, {}
    for _ in range(count):
        uid, n = struct.unpack_from("<QI", raw, pos)
        pos += 12
        raw_name = raw[pos:pos+n]
        pos += n
        require(len(raw_name) == n and uid not in result and raw_name.startswith(b"res://"), "invalid UID")
        result[uid] = raw_name
    require(pos == len(raw) and len(set(result.values())) == count, "UID duplicate/truncation")
    return result


def checked_image(raw):
    # Ignore neither alpha nor premultiplied/hidden RGB; compare native mode bytes.
    require(raw[:4] == b"RIFF" and raw[8:16] == b"WEBPVP8L", "changed non-lossless bitstream")
    require(struct.unpack_from("<I", raw, 4)[0] == len(raw)-8, "invalid RIFF length")
    im = Image.open(io.BytesIO(raw))
    im.load()
    return im.size, im.mode, im.tobytes()


def levels_match(a, b):
    require(a[:4] == b"GST2" and len(a) >= 56 and a[:52] == b[:52], "changed CTEX metadata")
    count = 1 + struct.unpack_from("<I", a, 44)[0]
    pos = [52, 52]
    for _ in range(count):
        images = []
        for i, raw in enumerate((a, b)):
            (length,) = struct.unpack_from("<I", raw, pos[i])
            pos[i] += 4
            chunk = raw[pos[i]:pos[i]+length]
            pos[i] += length
            require(len(chunk) == length, "truncated mip")
            images.append(checked_image(chunk))
        require(images[0] == images[1], "changed pixels or colour format")
    require(pos == [len(a), len(b)], "trailing CTEX data")
    return count


def patch019_project_delta(b, c):
    key = b"rendering/textures/webp_compression/lossless_compression_factor"
    suffix = struct.pack("<I", len(key)) + key + struct.pack("<II f", 8, 3, 95.0)
    require(b[:4] == b"ECFG" and key not in b, "unexpected baseline setting")
    count, = struct.unpack_from("<I", b, 4)
    require(c == b[:4] + struct.pack("<I", count+1) + b[8:] + suffix, "unexpected project.binary delta")


def verify(old, new, public=False):
    digest = lambda x: hashlib.sha256(x).hexdigest()
    if public:
        require(digest(old) == "58771325ae3656090b6eeb78e5291407f472cbbcb43b687e23a1540d1c500443", "wrong published baseline")
    before, after = read_pck_payloads(old), read_pck_payloads(new)
    require(before.keys() == after.keys() and len(before) == 783, "changed inventory")
    require(len(old) == 23729652 and len(new) <= 23410000, "unexpected baseline or insufficient gain")
    report = {"entries": len(before), "old_size": len(old), "new_size": len(new), "saved_bytes": len(old)-len(new),
              "old_sha256": digest(old), "new_sha256": digest(new), "byte_identical_entries": 0,
              "identical_decoded_ctex": 0, "identical_decoded_levels": 0, "unmodified_lossy_ctex": 0}
    scene = [name for name in before if name.endswith("-main.scn")]
    require(len(scene) == 1, "expected sole main scene")
    for name, a in before.items():
        b = after[name]
        if name.endswith(".ctex") and b"WEBPVP8 " in a:
            # In addition to decoded equality, refuse losing original lossy encoding.
            require(a == b, name + ": lossy input modified")
            report["unmodified_lossy_ctex"] += 1
        if a == b:
            report["byte_identical_entries"] += 1
        elif name.endswith(".ctex"):
            try:
                count = levels_match(a, b)
            except ValueError as exc:
                raise ValueError(f"{name}: {exc}") from exc
            report["identical_decoded_ctex"] += 1
            report["identical_decoded_levels"] += count
        elif name == "project.binary":
            patch019_project_delta(a, b)
        elif name == ".godot/uid_cache.bin":
            require(uid_map(a) == uid_map(b), "changed UID/path binding")
        elif name == scene[0]:
            _scene_id(a); _scene_id(b)  # pinned full masked SHA and typed single node
            require(a[:685] + a[689:] == b[:685] + b[689:], "changed serialized main scene")
        else:
            raise ValueError(name + ": unexpected content change")
    require(report["identical_decoded_ctex"] > 0 and report["unmodified_lossy_ctex"] > 0,
            "missing codec evidence")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("old", type=Path)
    parser.add_argument("new", type=Path)
    parser.add_argument("--public", action="store_true")
    args = parser.parse_args()
    print(json.dumps(verify(args.old.read_bytes(), args.new.read_bytes(), args.public), indent=2))
