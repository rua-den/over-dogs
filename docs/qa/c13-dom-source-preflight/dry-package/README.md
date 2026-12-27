# C13 combined dry PCK differential — provisional local build

2026-12-27 14:30 ICT. NOT A PUBLIC RELEASE. No package bytes modified.
Candidate [55ef2a70ddb06ea18070cdd0c485fe805475099b](https://github.com/rua-den/over-dogs/commit/55ef2a70ddb06ea18070cdd0c485fe805475099b) before later gameplay/UI fixes, final chapter terrain, and final version bump. The QA lane independently exported genuine pinned Godot 4.8. This Design-lane read-only differential used that actual locally generated Godot Web PCK and the original shipped patch018 PCK. The companion hosted [official release and debug run](https://github.com/rua-den/over-dogs/actions/runs/52075066366) passed its export and 24MB gate but its retained bytes were not yet available at this checkpoint. This is **not yet hosted-artifact acceptance**.

| Measure | Shipped patch018 | Combined development dry |
|---|---:|---:|
| PCK | 23,304,376 | 23,601,504 |
| Entries MD5 PASS | 772 | 781 |
| Complete UID map | 369 | 373 |
| Old payloads unchanged | — | 744 |
| Old payloads changed | — | 28 |
| Added payloads / removed | — | 9 / 0 |

Net +297,128 actual bytes incl +794 directory/padding overhead. Exactly three dog CTEXs: 3,264 portrait +67,008 idle +202,340 Run =272,612. Dog + its three .imports and exact data clock =277,621. Compiled scripts +16,439; campaign/dogs/economy data +2,044; metadata +230. Original all old UIDs and paths preserved; exact four new UID mappings, three CTEX remaps, new GDC remap; four actual JSON payloads match committed raw Git blobs. Existing scene changed only one exactly typed/generated positive root-ID field; source scene unchanged, project binary unchanged. 744 unchanged old payloads. All previous textures unchanged. No new terrain for dry build.

Official local Godot 4.8 binary SHA256 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a; both local and actual live decompressed engine WASM SHA256 ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0. Independent read-only scripts [check.py](check.py), [scope55ef.py](scope55ef.py), exact current [JSON receipt](local-55ef-receipt.json), [strict remap/scope log](local-55ef-scope.log).

## Terrain budget gate (provisional pending hosted bytes)

* 398,496B before 24,000,000B Site PCK target; 148,496B before preferred 250KB reserve. Aim <=135KB actual single new CTEX to retain ~13.5KB for later fixes/UI/remap/UID/padding/version. 
* If authentic high-quality one import instead measures 150–200KB, owner accepted <=600KB net combined only with actual quality and proof: remaining dry budget 302,872B to that net, approximately 197–247KB final spare at150–200KB before minor additional source costs. These are arithmetic limits, not a pre-measured generated art cost. 
* Preserve quality; no broad recompression/old-art edits, split PCK, handcrafted Web renderer or fake screenshot. Actual final imported texture (including mips), remap, package overhead and Web export measured separately. Archive original raw generated art outside game and keep WIP provenance, exactly one authorized source pilot, no duplicate map+board image. Current design does not generate art and release is HOLD until all gates.

## C13 "Bưu trạm đường về" single terrain brief

One square 1254²+ quiet hand-painted 2D Vietnamese village mail relay station; shallow top-down near orthographic, original Godot illustrated environment visual family (Giếng Cổ / Đô thị references). Red-tile eave, muted teal timber pigeonhole cabinet with 3–4 pale envelopes inset and muted copper unlit wall lantern in top/upper-right 18–22% only; tiny pale stone/wall peripheral edge upper-left. Broad matte gray-tan compacted earth middle/lower ~77%, medium value, soft low contrast texture, lower orange saturation than temporary board, light enough to read dark rat/crow. No stage markers, loose satchel, characters, dogs, grid/roads/text/numbers/arrows/symbols, standalone glowing lamps, bright hotspots, harsh shadows, clutter. Objective cues must be actual runtime UI.

Single preserved raw master outside game; one opaque 640² derived WebP mapped to a shared Map/Board native texture; Godot 0.98–1.0 approved mipmapped quality if actual frame acceptable. Board center/top crop vs Map centered cover with actual parallax to both scroll ends, test M79/M82 and both sizes/locale. Chapter13 neutral tint and no misleading generic air particles. HOLD if measured final art/UI obscures board or fails retention budgets; no art claim before actual native screenshots. Owner authorization C13 + Đốm only; C14/gacha/other roster absent.
