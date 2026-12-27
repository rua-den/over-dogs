"""Package a fresh Godot 4.8 export, or update only a previously packaged shell."""
import argparse
import gzip
import hashlib
import re
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
SPLASH_ART = TOOLS.parents[1] / 'assets' / 'icon.png'
RUNNER_ART = TOOLS.parents[1] / 'assets' / 'sprites' / 'milo_run.png'
RUNNER_MARK = '<!-- overdogs-milo-runner:v1 -->'
MARK = '<!-- overdogs-startup-help:v1 -->'
LOADER_ANCHOR = 'return fetch(file).then(function (response) {'
PACKED_LOADER = """const resource = file.endsWith('.wasm')
            ? fetch('engine.bin').then(response => {
                if (!response.ok) throw Error('Không tải được engine. Hãy tải lại trang.');
                const stream = response.body.pipeThrough(new DecompressionStream('gzip'));
                return new Response(stream, {headers: {'Content-Type': 'application/wasm'}});
            }) : fetch(file);
        return resource.then(function (response) {"""
SPLASH = """
#status-splash {max-width:34vw;max-height:26vh;bottom:18%;border-radius:22%}
#status-progress {bottom:29%;max-width:300px;accent-color:#ffc94d}
#status:has(#status-progress[style*="block"])::after {content:"OverDogs · Đang vào sân…";position:absolute;bottom:34%;font:bold 18px system-ui;color:#fff6df}
"""
LEGACY_NOTICE = """displayFailureNotice(missing.some(item => item.includes('WebGL2'))
        ? 'Thiết bị chưa bật WebGL2. Hãy mở link bằng Chrome hoặc Safari mới nhất và bật tăng tốc đồ họa.'
        : missingMsg + missing.join('\\n'));"""
GODOT_NOTICE = r"displayFailureNotice(missingMsg + missing.join('\n'));"

def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f'Unexpected Godot shell/loader; inspect before packaging ({old[:50]!r})')
    return text.replace(old, new, 1)

def startup_shell(html):
    if MARK in html:
        return html
    html = html.replace('lang="en"', 'lang="vi"').replace('#242424', '#173229')
    if LEGACY_NOTICE in html:
        html = once(html, LEGACY_NOTICE, GODOT_NOTICE)
    # Confirm both genuine error entry points. Do not change the feature check or happy path.
    for anchor in [GODOT_NOTICE, '}, displayFailureNotice);', 'const missing = Engine.getMissingFeatures(']:
        if html.count(anchor) != 1:
            raise ValueError(f'Unexpected Godot startup path: {anchor}')
    before = '\tfunction setStatusNotice(text) {'
    after = '\tconst missing = Engine.getMissingFeatures('
    if html.count(before) != 1 or html.index(before) >= html.index(after):
        raise ValueError('Unexpected Godot failure handler')
    js = (TOOLS / 'startup_help.js').read_text(encoding='utf-8')
    html = html[:html.index(before)] + js + '\n' + html[html.index(after):]
    template = (TOOLS / 'startup_help.html').read_text(encoding='utf-8').strip()
    html = once(html, '<div id="status-notice"></div>', MARK + '\n' + template)
    css = (TOOLS / 'startup_help.css').read_text(encoding='utf-8')
    return once(html, '</style>', ('' if SPLASH.strip() in html else SPLASH) + css + '\n</style>')

def branded_splash(html, art):
    # Independent of the recovery-panel marker: old packaged V4 HTML still has
    # the Godot image. Use the same existing dog artwork as the native boot.
    if html.count('<title>OverDogs</title>') != 1:
        raise ValueError('Unexpected Godot page title')
    version = hashlib.sha256(art).hexdigest()[:12]
    pattern = (r'<img id="status-splash" class="show-image--(?:true|false) '
               r'fullsize--(?:true|false) use-filter--(?:true|false)" '
               r'src="index\.png(?:\?v=[0-9a-f]{12})?" alt="(?:OverDogs)?">')
    markup = ('<img id="status-splash" class="show-image--true fullsize--false use-filter--false" '
              f'src="index.png?v={version}" alt="OverDogs">')
    if len(re.findall(pattern, html)) != 1:
        raise ValueError('Unexpected Godot splash image markup')
    return re.sub(pattern, lambda _: markup, html, count=1)

PROGRESS_CALLBACK = """if (current > 0 && total > 0) {
					statusProgress.value = current;
					statusProgress.max = total;
				} else {
					statusProgress.removeAttribute('value');
					statusProgress.removeAttribute('max');
				}"""
PROGRESS_UPDATE_LEGACY = """const track = document.getElementById('od-track');
				const label = document.getElementById('od-load-label');
				const known = Number.isFinite(current) && Number.isFinite(total) && total > 0 && current >= 0;
				if (known) {
					const loaded = Math.max(0, Math.min(current, total));
					const ratio = loaded / total;
					statusProgress.max = total;
					statusProgress.value = loaded;
					track.style.setProperty('--od-ratio', String(ratio));
					label.textContent = ratio === 1 ? 'Đang vào sân… (100%)' : 'Đang tải… ' + Math.floor(ratio * 100) + '%';
				} else {
					statusProgress.removeAttribute('value');
					statusProgress.removeAttribute('max');
					track.style.setProperty('--od-ratio', '0');
					label.textContent = 'Đang tải…';
				}"""

# The engine may invoke onProgress even after its startup promise settles and
# setStatusMode('hidden') removes the loading subtree. Keep the engine's
# initialization lifetime authoritative; do not touch detached DOM nodes.
PROGRESS_UPDATE = "if (!initializing) return;\n\t\t\t\t" + PROGRESS_UPDATE_LEGACY.replace(
    "const label = document.getElementById('od-load-label');",
    "const label = document.getElementById('od-load-label');\n\t\t\t\t"
    "if (!track || !label || !statusProgress) return;", 1)

def runner_shell(html, atlas):
    version = hashlib.sha256(atlas).hexdigest()[:12]
    url = f'milo-run.png?v={version}'
    if RUNNER_MARK in html:
        anchor = r'milo-run\.png\?v=[0-9a-f]{12}'
        if len(re.findall(anchor, html)) != 1:
            raise ValueError('Unexpected Milo runner asset reference')
        # Upgrade exact earlier packaged shells as well as fresh exports.
        # Preserve their existing game/version receipt and refuse unknown shapes.
        if html.count(PROGRESS_UPDATE) != 1:
            html = once(html, PROGRESS_UPDATE_LEGACY, PROGRESS_UPDATE)
        return re.sub(anchor, url, html, count=1)
    # Place a real progress element and decorative runner together. The whole
    # loading panel follows the engine's actual status mode.
    pattern = r'(<img id="status-splash"[^>]*>)\s*<progress id="status-progress"></progress>'
    if len(re.findall(pattern, html)) != 1:
        raise ValueError('Unexpected splash/progress markup')
    def markup(match):
        return (RUNNER_MARK + '\n<div id="od-loading" hidden style="--od-milo-art:url(\'' + url + '\')">'
                + match.group(1) + '<div>OverDogs</div>'
                + '<div id="od-track"><span id="od-milo-runner" aria-hidden="true"></span>'
                + '<progress id="status-progress" aria-label="Tiến độ tải trò chơi"></progress></div>'
                + '<div id="od-load-label">Đang tải…</div></div>')
    html = re.sub(pattern, markup, html, count=1)
    mode = "statusProgress.style.display = mode === 'progress' ? 'block' : 'none';"
    html = once(html, mode, mode + "\n\t\tdocument.getElementById('od-loading').hidden = mode !== 'progress';")
    html = once(html, PROGRESS_CALLBACK, PROGRESS_UPDATE)
    return once(html, '</style>', (TOOLS / 'startup_runner.css').read_text(encoding='utf-8') + '\n</style>')

VERSION_FORMAT = r"[0-9]{2}\.[0-9]{2}\.[0-9]{4}-patch[0-9]{3}"
VERSION_META = r'<meta name="overdogs-version" content="([^"]+)">'
PALETTE_MARK = '/* overdogs-startup-palette:oc006 */'


def startup_palette(html):
    # Last CSS layer: refresh earlier packaged HTML without replacing its
    # progress callback, recovery handler, or version receipt.
    if PALETTE_MARK in html:
        return html
    palette = (TOOLS / 'startup_palette.css').read_text(encoding='utf-8')
    if palette.count(PALETTE_MARK) != 1:
        raise ValueError('Missing startup palette marker')
    return once(html, '</style>', palette + '\n</style>')


RECEIPT_MARK = '<!-- overdogs-loader-receipt:v1 -->'


def shell_receipt(html, bootstrap_only):
    """Identify the loader, not a game that has not necessarily finished booting."""
    matches = re.findall(VERSION_META, html)
    if len(matches) > 1 or (matches and matches[0] != 'unknown' and not re.fullmatch(VERSION_FORMAT, matches[0])):
        raise ValueError('Unexpected packaged OverDogs version marker')
    if bootstrap_only:
        version = matches[0] if matches else 'unknown'
    else:
        project = (TOOLS.parents[1] / 'project.godot').read_text(encoding='utf-8')
        settings = re.search(r'^\[application\]\s*$(.*?)(?=^\[|\Z)', project, re.M | re.S)
        versions = re.findall(r'^config/version="(' + VERSION_FORMAT + r')"$', settings[1], re.M) if settings else []
        if len(versions) != 1 or (matches and matches[0] != versions[0]):
            raise ValueError('No single matching game release version')
        version = versions[0]
    # A bootstrap refresh may wrap an older PCK. Only its own existing marker
    # can identify that release; never claim the current checkout for it.
    if not matches:
        html = once(html, '<title>OverDogs</title>', '<title>OverDogs</title>\n' +
                    f'<meta name="overdogs-version" content="{version}">')
    if RECEIPT_MARK in html:
        return html
    receipt = f'<small class="od-version">Bản tải web: {version}</small>'
    html = once(html, '<div id="od-load-label">Đang tải…</div>', '<div id="od-load-label">Đang tải…</div>' + receipt)
    html = once(html, '<p id="od-fail-reason"></p>', '<p id="od-fail-reason"></p>' + receipt)
    html = once(html, "'OverDogs Web | phase='", f"'OverDogs Web | loader={version} | phase='")
    return once(html, '</style>', '.od-version{display:block;color:#e7e9cc;font:12px system-ui,sans-serif;text-align:center}\n</style>' + RECEIPT_MARK)


# The Site publisher accepts a maximum of 25 MiB per file. Keep extra
# headroom on the monolithic game PCK so the next small update still fits.
# Other hosts may accept larger exports; only the Site release opts in.
SITE_FILE_CAP = 25 * 1024 * 1024
SITE_PCK_TARGET = 24_000_000


def site_release_sizes(dist, *, writes=None, removed=()):
    """Validate actual packaged bytes, or a preflight of precisely planned writes.

    Do not change the PCK, split it, or rewrite its loader. The optional writes
    describe known byte counts from the existing packaging operation; they never
    override the PCK size. A final check measures the files on disk again.
    """
    writes = {} if writes is None else writes
    if 'index.pck' in writes or 'index.pck' in removed:
        raise ValueError('Site guard must measure the actual Godot index.pck')
    sizes = {}
    for p in dist.rglob('*'):
        if p.is_symlink():
            raise ValueError(f'Site release refuses symlink in upload: {p.relative_to(dist)}')
        if p.is_file():
            name = p.relative_to(dist).as_posix()
            if name not in removed:
                sizes[name] = p.stat().st_size
    sizes.update(writes)
    pck_size = sizes.get('index.pck', 0)
    if pck_size <= 0:
        raise ValueError('Site release requires a nonempty actual Godot index.pck')
    oversize = sorted((name, size) for name, size in sizes.items() if size > SITE_FILE_CAP)
    if oversize:
        details = ', '.join(f'{name}={size:,} bytes' for name, size in oversize)
        raise ValueError(f'Site upload file cap {SITE_FILE_CAP:,} bytes exceeded: {details}')
    if pck_size > SITE_PCK_TARGET:
        raise ValueError(f'Site PCK release target {SITE_PCK_TARGET:,} bytes exceeded: index.pck={pck_size:,} bytes')
    return sizes


def package(dist, *, bootstrap_only=False, site_release=False):
    page, loader, wasm, packed = (dist / n for n in ('index.html','index.js','index.wasm','engine.bin'))
    old = page.read_text(encoding='utf-8')
    art = SPLASH_ART.read_bytes()
    if not art.startswith(b'\x89PNG\r\n\x1a\n'):
        raise ValueError('Expected approved OverDogs PNG')
    atlas = RUNNER_ART.read_bytes()
    if not atlas.startswith(b'\x89PNG\r\n\x1a\n') or atlas[16:24] != b'\x00\x00\x04\x00' * 2:
        raise ValueError('Expected canonical 1024 x 1024 Milo run atlas')
    splash = dist / 'index.png'
    html = startup_palette(shell_receipt(runner_shell(branded_splash(startup_shell(old), art), atlas), bootstrap_only))
    js = loader.read_text(encoding='utf-8')
    if bootstrap_only:
        if wasm.exists() or not packed.is_file() or js.count(PACKED_LOADER) != 1:
            raise ValueError('--bootstrap-only requires an existing OverDogs packaged export')
    else:
        patched_js = once(js, LOADER_ANCHOR, PACKED_LOADER)
        compressed = gzip.compress(wasm.read_bytes(), compresslevel=6, mtime=0)
    if site_release:
        # Measure exactly what will be uploaded, not the intentionally removed
        # raw WASM or a source asset estimate. Reject before any file changes.
        writes = {'index.html': len(html.encode('utf-8')), 'index.png': len(art),
                  'milo-run.png': len(atlas)}
        removed = ()
        if not bootstrap_only:
            writes.update({'engine.bin': len(compressed),
                           'index.js': len(patched_js.encode('utf-8'))})
            removed = ('index.wasm',)
        site_release_sizes(dist, writes=writes, removed=removed)
    if not bootstrap_only:
        packed.write_bytes(compressed)
        loader.write_text(patched_js, encoding='utf-8')
    if not splash.is_file() or splash.read_bytes() != art:
        splash.write_bytes(art)
    destination = dist / 'milo-run.png'
    if not destination.is_file() or destination.read_bytes() != atlas:
        destination.write_bytes(atlas)
    if html != old:
        page.write_text(html, encoding='utf-8')
    if not bootstrap_only:
        wasm.unlink()
    if site_release:
        verified = site_release_sizes(dist)
        print(f'PASS Site release sizes: index.pck={verified["index.pck"]:,} bytes '
              f'(target {SITE_PCK_TARGET:,}); {len(verified)} files each <= {SITE_FILE_CAP:,} bytes')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dist', type=Path)
    parser.add_argument('--bootstrap-only', action='store_true', help='update startup HTML, approved splash and Milo run atlas only')
    parser.add_argument('--site-release', action='store_true', help='verify actual Site upload cap and 24 MB PCK headroom before/after packaging')
    args = parser.parse_args()
    package(args.dist, bootstrap_only=args.bootstrap_only, site_release=args.site_release)
