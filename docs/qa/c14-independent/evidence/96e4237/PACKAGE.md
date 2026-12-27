# Exact patch020 release-package audit

Product `96e42376b2962c72dc02e5a67c32337710fd8787`; product tree `e13c38baccbd9874339d31a3dd1dc66e1dd45aeb`; game tree `9542ff51d3a96f4a5e18e7d8c44a9d62aa92c7af`. [Official export job](https://github.com/rua-den/over-dogs/actions/runs/52122442474). This audit concerns bytes, not a declaration of public deployment.

| Object | Bytes | SHA-256 |
| --- | ---: | --- |
| [Official release ZIP](https://github.com/rua-den/over-dogs/actions/runs/52122442474/artifacts/17981156882) | 34,373,359 | `2c0608c43a1ae2e630ea5bb02334d9e17f7fe45b7c20779cf705c8a2d9f4a5c6` |
| Release index.pck | 23,537,812 | `87aea44a5ef38920d556866e7e0755a3cdbd354978c95cc8fa51ef1389acb7f4` |
| Official debug index.pck | 23,537,812 | `d74e8d95df7b60edf05bb0a03cd41648f0c1fe20592a2773a44f500605d11c7c` |
| engine.bin (gzip) | 9,564,619 | `c69e90b67795bbefcc0346fcf9542fc9182c793ec6c07d0a34333bc53068d486` |
| Real release engine, inflated WASM | 32,012,415 | `ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0` |
| index.html | 12,580 | `8d2cd3b828d83633b9cc8cf2b32f24c695332247fb555064cf8117efe2abccda` |
| index.js | 283,224 | `f33cfbaba74a92b9948978f26cbc5ab1cdf3630704d735c3d68c196086f5319e` |

ZIP passed CRC test on actual artifact. Other archive entries: index.png, index.icon.png, index.apple-touch-icon.png, index.audio.position.worklet.js, index.audio.worklet.js, milo-run.png. All ten files are at archive root; largest is the PCK. 462,188 B remains under 24,000,000 B; no individual upload exceeds 25 MiB. Official debug not intended for publishing. Previous shipped ZIP/PCK was our baseline, not a fresh reconstruction.

- Actual PCK directory + files inspected. All 295 previous CTEX remain; 20 identical byte-for-byte. Compared all 903 mip levels for the other 275 changed encodings, including 52-byte CTEX header, decoded sizes and all 59,522,165 RGBA pixels: zero mismatches. Repro [compare routine](../../compare-old-ctex.py); decoded ledger SHA `048a2a9417d407bc5d68f02918f8be0ad1b27c7383ce9c2803de7fcf59a3b74a`.
- One new real garden CTEX, 116,918 B, 640×640 with 10 mip levels. New background is intentionally imported at Godot lossy quality 0.99 (source-vs-level0 mean absolute RGB channel difference 0.953/255); unlike retained assets, new source art is **not claimed pixel-identical** to its import.
- M1–82 stage records and first 13 chapter records retain exact parsed JSON values. Verified old data files dogs/foes/gear/economy/stages and old asset source blobs have no changes. New 14th chapter uses `ground-vuon-den.webp`, `art_temporary=false`. No extra playable dog after #13.
- Existing 129 native regression filenames all retained. Reviewed edits to old tests: five update explicit old end-of-catalog assertions from 82 to 86, preserving old milestones; one roster test adds legal C14 board formations when its loop reaches the three new two-station encounters. Old stage formations and actual result claims are still covered.
