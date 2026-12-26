"""Run with: python3 -m unittest discover -s game/tools/web"""
import gzip
import hashlib
from pathlib import Path
import tempfile
import unittest
import package_web as web

# Pinned 4.8 seam; a changed loader/HTML template must fail instead of guessing.
SHELL = """<html lang="en"><title>OverDogs</title><img id="status-splash" class="show-image--true fullsize--true use-filter--true" src="index.png" alt=""><progress id="status-progress"></progress><style>#status {color:#242424}</style><div id="status-notice"></div>
<script>
	function setStatusMode(mode) {
		statusProgress.style.display = mode === 'progress' ? 'block' : 'none';
	}
	function setStatusNotice(text) {
	}
	function displayFailureNotice(err) {
		setStatusNotice(err.message);
	}
	const missing = Engine.getMissingFeatures({});
	if (missing.length) {
		displayFailureNotice(missingMsg + missing.join('\\n'));
	} else {
		engine.startGame({
			'onProgress': function (current, total) {
				""" + web.PROGRESS_CALLBACK + """
			},
		}).then(() => {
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
        self.splash = self.dist / 'index.png'
        self.splash.write_bytes(b'old Godot logo fixture')
        (self.dist / 'index.icon.png').write_bytes(b'favicon untouched')
        (self.dist / 'index.apple-touch-icon.png').write_bytes(b'Apple icon untouched')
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
        self.assertEqual(self.splash.read_bytes(), web.SPLASH_ART.read_bytes())
        version = hashlib.sha256(web.SPLASH_ART.read_bytes()).hexdigest()[:12]
        self.assertIn(f'src="index.png?v={version}" alt="OverDogs"', html)
        self.assertIn('<title>OverDogs</title>', html)
        self.assertEqual(html.count(web.RECEIPT_MARK), 1)
        self.assertEqual(html.count(web.PALETTE_MARK), 1)
        self.assertEqual(html.count('Bản tải web: '), 2)
        self.assertIn('fullsize--false use-filter--false', html)
        self.assertIn(SHELL[SHELL.index('	const missing'):].replace(web.PROGRESS_CALLBACK, web.PROGRESS_UPDATE), html)
        self.assertEqual(html.count(web.RUNNER_MARK), 1)
        self.assertEqual((self.dist / 'milo-run.png').read_bytes(), web.RUNNER_ART.read_bytes())
        self.assertIn('aria-label="Tiến độ tải trò chơi"', html)
        self.assertIn('prefers-reduced-motion:reduce', html)
        self.assertIn('id="od-retry"', html)
        self.assertIn('id="od-copy"', html)
        self.assertIn('role="status"', html)
        self.assertNotIn('Thiết bị chưa bật', html)

    def test_site_release_valid_pck_at_target_and_ancillary_at_cap(self):
        pck = self.dist / 'index.pck'
        with pck.open('r+b') as f:
            f.truncate(web.SITE_PCK_TARGET)
        ancillary = self.dist / 'asset.bin'
        with ancillary.open('wb') as f:
            f.truncate(web.SITE_FILE_CAP)
        before_hash = hashlib.sha256(pck.read_bytes()).hexdigest()
        web.package(self.dist, site_release=True)
        sizes = web.site_release_sizes(self.dist)
        self.assertEqual(sizes['index.pck'], web.SITE_PCK_TARGET)
        self.assertEqual(sizes['asset.bin'], web.SITE_FILE_CAP)
        self.assertEqual(hashlib.sha256(pck.read_bytes()).hexdigest(), before_hash)
        self.assertEqual(gzip.decompress(self.packed.read_bytes()), SENTINEL)
        self.assertNotIn('index.wasm', sizes)
        web.package(self.dist, bootstrap_only=True, site_release=True)
        self.assertEqual(web.site_release_sizes(self.dist), sizes)

    def _assert_site_rejected_without_rewrite(self, pattern):
        before = {p.name:(p.stat().st_size,p.stat().st_mtime_ns) for p in self.dist.iterdir()}
        page = self.page.read_bytes()
        loader = self.loader.read_bytes()
        with self.assertRaisesRegex(ValueError, pattern):
            web.package(self.dist, site_release=True)
        self.assertEqual(before, {p.name:(p.stat().st_size,p.stat().st_mtime_ns) for p in self.dist.iterdir()})
        self.assertEqual(self.page.read_bytes(), page)
        self.assertEqual(self.loader.read_bytes(), loader)
        self.assertTrue(self.raw.is_file())
        self.assertFalse(self.packed.exists())

    def test_site_cap_rejects_real_oversize_pck_before_rewrite(self):
        with (self.dist / 'index.pck').open('r+b') as f:
            f.truncate(28_154_208)
        self._assert_site_rejected_without_rewrite('Site upload file cap.*index.pck=28,154,208')

    def test_site_target_rejects_under_cap_without_headroom(self):
        with (self.dist / 'index.pck').open('r+b') as f:
            f.truncate(web.SITE_PCK_TARGET + 1)
        self._assert_site_rejected_without_rewrite('Site PCK release target.*index.pck=24,000,001')

    def test_site_cap_checks_non_pck_uploads(self):
        with (self.dist / 'oversize.bin').open('wb') as f:
            f.truncate(web.SITE_FILE_CAP + 1)
        self._assert_site_rejected_without_rewrite('Site upload file cap.*oversize.bin=26,214,401')

    def test_site_guard_fails_for_missing_or_empty_pck(self):
        (self.dist / 'index.pck').write_bytes(b'')
        self._assert_site_rejected_without_rewrite('nonempty actual Godot index.pck')
        (self.dist / 'index.pck').unlink()
        self._assert_site_rejected_without_rewrite('nonempty actual Godot index.pck')

    def test_site_guard_measures_post_gzip_engine_not_removed_wasm(self):
        with self.raw.open('r+b') as f:
            f.truncate(web.SITE_FILE_CAP + 1)
        web.package(self.dist, site_release=True)
        self.assertLess(self.packed.stat().st_size, web.SITE_FILE_CAP)
        self.assertEqual(len(gzip.decompress(self.packed.read_bytes())), web.SITE_FILE_CAP + 1)
        self.assertFalse(self.raw.exists())

    def test_site_existing_bootstrap_is_also_guarded(self):
        web.package(self.dist)
        with (self.dist / 'index.pck').open('r+b') as f:
            f.truncate(web.SITE_PCK_TARGET+1)
        before = self.page.read_bytes()
        with self.assertRaisesRegex(ValueError, 'Site PCK release target'):
            web.package(self.dist, bootstrap_only=True, site_release=True)
        self.assertEqual(self.page.read_bytes(),before)
        self.assertEqual(gzip.decompress(self.packed.read_bytes()),SENTINEL)

    def test_generic_packaging_retains_other_host_support(self):
        with (self.dist / 'index.pck').open('r+b') as f:
            f.truncate(web.SITE_FILE_CAP+1)
        web.package(self.dist)
        self.assertEqual((self.dist / 'index.pck').stat().st_size,web.SITE_FILE_CAP+1)
        self.assertEqual(gzip.decompress(self.packed.read_bytes()),SENTINEL)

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

    def test_v4_old_logo_replaced_without_changing_engine_pck_or_icons(self):
        web.package(self.dist)
        # Previously packed with the recovery panel, but before branding fix.
        self.page.write_text(web.startup_shell(SHELL))
        self.splash.write_bytes(b'old Godot logo fixture')
        before = self.files()
        web.package(self.dist, bootstrap_only=True)
        after = self.files()
        self.assertEqual({k for k in before if before[k] != after[k]}, {'index.html', 'index.png'})
        self.assertEqual(self.splash.read_bytes(), web.SPLASH_ART.read_bytes())
        self.assertIn('<title>OverDogs</title>', self.page.read_text())
        self.assertEqual(self.page.read_text().count(web.MARK), 1)
        web.package(self.dist, bootstrap_only=True)
        self.assertEqual(after, self.files())

    def test_existing_runner_late_progress_guard_upgrade_is_shell_only(self):
        web.package(self.dist)
        fresh = self.page.read_text()
        self.assertIn("if (!initializing) return;", fresh)
        self.assertIn("if (!track || !label || !statusProgress) return;", fresh)
        # A previously packaged runner must be upgraded without rewriting the
        # PCK, engine, sprites, icons, or existing version receipt.
        self.page.write_text(fresh.replace(web.PROGRESS_UPDATE, web.PROGRESS_UPDATE_LEGACY, 1))
        before = self.files()
        web.package(self.dist, bootstrap_only=True)
        after = self.files()
        self.assertEqual([k for k in before if before[k] != after[k]], ['index.html'])
        self.assertEqual(fresh, self.page.read_text())
        web.package(self.dist, bootstrap_only=True)
        self.assertEqual(after, self.files())

    def test_unknown_already_packaged_progress_shape_is_rejected(self):
        web.package(self.dist)
        self.page.write_text(self.page.read_text().replace(web.PROGRESS_UPDATE, "unknownProgress(current, total);", 1))
        before = self.files()
        with self.assertRaises(ValueError):
            web.package(self.dist, bootstrap_only=True)
        self.assertEqual(before, self.files())

    def test_existing_brand_before_runner(self):
        web.package(self.dist)
        self.page.write_text(web.branded_splash(web.startup_shell(SHELL), web.SPLASH_ART.read_bytes()))
        atlas = self.dist / 'milo-run.png'
        atlas.unlink()
        before = self.files()
        web.package(self.dist, bootstrap_only=True)
        after = self.files()
        self.assertEqual({k for k in after if k not in before or before[k] != after[k]}, {'index.html', 'milo-run.png'})
        version = hashlib.sha256(web.RUNNER_ART.read_bytes()).hexdigest()[:12]
        self.assertIn(f'milo-run.png?v={version}', self.page.read_text())
        self.assertEqual(atlas.read_bytes(), web.RUNNER_ART.read_bytes())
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

    def test_bootstrap_receipt_uses_existing_version_or_unknown(self):
        web.package(self.dist)
        for marker, expected in [('', 'unknown'),
                                  ('<meta name="overdogs-version" content="20.12.2026-patch010">', '20.12.2026-patch010')]:
            self.page.write_text(SHELL.replace('<title>OverDogs</title>', '<title>OverDogs</title>' + marker))
            web.package(self.dist, bootstrap_only=True)
            html = self.page.read_text()
            self.assertIn('loader=' + expected + ' | phase=', html)
            self.assertEqual(html.count('Bản tải web: ' + expected), 2)
            web.package(self.dist, bootstrap_only=True)
            self.assertEqual(html, self.page.read_text())
        self.page.write_text(SHELL.replace('<title>OverDogs</title>', '<title>OverDogs</title><meta name="overdogs-version" content="bad">'))
        with self.assertRaises(ValueError):
            web.package(self.dist, bootstrap_only=True)

    def test_palette_refresh_preserves_prior_bootstrap_and_receipt(self):
        web.package(self.dist)
        # Recover a packaged v005 shell by removing just the v006 CSS layer.
        palette = (web.TOOLS / 'startup_palette.css').read_text(encoding='utf-8')
        fresh = self.page.read_text()
        self.assertIn(palette, fresh)
        self.page.write_text(fresh.replace(palette + '\n', ''))
        before = self.files()
        web.package(self.dist, bootstrap_only=True)
        after = self.files()
        self.assertEqual([k for k in before if before[k] != after[k]], ['index.html'])
        self.assertEqual(fresh, self.page.read_text())
        self.assertIn('#13272d', palette)
        self.assertIn('#1b353b', palette)
        self.assertIn('#6de2ce', palette)
        self.assertRegex(palette, r'#status-progress.*accent-color:var\(--od-boot-jade\)')
        web.package(self.dist, bootstrap_only=True)
        self.assertEqual(after, self.files())

    def test_palette_keeps_text_controls_and_focus_legible(self):
        import re
        palette = (web.TOOLS / 'startup_palette.css').read_text(encoding='utf-8')
        tokens = dict(re.findall(r'--od-boot-(\w+): (#\w{6});', palette))
        def luminance(color):
            channels = (int(color[i:i+2], 16) / 255 for i in (1, 3, 5))
            rgb = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)
            return sum(c * w for c, w in zip(rgb, (0.2126, 0.7152, 0.0722)))
        def contrast(first, second):
            a, b = sorted((luminance(tokens[first]), luminance(tokens[second])))
            return (b + 0.05) / (a + 0.05)
        for first, second in [('ink', 'bg'), ('ink', 'panel'), ('muted', 'panel'), ('jade', 'bg')]:
            self.assertGreaterEqual(contrast(first, second), 4.5, (first, second))
        for first, second in [('edge', 'panel'), ('jade', 'panel'), ('ink', 'panel')]:
            self.assertGreaterEqual(contrast(first, second), 3.0, (first, second))

    def test_native_boot_color_matches_web_background(self):
        project = (web.TOOLS.parents[1] / 'project.godot').read_text()
        rgba = project.split('boot_splash/bg_color=Color(')[1].split(')')[0]
        rgb = [round(float(channel) * 255) for channel in rgba.split(',')[:3]]
        self.assertEqual(rgb, [19, 39, 45])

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
