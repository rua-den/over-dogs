import io
import struct
import unittest
from PIL import Image
from verify import levels_match, patch019_project_delta, uid_map


def fake_resource(pixels, mode="RGBA", lossy=False, ends=b"", header_size=1):
    im = Image.frombytes(mode, (2, 1), bytes(pixels))
    encoded = io.BytesIO()
    im.save(encoded, format="WEBP", lossless=not lossy, exact=True)
    payload = encoded.getvalue()
    header = bytearray(52)
    header[:4] = b"GST2"
    struct.pack_into("<I", header, 4, header_size)
    return bytes(header) + struct.pack("<I", len(payload)) + payload + ends


class Guard(unittest.TestCase):
    px = (0, 1, 2, 0, 3, 4, 5, 255)

    def test_same_even_when_alpha_zero(self):
        a = fake_resource(self.px)
        self.assertEqual(levels_match(a, a), 1)

    def test_changed_hidden_rgb_rejected(self):
        a = fake_resource(self.px)
        b = fake_resource((7, *self.px[1:]))
        with self.assertRaises(ValueError):
            levels_match(a, b)

    def test_extra_data_rejected(self):
        a = fake_resource(self.px)
        with self.assertRaises(ValueError):
            levels_match(a, a + b"x")

    def test_metadata_change_rejected(self):
        with self.assertRaises(ValueError):
            levels_match(fake_resource(self.px), fake_resource(self.px, header_size=2))

    def test_changed_lossy_stream_rejected(self):
        with self.assertRaises(ValueError):
            levels_match(fake_resource(self.px), fake_resource(self.px, lossy=True))

    def test_project_change_rejected(self):
        with self.assertRaises(ValueError):
            patch019_project_delta(b"ECFG\0\0\0\0", b"ECFG\0\0\0\0")

    def test_duplicate_uid_path_rejected(self):
        p=b"res://a"; row=struct.pack("<QI",7,len(p))+p
        with self.assertRaises(ValueError):
            uid_map(struct.pack("<I",2)+2*row)

if __name__=="__main__":
    unittest.main()
