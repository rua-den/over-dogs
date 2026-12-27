# C14 package headroom: one lossless encoder setting

Starting from patch019 main `5e94bcd`, the **only product change** in isolated commit `7640ea0b` is a tracked `game/project.godot` setting: `rendering/textures/webp_compression/lossless_compression_factor=95.0`, from the native default 25. Encoder method remains the native default 2. No source artwork, texture settings, mipmaps, resolution, alpha, existing lossy files, game logic, hosting, limits, save, economy or renderer were changed. This changes *editor import encoding effort*, not runtime texture decoding or lossy quality. CI/deployment must import cleanly; an existing editor import cache is **not** proof.

## Actual results; not a release

Godot 4.8 stable official 6b1d9928d, binary SHA256 `282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a`; Linux, separate clean XDG data/cache/config and import dirs. Untouched default-settings clean `--export-pack 'Web Playtest'` matched the exact byte length of previous official release, 23,729,652. Two independent factor-95 clean native Web preset packs both measured **23,404,340**: 325,312 bytes saved; 595,660 spare under 24,000,000. Their file SHA need not match because of Godot's generated single root node ID and UID ordering. We also compared against the exact old public PCK `58771325ae3656090b6eeb78e5291407f472cbbcb43b687e23a1540d1c500443` from the official patch019 release archive.

- [Public PCK vs isolated candidate](public-factor95.json): 783 exact paths, every entry's stored digest verified, 18 existing lossy textures **byte-identical**, 275 changed lossless CTEX and their 903 decoded levels exactly equal (every native-format channel including transparent RGB), all same GS header/mip count. No fallback/resampling. All other entries including scripts/data exact except narrow allowlist: typed project setting +1, same full UID/path pairs, identical pinned Main scene except generated node ID. [Independent import pair](clean-factor95.json).
- Actual native ResourceLoader on **packaged PCKs**, not source: 295 texture paths both times. For *every* path, width, height, native format, mip count, full decoded `Image.get_data()` SHA-256 matched. Sorted ledger SHA-256 `5a1a2a344affc1cbb5319efcbb9bbb9e446e5146adfb584fdacd619a02b4cba7` on both. No Godot script or resource errors in these probes.
- Broader trial method 6 + factor 95 saved 1,582,688 bytes, but **rejected**: 18 lossy assets differed. Kept existing explicit mipmaps used in real UI (including Home/Intro/Photo) and did not strip hidden colors. This larger figure is not the saving being integrated.
- Separate combined **pre-art** trial `b77bc06e6e49c9094cf3b61fea7fd00cdd647de4`, game tree `8b72e82a6c6dd7d99e23ab0295a160216ef52eb8`, clean native `--export-pack 'Web Playtest'`: **23,418,112 B**; SHA-256 `63d07b9edf6098fd62c730dab27281a6b670b2b60b03081883f1b64d344e9def`; under the agreed pre-art gate by 191,888 B. This is a content budget, not a claim about the final chapter export.
- `verify.py` requires Pillow with WebP decoding and refuses unexpected assets, extra mip data, source-script changes, altered UID bindings and even changed hidden RGB. `python -m unittest discover -s docs/qa/c14-headroom -p 'test_*.py'`: 7/7. A separate check can re-run the native ledger on a real shipped pack.
- No C14 merge/deploy signoff here. Full release/debug browser play and final post-art package size are separate gates; physical Android not tested by this change.

Reproduce in fresh independent directories containing the exact respective game tree, with clean XDG directories:

```sh
godot --headless --path game --editor --import
godot --headless --path game --export-pack 'Web Playtest' /absolute/path/index.pck
python docs/qa/c14-headroom/verify.py patch019-release.pck factor95-isolated.pck --public
godot --headless --main-pack /absolute/path/index.pck -s /absolute/path/native_texture_ledger.gd
```

### Official full release and final-RC guard

Subsequent real `godot --export-release 'Web Playtest' .../index.html` with pinned official release template `db4f4b1b66353f7e33e0f190dc2e608e50970a1995e8ad9628e8d2852e57105a` produced the identical local PCKs for both isolated factor95 (`c35a30a0…`) and combined pre-art `b77bc06` (`63d07b9e…`); both actual raw WASM SHA-256 `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0`. No engine or PCK postprocessing. See [combined no-art release audit](pre-art-official.json) and [GitHub PR evidence](https://github.com/rua-den/over-dogs/pull/73#issuecomment-8122437640).

For the final gameplay candidate, `verify_final_art.py` audits **only** old CTEX + byte-identical remaps, explicit reviewed new CTEX bytes and soft budget. Give it the exact patch019 release PCK. For each *actually approved* new texture, pass `--approve-new '.godot/imported/name-hash.ctex=EXPECTED_SHA256'` from independent Art review. Any additional, missing, misbound, modified lossy or visually changed old asset fails; no list inferred from the candidate. Default ceiling 23,750,000 (250,000 bytes spare). A successful run does **not** qualify unrelated gameplay, startup, saves, routes or browser checks.
