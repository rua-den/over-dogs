"""Pinned Godot editor-only selective lossless Web release import.

Never mutates the source checkout. The caller must use the prepared isolated
project for stock export, then run verify-cache. No PCK rewriting.
"""
from __future__ import annotations

import argparse
import contextlib
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import signal
import subprocess
import tempfile
import time

TOOLS = Path(__file__).resolve().parent
MANIFEST = TOOLS / "lossless_cache_manifest.json"
ENGINE_VERSION = "4.8.stable.official.6b1d9928d"
ENGINE_SHA = "282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a"
PLUGIN_NAME = "overdogs_release_lossless"
PLUGIN_CFG = """[plugin]
name="OverDogs selective lossless release import"
description="Temporary editor-only stock reimport"
author="OverDogs"
version="1"
script="plugin.gd"
"""
EXCLUDED = {"res://assets/bg/map-1.webp", "res://assets/bg/map-2.webp"}
COMPLETE_MARKER = "SELECTIVE COMPLETE"
SOURCE_COUNTS = (301, 280, 19, 299)
SKIP_DIRS = {".godot", "__pycache__"}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def sha(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as src:
        for block in iter(lambda: src.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def write_json(path: Path, value) -> None:
    path.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def relative_path(name: str) -> PurePosixPath:
    require(isinstance(name, str) and name and "\\" not in name and "\x00" not in name, "Unsafe relative path")
    p = PurePosixPath(name)
    require(p.parts and not p.is_absolute() and str(p) == name and not any(x in (".", "..", "") for x in p.parts), "Unsafe relative path: " + name)
    return p


def resource_path(name: str) -> PurePosixPath:
    require(isinstance(name, str) and name.startswith("res://"), "Expected exact res:// path")
    return relative_path(name[6:])


def safe_file(root: Path, path: PurePosixPath) -> Path:
    target = root.joinpath(*path.parts)
    require(target.is_file() and not target.is_symlink() and target.resolve().is_relative_to(root), "Missing/unsafe file: " + str(path))
    # Refuse symlinked parents, even where target remains inside project.
    require(all(not p.is_symlink() for p in target.parents if p != root and p.is_relative_to(root)), "Symlink parent: " + str(path))
    return target


def snapshot(root: Path) -> dict[str, str]:
    """All user source files, excluding cache and Python transient bytecode."""
    result = {}
    for directory, dirs, files in os.walk(root, followlinks=False):
        here = Path(directory)
        for d in dirs[:]:
            q = here / d
            if d in SKIP_DIRS:
                # Not copied, not traversed.
                dirs.remove(d)
            else:
                require(not q.is_symlink(), "Symlink source directory: " + str(q.relative_to(root)))
        for f in files:
            q = here / f
            if q.suffix == ".pyc":
                continue
            require(q.is_file() and not q.is_symlink(), "Non-regular source: " + str(q.relative_to(root)))
            result[q.relative_to(root).as_posix()] = sha(q)
    return result


def verify_sources(expected: dict[str, str], actual: dict[str, str], *, generated_uids=False) -> None:
    require(all(actual.get(k) == v for k, v in expected.items()), "Source or .import bytes changed")
    extra = set(actual) - set(expected)
    permitted = {k + ".uid" for k in expected if k.endswith((".gd", ".gdshader"))} if generated_uids else set()
    require(extra <= permitted, f"Unexpected source files: {sorted(extra - permitted)}")


def field(text, key):
    matches = re.findall(r"^" + re.escape(key) + r"=(.+)$", text, re.M)
    require(len(matches) == 1, "Missing/ambiguous import field: " + key)
    return matches[0]


def parse_import(path: Path):
    text = path.read_text(encoding="utf-8")
    if not re.search(r'^importer="texture"$', text, re.M):
        return None
    require(field(text, "importer") == '"texture"', "Ambiguous texture importer")
    source = json.loads(field(text, "source_file"))
    remap = json.loads(field(text, "path"))
    dest = json.loads(field(text, "dest_files"))
    mode = field(text, "compress/mode")
    require(mode in ("0", "1") and dest == [remap], "Unsupported/ambiguous texture mapping: " + str(path))
    p = resource_path(remap)
    require(str(p).startswith(".godot/imported/") and p.suffix == ".ctex" and len(p.parts) == 3, "Unsafe CTEX remap")
    return source, str(p), int(mode)


def validate_manifest(project: Path, manifest: dict, *, expected_counts=SOURCE_COUNTS) -> list[dict]:
    require(manifest.get("schema") == 1 and manifest.get("engine_version") == ENGINE_VERSION and manifest.get("engine_sha256") == ENGINE_SHA, "Unknown lossless manifest or engine pin")
    rows = manifest.get("rows")
    require(isinstance(rows, list) and len(rows) == expected_counts[0], "Texture manifest count changed; review required")
    sources, targets = [], []
    found = {}
    for p in project.rglob("*.import"):
        if ".godot" in p.relative_to(project).parts:
            continue
        require(not p.is_symlink(), "Symlink import metadata")
        row = parse_import(p)
        if row is not None:
            src, target, mode = row
            rp = resource_path(src)
            safe_file(project, rp)
            require(p == safe_file(project, relative_path(str(rp) + ".import")), "Import source/path mismatch")
            require(src not in found, "Duplicate texture source")
            found[src] = (target, mode)
    for row in rows:
        require(isinstance(row, dict) and set(row) == {"source", "path", "mode", "selected", "exported"}, "Invalid manifest row")
        src, path, mode = row["source"], row["path"], row["mode"]
        rp = resource_path(src)
        safe_file(project, rp)
        cp = relative_path(path)
        require(str(cp).startswith(".godot/imported/") and len(cp.parts) == 3 and cp.suffix == ".ctex", "Unexpected cache path")
        require(type(mode) is int and mode in (0, 1), "Invalid texture mode")
        require(type(row["selected"]) is bool and type(row["exported"]) is bool, "Invalid manifest selection flags")
        exported = src not in EXCLUDED
        require(row["exported"] == exported and row["selected"] == (exported and mode == 0), "Lossy/excluded resource selected")
        require(found.get(src) == (path, mode), "Texture import mapping changed: " + src)
        sources.append(src)
        targets.append(path)
    require(sources == sorted(set(sources)) and len(set(targets)) == len(targets), "Manifest must use sorted unique exact texture sources and caches")
    require(set(sources) == set(found), "Texture source membership changed")
    require(set(x for x in sources if x in EXCLUDED) == EXCLUDED, "Exact excluded alias sources missing")
    counts = (len(rows), sum(r["selected"] for r in rows), sum(r["mode"] == 1 for r in rows), sum(r["exported"] for r in rows))
    require(counts == expected_counts, "Texture mode membership changed; review required")
    return rows


def verify_project_config(project: Path) -> bytes:
    require(not (project / "override.cfg").exists() and not (project / "addons").exists(), "Unexpected overrides/addons; isolated release project required")
    p = project / "project.godot"
    content = p.read_bytes()
    text = content.decode("utf-8")
    require(not re.search(r"^\s*\[editor_plugins\]", text, re.M), "Pre-existing editor plugins are unsupported")
    methods = re.findall(r"^textures/webp_compression/compression_method=(.+)$", text, re.M)
    require(methods in ([], ["2"]) and field(text, "textures/webp_compression/lossless_compression_factor") == "95.0", "Stock method2/factor95 required")
    preset = (project / "export_presets.cfg").read_text(encoding="utf-8")
    blocks = re.split(r"(?m)^\[preset\.\d+\]\s*$", preset)
    web = [b.split("\n[preset.", 1)[0] for b in blocks if re.search(r'^name="Web Playtest"$', b, re.M)]
    require(len(web) == 1 and field(web[0], "platform") == '"Web"' and field(web[0], "export_filter") == '"all_resources"', "Unexpected Web preset")
    exclude = json.loads(field(web[0], "exclude_filter")).split(",")
    require(set(exclude) == {"tests/*", "tools/*", *[x[6:] for x in EXCLUDED]} and len(exclude) == 4, "Web presets/exclusions changed; review required")
    return content


def cache_map(project: Path) -> dict[str, str]:
    folder = project / ".godot" / "imported"
    require(folder.is_dir() and not folder.is_symlink() and not folder.parent.is_symlink(), "Missing native import cache")
    result = {}
    for f in folder.glob("*.ctex"):
        require(f.is_file() and not f.is_symlink(), "Unexpected cache file")
        result[f.relative_to(project).as_posix()] = sha(f)
    return result


def validate_cache_delta(rows, before, after):
    wanted = {r["path"] for r in rows}
    selected = {r["path"] for r in rows if r["selected"]}
    require(set(before) == set(after) == wanted, "Imported CTEX membership changed")
    changed = {p for p in wanted if before[p] != after[p]}
    require(changed and changed <= selected, "No compression or unexpected encoded lossy/excluded drift")
    return sorted(changed)


def pinned_engine(name: str) -> Path:
    candidate = shutil.which(name)
    require(candidate is not None, "Pinned Godot executable not found")
    binary = Path(candidate).resolve()
    require(binary.is_file() and sha(binary) == ENGINE_SHA, "Unapproved Godot executable SHA")
    result = subprocess.run([str(binary), "--version"], check=True, capture_output=True, text=True, timeout=20)
    require(result.stdout.strip() == ENGINE_VERSION, "Wrong Godot version")
    return binary


def run_engine(binary: Path, args: list[str], log: Path, env: dict, timeout: int):
    """Do not leave an editor alive on timeout, Ctrl+C or SIGTERM."""
    start = time.monotonic()
    with log.open("wb") as out:
        process = subprocess.Popen([str(binary), *args], stdout=out, stderr=subprocess.STDOUT, env=env, start_new_session=True)
        try:
            code = process.wait(timeout=timeout)
        except BaseException:
            with contextlib.suppress(ProcessLookupError):
                os.killpg(process.pid, signal.SIGKILL)
            process.wait()
            raise
    require(code == 0, f"Godot command failed ({code}): {log.name}")
    text = log.read_text(encoding="utf-8", errors="replace")
    require(not re.search(r"(?m)^(SCRIPT ERROR|ERROR):", text), f"Godot reported an error: {log.name}")
    return round(time.monotonic()-start, 3)


def verify_reimport_marker(log: Path, expected_count: int):
    text = log.read_text(encoding="utf-8", errors="replace")
    require(text.splitlines().count(COMPLETE_MARKER) == 1 and text.splitlines().count(f"SELECTIVE begin {expected_count} baseline=2") == 1, "Missing/ambiguous selective import markers")
    match = re.findall(r"(?m)^SELECTIVE reimport returned ([0-9]+)ms restored=2$", text)
    require(len(match) == 1, "Missing method restore marker")
    return int(match[0])


@contextlib.contextmanager
def temporary_plugin(project: Path, original_config: bytes, selected: list[str]):
    """Only owns a new directory in our private copy; restore bytes even on failure."""
    config = project / "project.godot"
    addons = project / "addons"
    require(not addons.exists() and config.read_bytes() == original_config, "Unexpected project changes before plugin")
    addons.mkdir()
    plugin = addons / PLUGIN_NAME
    try:
        plugin.mkdir()
        (plugin / "plugin.cfg").write_text(PLUGIN_CFG, encoding="utf-8")
        shutil.copyfile(TOOLS / "lossless_reimport.gd.source", plugin / "plugin.gd")
        write_json(plugin / "lossless-only.json", selected)
        config.write_bytes(original_config + f'\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/{PLUGIN_NAME}/plugin.cfg")\n'.encode())
        yield
    finally:
        config.write_bytes(original_config)
        if plugin.exists():
            require(not plugin.is_symlink(), "Unexpected plugin symlink")
            shutil.rmtree(plugin)
        # Only remove our newly created empty addons directory.
        addons.rmdir()


def decode_receipt(path: Path, expected_names: set[str]):
    rows = [json.loads(line[7:]) for line in path.read_text(encoding="utf-8").splitlines() if line.startswith("DECODE ")]
    require(len(rows) == len(expected_names) and {r["name"] for r in rows} == expected_names, "Native decode coverage incomplete")
    fields = {"bytes", "compressed_image", "decoded_sha256", "format", "mips", "size"}
    require(all(r.get("all_mips_exact") is True and set(r["baseline"]) == fields and r["baseline"] == r["variant"] and r["baseline"]["bytes"] > 0 for r in rows), "Native decoded pixels/mips changed or failed to load")
    return rows


def prepare(source: Path, work: Path, godot: str):
    source = source.absolute()
    require(source.resolve(strict=True) == source and source.is_dir(), "Source root must be an existing real directory")
    work = work.absolute()
    require(work.resolve() == work and not work.exists() and not work.is_symlink() and not work.resolve().is_relative_to(source) and not source.is_relative_to(work.resolve()), "Work root must be new and outside source")
    binary = pinned_engine(godot)
    original = snapshot(source)
    config = verify_project_config(source)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    rows = validate_manifest(source, manifest)
    selected = [r["source"] for r in rows if r["selected"]]
    work.mkdir(parents=True)
    require(work.resolve() == work, "Work root must not traverse symlinks")
    proof = work / "proof"
    proof.mkdir()
    project = work / "game"
    shutil.copytree(source, project, ignore=shutil.ignore_patterns(".godot", "__pycache__", "*.pyc"))
    verify_sources(original, snapshot(project))
    require(not (project / ".godot").exists(), "Fresh source copy has cache")
    env = os.environ.copy()
    for var, directory in [("XDG_DATA_HOME","data"), ("XDG_CONFIG_HOME","config"), ("XDG_CACHE_HOME","cache")]:
        p = work / directory
        p.mkdir()
        env[var] = str(p)
    # Keep source checkout and user settings untouched, no user profile loaded.
    timings = {}
    timings["stock_import_seconds"] = run_engine(binary, ["--headless","--path",str(project),"--editor","--import"], proof/"default-import.log", env, 900)
    verify_sources(original, snapshot(project), generated_uids=True)
    before = cache_map(project)
    require(set(before) == {r["path"] for r in rows}, "Stock CTEX membership differs from approved manifest")
    # Copy isolated cache bytes only to the temporary native decoder, not back into an export.
    with tempfile.TemporaryDirectory(prefix="native-decode-", dir=work) as tmp:
        root = Path(tmp)
        for name in ("base", "variant"):
            (root/name).mkdir()
        for row in rows:
            if row["exported"]:
                p = project / row["path"]
                shutil.copyfile(p, root/"base"/p.name)
        try:
            with temporary_plugin(project, config, selected):
                timings["selective_editor_seconds"] = run_engine(binary, ["--headless","--path",str(project),"--editor"], proof/"selective-import.log", env, 1200)
        finally:
            require((project/"project.godot").read_bytes() == config and not (project/"addons").exists(), "Transient plugin/config cleanup failed")
        timings["selective_api_ms"] = verify_reimport_marker(proof/"selective-import.log", len(selected))
        verify_sources(original, snapshot(project), generated_uids=True)
        after = cache_map(project)
        changed = validate_cache_delta(rows, before, after)
        for row in rows:
            if row["exported"]:
                p = project / row["path"]
                shutil.copyfile(p, root/"variant"/p.name)
        decoder = root / "decoder"
        decoder.mkdir()
        (decoder/"project.godot").write_text('[application]\nconfig/name="OverDogs native lossless receipt"\n', encoding="utf-8")
        shutil.copyfile(TOOLS/"lossless_decode.gd.source", decoder/"decode.gd")
        timings["native_decode_seconds"] = run_engine(binary, ["--headless","--path",str(decoder),"--script",str(decoder/"decode.gd"),"--",str(root)], proof/"native-decode.log", env, 300)
        decoded = decode_receipt(proof/"native-decode.log", {Path(r["path"]).name for r in rows if r["exported"]})
    source_now = snapshot(source)
    verify_sources(original, source_now)
    isolated_now = snapshot(project)
    verify_sources(original, isolated_now, generated_uids=True)
    receipt = {
        "schema":1,"status":"PREPARED_NATIVE_EXACT","engine_version":ENGINE_VERSION,"engine_sha256":ENGINE_SHA,
        "manifest_sha256":sha(MANIFEST),"original_source_files":original,"prepared_source_files":isolated_now,
        "stock_ctex_sha256":before,"prepared_ctex_sha256":after,"changed_lossless_ctex":changed,
        "exported_textures_native_exact":len(decoded),"selected_lossless":len(selected),
        "lossy_encoded_exact":sum(r["mode"]==1 for r in rows),"excluded_encoded_exact":sum(not r["exported"] for r in rows),
        "project_sha256":sha(project/"project.godot"),"timings":timings,
    }
    write_json(proof/"receipt.json", receipt)
    print(f"PREPARED {project} ; {len(decoded)} native textures exact; {len(changed)} lossless encoded changed.")
    print(f"Use stock export then verify-cache --work-dir {work}")
    return receipt


def verify_cache(work: Path):
    work = work.absolute()
    require(work.resolve(strict=True) == work and work.is_dir(), "Work root must be canonical")
    p = work / "game"
    proof = work/"proof"
    require(all(q.is_dir() and not q.is_symlink() for q in (p, proof, p/".godot", p/".godot/imported")), "Unsafe prepared project/cache/proof root")
    config_file = safe_file(p, relative_path("project.godot"))
    receipt_file = safe_file(proof, relative_path("receipt.json"))
    result_file = proof/"post-export-cache.json"
    require(not result_file.is_symlink() and (not result_file.exists() or result_file.is_file()), "Unsafe post-export proof path")
    result_file.unlink(missing_ok=True)
    receipt = json.loads(receipt_file.read_text(encoding="utf-8"))
    require(receipt.get("schema") == 1 and receipt.get("status") == "PREPARED_NATIVE_EXACT" and receipt.get("engine_sha256") == ENGINE_SHA and receipt.get("manifest_sha256") == sha(MANIFEST), "Missing/incompatible successful native preparation receipt")
    require(not (p/"addons").exists() and sha(config_file) == receipt["project_sha256"], "Project config/plugin drift after stock export")
    verify_sources(receipt["prepared_source_files"], snapshot(p))
    require(cache_map(p) == receipt["prepared_ctex_sha256"], "Stock export reimported or changed native cache")
    result = {"status":"POST_EXPORT_CACHE_EXACT","prepared_receipt_sha256":sha(receipt_file),"all_ctex":len(receipt["prepared_ctex_sha256"]),"all_sources":len(receipt["prepared_source_files"])}
    write_json(result_file, result)
    print("POST_EXPORT_CACHE_EXACT")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    prep = sub.add_parser("prepare")
    prep.add_argument("--source", type=Path, required=True)
    prep.add_argument("--work-dir", type=Path, required=True)
    prep.add_argument("--godot", default="godot")
    check = sub.add_parser("verify-cache")
    check.add_argument("--work-dir", type=Path, required=True)
    args = parser.parse_args()
    def interrupt(sig, _frame):
        raise KeyboardInterrupt(f"signal {sig}")
    signal.signal(signal.SIGTERM, interrupt)
    try:
        if args.command == "prepare":
            prepare(args.source, args.work_dir, args.godot)
        else:
            verify_cache(args.work_dir)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError, KeyboardInterrupt) as err:
        parser.exit(1, f"Lossless Web build HOLD: {err}\n")


if __name__ == "__main__":
    main()
