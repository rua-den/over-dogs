import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch, Mock

import prepare_lossless_cache as helper


class LosslessCacheTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name).resolve()
        self.root = self.base / "game"
        self.root.mkdir()
        self.config = b'[rendering]\ntextures/webp_compression/lossless_compression_factor=95.0\n'
        self.root.joinpath("project.godot").write_bytes(self.config)
        self.root.joinpath("export_presets.cfg").write_text(
            '[preset.0]\nname="Web Playtest"\nplatform="Web"\nexport_filter="all_resources"\n'
            'exclude_filter="tests/*,tools/*,assets/bg/map-1.webp,assets/bg/map-2.webp"\n',
            encoding="utf-8",
        )
        self.rows = []
        for name, mode in [
            ("assets/bg/map-1.webp", 0), ("assets/bg/map-2.webp", 0),
            ("assets/old.webp", 1), ("assets/selected.png", 0),
        ]:
            src = self.root / name
            src.parent.mkdir(parents=True, exist_ok=True)
            src.write_bytes(b"art")
            dest = f".godot/imported/{src.name}-hash.ctex"
            Path(str(src)+".import").write_text(
                f'[remap]\nimporter="texture"\npath="res://{dest}"\n'
                f'[deps]\nsource_file="res://{name}"\ndest_files=["res://{dest}"]\n'
                f'[params]\ncompress/mode={mode}\n',
                encoding="utf-8",
            )
            exported = f"res://{name}" not in helper.EXCLUDED
            self.rows.append({"source":"res://"+name,"path":dest,"mode":mode,"selected":exported and mode==0,"exported":exported})
        self.manifest = {"schema":1,"engine_version":helper.ENGINE_VERSION,"engine_sha256":helper.ENGINE_SHA,"rows":self.rows}

    def tearDown(self):
        self.tmp.cleanup()

    def validate(self, manifest=None):
        return helper.validate_manifest(self.root, self.manifest if manifest is None else manifest, expected_counts=(4,1,1,2))

    def test_safe_resource_paths(self):
        for p in ["res://", "res://.", "res://../escape", "res://assets/../escape", "res:///etc/passwd", "res://assets//x", "res://a\\b", "file://x", "res://a/./x"]:
            with self.subTest(p=p), self.assertRaises(ValueError):
                helper.resource_path(p)
        self.assertEqual(str(helper.resource_path("res://assets/selected.png")), "assets/selected.png")

    def test_manifest_actual_mode_and_exclusions(self):
        self.assertEqual(self.validate(), self.rows)
        self.rows[2]["selected"] = True
        with self.assertRaises(ValueError):
            self.validate()

    def test_manifest_duplicate_unsorted_rejected(self):
        self.rows[0], self.rows[1] = self.rows[1], self.rows[0]
        with self.assertRaises(ValueError):
            self.validate()
        self.rows[1] = self.rows[0].copy()
        with self.assertRaises(ValueError):
            self.validate()

    def test_manifest_unknown_import_rejected(self):
        path = self.root/"assets/selected.png.import"
        path.write_text(path.read_text().replace("compress/mode=0","compress/mode=1"))
        with self.assertRaises(ValueError):
            self.validate()

    def test_missing_or_ambiguous_metadata_rejected(self):
        path = self.root/"assets/selected.png.import"
        path.write_text(path.read_text()+"compress/mode=0\n")
        with self.assertRaises(ValueError):
            self.validate()
        path.unlink()
        with self.assertRaises(ValueError):
            self.validate()

    def test_manifest_path_escape_rejected(self):
        self.rows[-1]["path"] = "../bad.ctex"
        with self.assertRaises(ValueError):
            self.validate()

    def test_source_symlink_rejected(self):
        outside = self.base / "foreign"
        outside.write_bytes(b"outside")
        (self.root/"foreign.png").symlink_to(outside)
        with self.assertRaises(ValueError):
            helper.snapshot(self.root)

    def test_work_path_safety_before_create(self):
        ancestor = self.base/"real"
        ancestor.mkdir()
        link = self.base/"link"
        link.symlink_to(ancestor,target_is_directory=True)
        with self.assertRaises(ValueError):
            helper.prepare(self.root, link/"new-work", "missing")
        self.assertFalse((ancestor/"new-work").exists())
        with self.assertRaises(ValueError):
            helper.prepare(self.root, self.root/"bad", "missing")
        self.assertFalse((self.root/"bad").exists())
        with self.assertRaises(ValueError):
            helper.prepare(self.root, ancestor/"../new-work", "missing")
        self.assertFalse((self.base/"new-work").exists())

    def test_stock_config_and_exact_preset(self):
        self.assertEqual(helper.verify_project_config(self.root), self.config)
        path = self.root/"project.godot"
        path.write_bytes(self.config+b"textures/webp_compression/compression_method=6\n")
        with self.assertRaises(ValueError):
            helper.verify_project_config(self.root)
        path.write_bytes(self.config+b"[editor_plugins]\n")
        with self.assertRaises(ValueError):
            helper.verify_project_config(self.root)
        path.write_bytes(self.config)
        presets = self.root/"export_presets.cfg"
        presets.write_text(presets.read_text().replace(",assets/bg/map-2.webp",""))
        with self.assertRaises(ValueError):
            helper.verify_project_config(self.root)

    def test_plugin_restores_exact_bytes_on_error_and_interrupt(self):
        for exc in [RuntimeError("test failure"),KeyboardInterrupt("signal")]:
            with self.assertRaises(type(exc)):
                with helper.temporary_plugin(self.root,self.config,["res://assets/selected.png"]):
                    self.assertTrue((self.root/"addons"/helper.PLUGIN_NAME/"plugin.gd").is_file())
                    self.assertNotEqual((self.root/"project.godot").read_bytes(), self.config)
                    raise exc
            self.assertEqual((self.root/"project.godot").read_bytes(), self.config)
            self.assertFalse((self.root/"addons").exists())

    def test_never_overwrite_existing_addons(self):
        addons = self.root/"addons"
        addons.mkdir()
        sentinel = addons/"mine"
        sentinel.write_text("user add-on")
        with self.assertRaises(ValueError):
            with helper.temporary_plugin(self.root,self.config,[]):
                self.fail("Entered on existing add-on")
        self.assertEqual(sentinel.read_text(),"user add-on")
        self.assertEqual((self.root/"project.godot").read_bytes(),self.config)

    def test_missing_and_wrong_engine(self):
        with patch.object(helper.shutil,"which",return_value=None), self.assertRaises(ValueError):
            helper.pinned_engine("missing")
        other = self.base/"binary"
        other.write_bytes(b"not godot")
        with patch.object(helper.shutil,"which",return_value=str(other)), self.assertRaises(ValueError):
            helper.pinned_engine("wrong")

    def test_missing_duplicate_wrong_marker(self):
        log = self.base/"engine.log"
        for value in [
            "SELECTIVE COMPLETE\n",
            "SELECTIVE begin 278 baseline=2\nSELECTIVE reimport returned 100ms restored=6\nSELECTIVE COMPLETE\n",
            "SELECTIVE begin 278 baseline=2\nSELECTIVE reimport returned 100ms restored=2\nSELECTIVE COMPLETE\nSELECTIVE COMPLETE\n",
        ]:
            log.write_text(value)
            with self.assertRaises(ValueError):
                helper.verify_reimport_marker(log,278)
        log.write_text("SELECTIVE begin 278 baseline=2\nSELECTIVE reimport returned 100ms restored=2\nSELECTIVE COMPLETE\n")
        self.assertEqual(helper.verify_reimport_marker(log,278),100)

    def test_cache_delta_lossy_excluded_or_unlisted_rejected(self):
        before = {r["path"]:"aa" for r in self.rows}
        after = before.copy()
        selected = self.rows[-1]["path"]
        after[selected] = "bb"
        self.assertEqual(helper.validate_cache_delta(self.rows,before,after),[selected])
        for row in self.rows[:3]:
            changed=after.copy()
            changed[row["path"]]="drift"
            with self.assertRaises(ValueError):
                helper.validate_cache_delta(self.rows,before,changed)
        with self.assertRaises(ValueError):
            helper.validate_cache_delta(self.rows,before,before)
        with self.assertRaises(ValueError):
            helper.validate_cache_delta(self.rows,before,{**after,"unlisted":"xx"})

    def test_native_decode_rejects_identical_errors_or_wrong_name(self):
        log = self.base/"decode.log"
        row = {"name":"a.ctex","baseline":{"load_error":True},"variant":{"load_error":True},"all_mips_exact":True}
        log.write_text("DECODE "+json.dumps(row)+"\n")
        with self.assertRaises(ValueError):
            helper.decode_receipt(log,{"a.ctex"})
        v={"bytes":4,"compressed_image":False,"decoded_sha256":"x","format":5,"mips":0,"size":[1,1]}
        row["baseline"]=v
        row["variant"]=v.copy()
        log.write_text("DECODE "+json.dumps(row)+"\n")
        with self.assertRaises(ValueError):
            helper.decode_receipt(log,{"b.ctex"})
        self.assertEqual(len(helper.decode_receipt(log,{"a.ctex"})),1)

    def test_source_changes_and_uid_exception(self):
        old = {"one.gd":"abc","same.import":"def"}
        helper.verify_sources(old,old)
        helper.verify_sources(old,{**old,"one.gd.uid":"new"},generated_uids=True)
        for changed in [{"one.gd":"abc"},{"one.gd":"abc","same.import":"changed"},{**old,"unwanted.png":"new"}]:
            with self.assertRaises(ValueError):
                helper.verify_sources(old,changed,generated_uids=True)

    def test_post_export_symlink_paths_rejected_before_write(self):
        work=self.base/"prepared"
        work.mkdir()
        game=work/"game"
        game.mkdir()
        cache=game/".godot/imported"
        cache.mkdir(parents=True)
        proof=work/"proof"
        proof.mkdir()
        (game/"project.godot").write_bytes(self.config)
        (proof/"receipt.json").write_text("{}")
        sentinel=self.base/"sentinel"
        sentinel.write_text("outside")
        (proof/"post-export-cache.json").symlink_to(sentinel)
        with self.assertRaises(ValueError):
            helper.verify_cache(work)
        self.assertEqual(sentinel.read_text(),"outside")
        (proof/"post-export-cache.json").unlink()
        alias=self.base/"alias"
        alias.symlink_to(work,target_is_directory=True)
        with self.assertRaises(ValueError):
            helper.verify_cache(alias)
        real_proof=self.base/"other-proof"
        proof.rename(real_proof)
        proof.symlink_to(real_proof,target_is_directory=True)
        with self.assertRaises(ValueError):
            helper.verify_cache(work)
        self.assertFalse((real_proof/"post-export-cache.json").exists())

    def test_editor_killed_on_timeout(self):
        proc = Mock()
        proc.pid = 99999
        proc.wait.side_effect = [subprocess.TimeoutExpired("mock",1),-9]
        with patch.object(helper.subprocess,"Popen",return_value=proc), patch.object(helper.os,"killpg") as kill:
            with self.assertRaises(subprocess.TimeoutExpired):
                helper.run_engine(Path("dummy"),[],self.base/"log",{},1)
            kill.assert_called_once_with(99999,helper.signal.SIGKILL)


if __name__ == "__main__":
    unittest.main()
