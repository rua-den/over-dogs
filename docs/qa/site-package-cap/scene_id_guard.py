"""Narrow docs-only PCK verifier for the proven Godot 4.8 scene ID case.

Not a general SCN diff normalizer. No files are rewritten. The exception is
available only for the exact previously reviewed, single-node Main scene,
including its source, binary structure, remaps and compiled script hash.
Callers must separately verify the exact source commit and approved texture
import metadata. Use package_web.py --site-release for the full upload cap.
"""
from dataclasses import dataclass
import hashlib
import re
import struct

MAIN_SCENE = ".godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn"
MAIN_SOURCE_SHA = "5e989f26f613c948cfaf4024e25779f3fcc6df01b89b6d33f4f70d59333a4b95"
MAIN_SCRIPT_SHA = "254fdc640c336150ee62b2dca02c59b15ae53c6315ebf5858687679c96501ff6"
MAIN_SCENE_MASKED_SHA = "9b25465b0c4c7f04d64fd1a10ffbab38bb4a3288ebadec5c4329ea7882a4b807"
MAIN_SCENE_REMAP = f'[remap]\n\npath="res://{MAIN_SCENE}"\n'.encode()
MAIN_SCRIPT_REMAP = b'[remap]\n\npath="res://ui/main.gdc"\n'
ID_OFFSET = 685
PCK_TARGET = 24_000_000
ENGINE_REVISION = "6b1d9928daae3867beddb1110a99468b4b09cf34"


def sha(data):
    return hashlib.sha256(data).hexdigest()


@dataclass(frozen=True)
class MainSceneEvidence:
    path: str
    source: bytes
    scene: bytes
    scene_remap: bytes
    script_remap: bytes
    compiled_script_sha256: str


def _value_at(data, key, kind):
    key = key.encode() + b"\0"
    signature = struct.pack("<II", 5, len(key)) + key + struct.pack("<I", kind)
    if data.count(signature) != 1:
        raise ValueError(f"Expected exactly one typed {key!r} field")
    offset = data.index(signature) + len(signature)
    return offset, struct.unpack_from("<I", data, offset)[0]


def _scene_id(data):
    if len(data) != 861 or data[:4] != b"RSRC":
        raise ValueError("Not the exact known main.scn resource format/size")
    for name, kind, count in (
        ("node_count", 3, 1), ("node_ids", 32, 1), ("conn_count", 3, 0),
        ("conns", 32, 0), ("node_paths", 30, 0), ("id_paths", 30, 0),
        ("editable_instances", 30, 0),
    ):
        if _value_at(data, name, kind)[1] != count:
            raise ValueError(f"Unexpected {name} count")
    offset = _value_at(data, "node_ids", 32)[0] + 4
    if offset != ID_OFFSET:
        raise ValueError("Unexpected node ID position")
    value = struct.unpack_from("<I", data, offset)[0]
    if not 0 < value < 2**31:
        raise ValueError("ID must be positive 31-bit (no zero, unassigned or negative)")
    # This is only an in-memory comparison digest. Not a modified scene/PCK.
    if sha(data[:offset] + b"\0" * 4 + data[offset+4:]) != MAIN_SCENE_MASKED_SHA:
        raise ValueError("Other serialized scene bytes differ from reviewed resource")
    return value


def generated_main_id_only(prior, candidate):
    """True only for a changed, positive 31-bit generated root ID.

    Bad inputs return False. A new scene, altered script, altered remap, extra
    node/connection/path, extra field, or ANY outside-ID byte fails closed.
    Identical scenes do not need this exception and return False as well.
    """
    try:
        for evidence in (prior, candidate):
            if (evidence.path != MAIN_SCENE
                    or sha(evidence.source) != MAIN_SOURCE_SHA
                    or evidence.scene_remap != MAIN_SCENE_REMAP
                    or evidence.script_remap != MAIN_SCRIPT_REMAP
                    or evidence.compiled_script_sha256 != MAIN_SCRIPT_SHA):
                return False
            source = evidence.source.decode("utf-8")
            if re.findall(r"^\[node.*$", source, re.M) != ['[node name="Main" type="Control"]'] or "unique_id" in source:
                return False
        old_id = _scene_id(prior.scene)
        new_id = _scene_id(candidate.scene)
        return (old_id != new_id
                and prior.scene[:ID_OFFSET] == candidate.scene[:ID_OFFSET]
                and prior.scene[ID_OFFSET+4:] == candidate.scene[ID_OFFSET+4:])
    except (AttributeError, TypeError, ValueError, UnicodeError, struct.error):
        return False


def read_pck_payloads(pack):
    """Decode and verify every resource MD5 of this exact Godot 4.8 PCK format."""
    try:
        magic, fmt, major, minor, patch, flags, data_base, directory = struct.unpack_from("<6I2Q", pack)
        if (magic, fmt, major, minor, patch, flags) != (0x43504447, 4, 4, 8, 0, 2) or not 0 < data_base <= directory < len(pack):
            raise ValueError("Unexpected PCK format or directory")
        count = struct.unpack_from("<I", pack, directory)[0]
        cursor = directory + 4
        entries = {}
        for _ in range(count):
            n = struct.unpack_from("<I", pack, cursor)[0]
            cursor += 4
            name = pack[cursor:cursor+n].rstrip(b"\0").decode("utf-8")
            cursor += n
            offset, length = struct.unpack_from("<2Q", pack, cursor)
            cursor += 16
            md5 = pack[cursor:cursor+16]
            cursor += 16
            flags = struct.unpack_from("<I", pack, cursor)[0]
            cursor += 4
            if flags or not name or name in entries or data_base + offset + length > directory:
                raise ValueError("Invalid or duplicate PCK entry")
            payload = pack[data_base+offset:data_base+offset+length]
            if len(payload) != length or hashlib.md5(payload).digest() != md5:
                raise ValueError(f"Resource checksum mismatch: {name}")
            entries[name] = payload
        if cursor != len(pack):
            raise ValueError("PCK directory did not consume exact bytes")
        return entries
    except (struct.error, UnicodeError) as exc:
        raise ValueError("Malformed PCK") from exc


def verify_packaging_pck(prior_pack, candidate_pack, *, approved_ctex,
                         prior_main_source, candidate_main_source,
                         old_version, new_version):
    """Return exact changed names or raise. No blanket SCN or import allowance.

    Approved ctex paths are explicitly passed by the caller after independent
    source/import metadata verification, not discovered from the diff. Existing
    resources cannot disappear or appear. project.binary is version-only, all
    remaps and every other payload must be identical, with the sole documented
    root-ID exception when present. Any changed script needs fresh approval.
    The PCK budget is mandatory here; full Site per-file guard remains in game
    package_web.py --site-release.
    """
    if len(candidate_pack) > PCK_TARGET:
        raise ValueError("PCK exceeds 24,000,000-byte Site release target")
    approved = set(approved_ctex)
    if not all(re.fullmatch(r"\.godot/imported/[a-z0-9-]+\.webp-[a-f0-9]+\.ctex", p) for p in approved):
        raise ValueError("Pass exact individually reviewed WebP ctex resource paths")
    prior, candidate = read_pck_payloads(prior_pack), read_pck_payloads(candidate_pack)
    if prior.keys() != candidate.keys():
        raise ValueError("Unexpected resource addition/removal")
    changes = {n for n in prior if prior[n] != candidate[n]}
    required = approved | {"project.binary"}
    if not required.issubset(changes) or changes-required not in (set(), {MAIN_SCENE}):
        raise ValueError(f"Unexpected payload change: {sorted(changes-required)}")
    before, after = old_version.encode(), new_version.encode()
    if before == after or prior["project.binary"].count(before) != 1 or prior["project.binary"].replace(before, after, 1) != candidate["project.binary"]:
        raise ValueError("project.binary must change only the exact version string")
    if MAIN_SCENE in changes:
        def evidence(entries, source):
            return MainSceneEvidence(MAIN_SCENE, source, entries[MAIN_SCENE],
                                     entries["ui/main.tscn.remap"], entries["ui/main.gd.remap"],
                                     sha(entries["ui/main.gdc"]))
        if not generated_main_id_only(evidence(prior, prior_main_source),
                                      evidence(candidate, candidate_main_source)):
            raise ValueError("Generated main scene ID exception not proven")
    return sorted(changes)


def main():
    import argparse
    from pathlib import Path
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--prior-pck", required=True, type=Path)
    p.add_argument("--candidate-pck", required=True, type=Path)
    p.add_argument("--prior-main", required=True, type=Path)
    p.add_argument("--candidate-main", required=True, type=Path)
    p.add_argument("--approved-ctex", action="append", default=[],
                   help="exact individually reviewed imported payload path; repeat")
    p.add_argument("--old-version", required=True)
    p.add_argument("--new-version", required=True)
    args = p.parse_args()
    changes = verify_packaging_pck(
        args.prior_pck.read_bytes(), args.candidate_pck.read_bytes(),
        approved_ctex=args.approved_ctex,
        prior_main_source=args.prior_main.read_bytes(), candidate_main_source=args.candidate_main.read_bytes(),
        old_version=args.old_version, new_version=args.new_version)
    print("PASS exact PCK payload changes:", *changes, sep="\n")


if __name__ == "__main__":
    main()
