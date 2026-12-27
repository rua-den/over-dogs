"""Check *art only* for an explicit final candidate against immutable patch019 PCK.
This is NOT a save, gameplay, chronology, source-identity or browser test.
Reviewed new CTEX paths and byte SHA must be provided explicitly; none inferred.
"""
import argparse
import hashlib
import json
from pathlib import Path
from verify import levels_match, read_pck_payloads, require


def check(old, new, approved, ceiling):
    digest = lambda x: hashlib.sha256(x).hexdigest()
    require(digest(old) == "58771325ae3656090b6eeb78e5291407f472cbbcb43b687e23a1540d1c500443",
            "wrong patch019 release PCK")
    require(len(new) <= ceiling, "actual package above declared budget")
    b = read_pck_payloads(old)
    c = read_pck_payloads(new)
    legacy = {p for p in b if p.endswith(".ctex")}
    actual = {p for p in c if p.endswith(".ctex")}
    require(len(legacy) == 295 and not legacy-actual, "missing legacy texture")
    extra = actual-legacy
    require(extra == approved.keys(), f"unexpected texture additions {extra ^ approved.keys()}")
    for p in extra:
        require(digest(c[p]) == approved[p], "unapproved new texture bytes: " + p)
    same, changed, mips = 0, 0, 0
    for p in sorted(legacy):
        if b[p] == c[p]:
            same += 1
        else:
            try:
                mips += levels_match(b[p], c[p])
            except ValueError as e:
                raise ValueError(f"{p}: {e}") from e
            changed += 1
    # Retaining unchanged CTEX bytes is not enough if their public resource paths
    # were redirected to other assets or have different import parameters.
    legacy_imports = {p for p in b if p.endswith(".import") and b".ctex" in b[p]}
    require(len(legacy_imports) == 295, f"unexpected baseline remap count {len(legacy_imports)}")
    require(all(c.get(p) == b[p] for p in legacy_imports), "changed or removed legacy texture remap")
    return {"old_sha256": digest(old), "new_sha256": digest(new), "actual_bytes": len(new),
            "budget": ceiling, "headroom_under_24M": 24000000-len(new),
            "legacy_ctex_exact": same, "legacy_ctex_decoded_exact": changed,
            "changed_ctex_exact_levels": mips, "legacy_texture_remaps_exact": len(legacy_imports),
            "approved_extra_ctex": approved}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("baseline", type=Path)
    ap.add_argument("candidate", type=Path)
    ap.add_argument("--ceiling", type=int, default=23750000)
    ap.add_argument("--approve-new", action="append", default=[], metavar="PCK_PATH=REVIEWED_SHA256")
    args = ap.parse_args()
    approved = {}
    for val in args.approve_new:
        path, sha = val.rsplit("=", 1)
        require(path.startswith(".godot/imported/") and path.endswith(".ctex") and
                len(sha) == 64 and all(x in "0123456789abcdef" for x in sha) and path not in approved,
                "invalid new asset approval")
        approved[path] = sha
    print(json.dumps(check(args.baseline.read_bytes(), args.candidate.read_bytes(), approved, args.ceiling),
                     indent=2))
