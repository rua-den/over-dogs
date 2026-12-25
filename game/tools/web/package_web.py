"""Package a fresh Godot 4.8 export, or update only a previously packaged shell."""
import argparse
import gzip
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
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

def package(dist, *, bootstrap_only=False):
    page, loader, wasm, packed = (dist / n for n in ('index.html','index.js','index.wasm','engine.bin'))
    old = page.read_text(encoding='utf-8')
    html = startup_shell(old)
    js = loader.read_text(encoding='utf-8')
    if bootstrap_only:
        if wasm.exists() or not packed.is_file() or js.count(PACKED_LOADER) != 1:
            raise ValueError('--bootstrap-only requires an existing OverDogs packaged export')
    else:
        patched_js = once(js, LOADER_ANCHOR, PACKED_LOADER)
        compressed = gzip.compress(wasm.read_bytes(), compresslevel=6, mtime=0)
        packed.write_bytes(compressed)
        loader.write_text(patched_js, encoding='utf-8')
    if html != old:
        page.write_text(html, encoding='utf-8')
    if not bootstrap_only:
        wasm.unlink()

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dist', type=Path)
    parser.add_argument('--bootstrap-only', action='store_true', help='update index.html only')
    args = parser.parse_args()
    package(args.dist, bootstrap_only=args.bootstrap_only)
