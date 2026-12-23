#!/usr/bin/env python3
"""Negative cases for native wardrobe source validation (no project edits)."""
import copy
import tempfile
import unittest
from pathlib import Path
from shutil import copytree

from import_worn import REPO, normalize, read, write


class Contract(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.proto = Path(temporary.name)
        original = REPO / "prototypes/p0a5-04"
        copytree(original / "battle", self.proto / "battle")
        copytree(original / "art/gear-vang-idle-v1", self.proto / "art/gear-vang-idle-v1")
        copytree(original / "art/battle-idle-v1", self.proto / "art/battle-idle-v1")
        self.manifest = self.proto / "art/gear-vang-idle-v1/manifest.json"
        self.atlas = self.proto / "art/battle-idle-v1/vang-battle.png"
        self.paws = self.manifest.with_name("soft-paws.png")

    def test_frozen_input(self):
        data, sources, images = normalize(self.proto)
        self.assertEqual(len(sources), 11)
        self.assertEqual(len(images), 11)
        self.assertEqual(data["pivot"], [64, 119])
        self.assertEqual(data["durationMs"]["up"], [640, 420])
        self.assertEqual(data["durationMs"]["down"], [1180, 150])

    def test_tampered_base_or_layer(self):
        for path in (self.atlas, self.paws):
            original = path.read_bytes()
            with self.subTest(path=path.name):
                path.write_bytes(original + b"changed")
                with self.assertRaisesRegex(ValueError, "checksum mismatch"):
                    normalize(self.proto)
                path.write_bytes(original)

    def test_missing_layer(self):
        self.paws.unlink()
        with self.assertRaisesRegex(ValueError, "Missing"):
            normalize(self.proto)

    def test_isolation_and_registration(self):
        data = read(self.manifest)
        for key, value in {"identity": "milo", "age": "adult", "actions": ["run"], "pivot": [64, 118],
                           "attachmentOrigin": [1, 0], "directions": list(reversed(data["directions"])),
                           "paintOrder": list(reversed(data["paintOrder"]))}.items():
            with self.subTest(key=key):
                write(self.manifest, {**data, key: value})
                with self.assertRaises(ValueError):
                    normalize(self.proto)
        bad_slot = copy.deepcopy(data)
        bad_slot["items"]["soft-paws"]["slot"] = "collar"
        write(self.manifest, bad_slot)
        with self.assertRaisesRegex(ValueError, "Unexpected path/slot"):
            normalize(self.proto)

    def test_no_substitute_path(self):
        data = read(self.manifest)
        data["items"]["soft-paws"]["file"] = "runner-paws.png"
        write(self.manifest, data)
        with self.assertRaisesRegex(ValueError, "Unexpected path/slot"):
            normalize(self.proto)


if __name__ == "__main__":
    unittest.main(verbosity=2)
