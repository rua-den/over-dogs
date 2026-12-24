"""After Godot Web Playtest export, pack the engine below the static host's asset limit."""
import gzip
import sys
from pathlib import Path

dist = Path(sys.argv[1])
wasm = dist / 'index.wasm'
(dist / 'engine.bin').write_bytes(gzip.compress(wasm.read_bytes(), compresslevel=6, mtime=0))
loader = dist / 'index.js'
js = loader.read_text()
target = 'return fetch(file).then(function (response) {'
assert js.count(target) == 1, 'Check the Godot loader after upgrading'
js = js.replace(target, """const resource = file.endsWith('.wasm')
            ? fetch('engine.bin').then(response => {
                if (!response.ok) throw Error('Không tải được engine. Hãy tải lại trang.');
                const stream = response.body.pipeThrough(new DecompressionStream('gzip'));
                return new Response(stream, {headers: {'Content-Type': 'application/wasm'}});
            }) : fetch(file);
        return resource.then(function (response) {""")
loader.write_text(js)
page = dist / 'index.html'
html = page.read_text().replace('lang="en"', 'lang="vi"').replace('#242424', '#173229')
html = html.replace('</style>', """
#status-splash {max-width:34vw;max-height:26vh;bottom:18%;border-radius:22%}
#status-progress {bottom:29%;max-width:300px;accent-color:#ffc94d}
#status:has(#status-progress[style*="block"])::after {content:"OverDogs · Đang vào sân…";position:absolute;bottom:34%;font:bold 18px system-ui;color:#fff6df}
</style>""")
html = html.replace("displayFailureNotice(missingMsg + missing.join('\\n'));",
    """displayFailureNotice(missing.some(item => item.includes('WebGL2'))
        ? 'Thiết bị chưa bật WebGL2. Hãy mở link bằng Chrome hoặc Safari mới nhất và bật tăng tốc đồ họa.'
        : missingMsg + missing.join('\\n'));""")
page.write_text(html)
wasm.unlink()
