"""Lightweight tests using real, archived Godot 4.8 export fixtures."""
from dataclasses import replace
from pathlib import Path
import struct
import hashlib
import unittest
import scene_id_guard as g

FIX = Path(__file__).parent / "fixtures"

class SceneGuardTest(unittest.TestCase):
    def setUp(self):
        common = {"path":g.MAIN_SCENE,"source":(FIX/"main.tscn").read_bytes(),
                  "scene_remap":(FIX/"main.tscn.remap").read_bytes(),
                  "script_remap":(FIX/"main.gd.remap").read_bytes(),
                  "compiled_script_sha256":g.MAIN_SCRIPT_SHA}
        self.old = g.MainSceneEvidence(scene=(FIX/"old.scn").read_bytes(), **common)
        self.new = replace(self.old, scene=(FIX/"new.scn").read_bytes())

    def changed(self, offset, value, n=4):
        data=bytearray(self.new.scene)
        data[offset:offset+n]=value.to_bytes(n,"little")
        return replace(self.new,scene=bytes(data))

    def test_actual_two_native_scene_fixtures(self):
        self.assertTrue(g.generated_main_id_only(self.old, self.new))
        self.assertTrue(g.generated_main_id_only(self.old,self.changed(g.ID_OFFSET,1)))
        self.assertTrue(g.generated_main_id_only(self.old,self.changed(g.ID_OFFSET,2**31-1)))

    def test_unchanged_scene_does_not_need_exception(self):
        self.assertFalse(g.generated_main_id_only(self.old,self.old))

    def test_mutation_outside_single_id(self):
        for offset in [0,321,450,684,689,860]:
            old=self.new.scene[offset]
            self.assertFalse(g.generated_main_id_only(self.old,self.changed(offset,old^1,n=1)),offset)

    def test_extra_nodes_or_connections_or_paths(self):
        for key,kind in [("node_count",3),("conn_count",3),("conns",32),
                         ("node_paths",30),("id_paths",30),("editable_instances",30)]:
            at,_=g._value_at(self.new.scene,key,kind)
            self.assertFalse(g.generated_main_id_only(self.old,self.changed(at,2)),key)

    def test_multiple_id_entries_or_fields(self):
        at,_=g._value_at(self.new.scene,"node_ids",32)
        self.assertFalse(g.generated_main_id_only(self.old,self.changed(at,2)))
        data=bytearray(self.new.scene)
        start=self.new.scene.index(b"node_ids")-8
        data[20:20+25]=data[start:start+25]
        self.assertFalse(g.generated_main_id_only(self.old,replace(self.new,scene=bytes(data))))

    def test_negative_zero_or_out_of_range_id(self):
        for invalid in [0,2**31,2**32-1]:
            self.assertFalse(g.generated_main_id_only(self.old,self.changed(g.ID_OFFSET,invalid)),invalid)

    def test_source_path_remap_or_script_mismatch(self):
        for invalid in [
            replace(self.new,source=self.new.source+b"\n"),
            replace(self.new,source=self.new.source.replace(b'type="Control"',b'type="Node"')),
            replace(self.new,path=".godot/exported/other-main.scn"),
            replace(self.new,scene_remap=self.new.scene_remap+b"\n"),
            replace(self.new,script_remap=self.new.script_remap.replace(b"main.gdc",b"other.gdc")),
            replace(self.new,compiled_script_sha256="0"*64),
        ]:
            self.assertFalse(g.generated_main_id_only(self.old,invalid),invalid)

    def test_bad_size_or_missing_type(self):
        self.assertFalse(g.generated_main_id_only(self.old,replace(self.new,scene=self.new.scene+b"\x00")))
        at,_=g._value_at(self.new.scene,"node_ids",32)
        self.assertFalse(g.generated_main_id_only(self.old,self.changed(at-4,31)))

# Synthetic small unit fixture only: not an actual released PCK. Actual
# Godot PCK validation is separately recorded in the historical run log.
def fake_pck(entries):
    data = bytearray()
    records = []
    for name, payload in entries.items():
        records.append((name.encode()+b"\0", len(data), len(payload), hashlib.md5(payload).digest()))
        data.extend(payload)
    base = struct.calcsize("<6I2Q")
    directory = base + len(data)
    header = struct.pack("<6I2Q",0x43504447,4,4,8,0,2,base,directory)
    out = bytearray(header)+data+bytearray(struct.pack("<I",len(records)))
    for name, offset, length, md5 in records:
        out.extend(struct.pack("<I",len(name))+name+struct.pack("<2Q",offset,length)+md5+struct.pack("<I",0))
    return bytes(out)


class PckDifferentialTest(unittest.TestCase):
    CTEX = ".godot/imported/ground-a.webp-0123456789abcdef0123456789abcdef.ctex"

    def setUp(self):
        self.prior = {"project.binary":b"head-v1-tail", self.CTEX:b"old tex", "other":b"keep"}
        self.candidate = dict(self.prior)
        self.candidate["project.binary"]=b"head-v2-tail"
        self.candidate[self.CTEX]=b"new tex"

    def compare(self, candidate):
        return g.verify_packaging_pck(fake_pck(self.prior),fake_pck(candidate),
                       approved_ctex=[self.CTEX],prior_main_source=b"",candidate_main_source=b"",
                       old_version="v1",new_version="v2")

    def test_only_explicit_texture_and_version_changes(self):
        self.assertEqual(set(self.compare(self.candidate)),{self.CTEX,"project.binary"})

    def test_unapproved_payload_or_added_resource_or_project_change_rejected(self):
        for c in [dict(self.candidate,other=b"changed"),dict(self.candidate,extra=b"new"),
                  dict(self.candidate,**{"project.binary":b"something-v2-tail"})]:
            with self.assertRaises(ValueError):
                self.compare(c)

    def test_resource_md5_tamper_rejected(self):
        a=bytearray(fake_pck(self.prior))
        a[struct.calcsize("<6I2Q")] ^= 1
        with self.assertRaises(ValueError):
            g.read_pck_payloads(a)


if __name__=="__main__":
    unittest.main()
