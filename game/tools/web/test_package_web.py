"""Run with: python3 -m unittest discover -s game/tools/web"""
import gzip
from pathlib import Path
import tempfile
import unittest
import package_web as web

# Pinned 4.8 seam; a changed loader/HTML template must fail instead of guessing.
SHELL = """<html lang="en"><style>#status {color:#242424}</style><div id="status-notice"></div>
<script>
	function setStatusNotice(text) {
	}
	function displayFailureNotice(err) {
		setStatusNotice(err.message);
	}
	const missing = Engine.getMissingFeatures({});
	if (missing.length) {
		displayFailureNotice(missingMsg + missing.join('\\n'));
	} else {
		engine.startGame({}).then(() => {
			setStatusMode('hidden');
		}, displayFailureNotice);
	}
</script></html>"""
SENTINEL = b'\x00asmfixture'

class BootstrapTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dist = Path(tmp.name)
        self.page = self.dist / 'index.html'
        self.loader = self.dist / 'index.js'
        self.raw = self.dist / 'index.wasm'
        self.packed = self.dist / 'engine.bin'
        self.page.write_text(SHELL)
        self.loader.write_text('function fetchResource(file) {' + web.LOADER_ANCHOR + '});}')
        self.raw.write_bytes(SENTINEL)
        (self.dist / 'index.pck').write_bytes(b'unchanged game')

    def files(self):
        return {p.name:p.read_bytes() for p in self.dist.iterdir()}

    def test_fresh_pack_preserves_start_paths_and_compression(self):
        web.package(self.dist)
        self.assertEqual(gzip.decompress(self.packed.read_bytes()), SENTINEL)
        self.assertFalse(self.raw.exists())
        self.assertEqual(self.loader.read_text().count(web.PACKED_LOADER), 1)
        html = self.page.read_text()
        self.assertEqual(html.count(web.MARK), 1)
        self.assertIn(SHELL[SHELL.index('	const missing'):], html)
        self.assertIn('id="od-retry"', html)
        self.assertIn('id="od-copy"', html)
        self.assertIn('role="status"', html)
        self.assertNotIn('Thiết bị chưa bật', html)

    def test_existing_shell_only_idempotent(self):
        web.package(self.dist)
        legacy = SHELL.replace('</style>', web.SPLASH+'</style>').replace(web.GODOT_NOTICE, web.LEGACY_NOTICE)
        self.page.write_text(legacy)
        before = self.files()
        web.package(self.dist, bootstrap_only=True)
        after = self.files()
        self.assertEqual([k for k in before if before[k] != after[k]], ['index.html'])
        self.assertEqual(self.page.read_text().count(web.SPLASH.strip()), 1)
        self.assertNotIn(web.LEGACY_NOTICE, self.page.read_text())
        self.assertIn(web.GODOT_NOTICE, self.page.read_text())
        web.package(self.dist, bootstrap_only=True)
        self.assertEqual(after, self.files())

    def test_unknown_loader_or_shell_is_not_partially_rewritten(self):
        self.loader.write_text('unrecognized')
        before = self.files()
        with self.assertRaises(ValueError):
            web.package(self.dist)
        self.assertEqual(before, self.files())
        self.loader.write_text(web.LOADER_ANCHOR)
        self.page.write_text('unknown html')
        before = self.files()
        with self.assertRaises(ValueError):
            web.package(self.dist)
        self.assertEqual(before, self.files())

    def test_incompatible_modes_refused(self):
        before = self.files()
        with self.assertRaises(ValueError):
            web.package(self.dist, bootstrap_only=True)
        self.assertEqual(before, self.files())
        web.package(self.dist)
        before = self.files()
        with self.assertRaises(ValueError):
            web.package(self.dist)
        self.assertEqual(before, self.files())

if __name__ == '__main__':
    unittest.main()
