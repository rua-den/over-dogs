# Selective native lossless-only compression feasibility: PASS, not a release

Date 28 Dec 2026; exact live patch022 source e88601fee7280733c788f0d44a5273981f47643e (game tree 111d6aa2f738f3935736fa77731d22ddf19bed56). Baseline public PCK SHA256 843824f96964a6974b15c276ddaa5c76fd724dd2c2a0d74f2af0fb06c562c6a2, 23,663,112 bytes. Engine pinned 4.8 official hash in receipt.

## Result
Two independent **fresh all-source verified roots**, initial cache-free method2 import, succeeded using the documented native EditorFileSystem.reimport_files API with explicitly sorted 278 already-lossless mode0 source paths. Transient EditorPlugin waits for idle scan, changes method to 6 in memory, synchronously reimports, restores method2 without save, exits. Outer script restores original project bytes, removes transient addon, and a **normal stock official Web Playtest --export-pack** reopens and exports. No patched PCK, importer metadata, image pixels, source sizes, project runtime configs or excluded resources. No reuse of a previous imported cache.

| Check | Run1 | Run2 |
| --- | ---: | ---: |
| Official PCK output bytes | 23,103,768 | 23,103,768 |
| Measured saving vs live022 | 559,344 | 559,344 |
| Valid MD5 records | 791 | 791 |
| Stable cross-build payloads exact | 789 | 789 |
| Semantic UIDs exact | 378 | 378 |
| All tracked source blobs exact | 1087 | 1087 |
| Encoded lossless payloads changed | 207 | 207 |
| 19 lossy encoded bytes exact | 19/19 | 19/19 |
| Actual pinned native load + all decoded mip bytes/format/size exact | 297/297 | 297/297 |
| Native boot from exact pack, 60 iterations | exit0 | exit0 |
| Selective API time, measured | 121.523s | 70.055s |

Full process timings in run receipts (no hardware/device extrapolation). Output pack SHA differs only due pre-existing generated scene node ID and UID-cache order; all 789 stable payloads exactly reproduce. Reopening original config and stock export did not modify selectively compressed cache. Both lossy and lossless baseline cache bytes match the actual public pack, and all changed CTEX source/import metadata unchanged. 71 lossless CTEX remained unchanged. No failed native texture loads; every load returned width/height, mip count, native pixel format, byte count, SHA of all mip bytes.

**Capacity credited: zero** pending separate candidate branch, real official CI build recipe, independent QA, actual WebGL2 gameplay/transfer/native exact pack and matched cold-start performance verification. This is feasibility against exact live022, not against later patch023 or a release. Global method6 remains HOLD because 19 lossy images drifted. No product/release changes here.

## Reproduction
Use a fully materialized authorized Git checkout and actual official pinned engine; never use existing project cache or custom PCK repacking. Copy this folder to a private workspace. Extract harness.tar.gz to obtain harness/ and decoder/; the run1.tar.gz and run2.tar.gz files are historical raw evidence only, so inspect them in a separate directory and do not extract them into a fresh rerun work area. MANIFEST.json hashes each original archived file after extraction. Baseline PCK is exact trusted prior official patch022 artifact. Run:

```bash
bash harness/prepare.sh /path/to/complete/authorized/checkout
bash harness/run.sh 1
bash harness/run.sh 2
python harness/verify.py /path/to/exact/p022/index.pck 1 2
bash harness/decode.sh 1 2
```

Run1 and run2 were prepared by copying **only** tracked files from exact local checkout and verifying every Git blob SHA against the exact tree (1087/1087). Supplied prepare script instead uses ordinary git archive from a complete repo and same source manifest. Disabling the temporary plugin is required before export; no editor cache file copy/manipulation. Source/UID preservation is verified rather than presumed. Scripts use only explicit pinned resource list, stock editor API, native official CLI and read-only validation. PCK decoder only reads extracted payloads; it does not generate/repack any PCK. No player saves used. If any source, ID, cache, mip, stable payload, or lossy encoded byte drifts, HOLD.

Native pack boot independently invoked pinned `godot --headless --main-pack candidate.pck --quit-after 60` in separate fresh XDG dirs for both. Run2 forced quit reports 4 ObjectDB instances / 2 resources still in use at exit (exit0), reproduced identically in two exact public022 forced-quit controls; run1 did not report them. This is not a clean shutdown claim. No visual, Web/device-performance or mobile compatibility claim. Actual browser CI and release branch must establish these before capacity is budgeted for more art. The measured savings are 559,344 bytes, not the unsafe global-method6 1,272,352 bytes. No fallback to global method6 or binary patch.

## Pinned references
- Godot source commit 6b1d9928d: modules/webp/webp_common.cpp, editor/import/resource_importer_texture.cpp.
- Official EditorFileSystem synchronous reimport_files(PackedStringArray): https://docs.godotengine.org/en/stable/classes/class_editorfilesystem.html.

Raw native decode, encoded cache maps, import/export logs and exact process timings are archived compressed; each archive is hashed in MANIFEST.json. 
