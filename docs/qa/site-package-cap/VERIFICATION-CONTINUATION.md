# Patch010 · verified Site packaging continuation

**Scope:** documentation, historical evidence, and reusable verification tooling
only. No game source, texture, engine, PCK binary, loader, save, or gameplay change.
The merged candidate was `fe012e94ae6251d4c25490341a3f36c9b305a197`, with reviewed
base `5754f6c83a64a5a2abee311cbb767ed123f9b1e3`. The native Web release was
verified without re-exporting or repacking the artifact after the original
strict verification stopped. The exact source-tree receipt SHA256 is
`af29b4603c41f2695922c46909cb06aea6c23a92fe66d4d33484dc34eea7960a`.

## Actual evidence

- Candidate `index.pck`: **23,881,088 bytes**, SHA256
  `8528cb7d14c3dd637805a1763840dfbc0c5d718065e7ee13816cbfaf759fa86c`.
- Previous patch009 PCK: 28,154,208 bytes, SHA256
  `f51fa62b82dd3b7bc5b415949a77270529f66e71f30f3e7ffa682536d9882b62`.
- Both packs contain exactly 765 same-named verified MD5 resources; 748 payloads
  are identical. The 17 differences are precisely 15 individually reviewed
  native compressed terrain ctex resources, the version-only `project.binary`,
  and one proven auto-generated scene-root ID. There are no changed script,
  remap, save, rule or other resource payloads.
- All 1032 candidate tracked game file hashes were reverified after export.
  Exact original imported WebP image bytes, dimensions/opacity, mipmaps and
  all import metadata except the approved mode/quality pair were preserved.
- 18/18 package unit tests and three shell cases passed during native export.
  Node validates the gzip-decoded, exact official 4.8 WASM (32,012,415 bytes).
  All 10 actual package files are within Site upload capacity and were byte
  unchanged by the follow-up.
- The original [strict exporter](export-site-patch010.py), Git blob
  `7dcbefa24bdbdaa73070a6e7beeaa4367805e534`, remains unchanged as historical
  evidence: it correctly refused the extra `main.scn` diff before its meaning
  was established. Preserve the original [failure log](history/initial-strict-export-failure.log),
  SHA256 `0ff3bee4c39dc1de4ffe852deaba5e970d91e33c039a79afdf453df479d4145c`.
  The [exact continuation](history/verify-site-patch010.py) SHA256
  `9e1faa359979e57f9b29cc03e07d82b1187b506fc318e8d63a4df2d3055abdff` ran
  read-only, producing the [receipt](history/release-verification.json),
  [resource diff](history/pck-resource-differential.json),
  [metadata proof](history/scene-metadata.json),
  [package hashes](history/packaged.sha256),
  [WASM proof](history/wasm-validate.log) and [log](history/verification-run.log).
  Its browser test and deployment statuses remain as recorded at that time;
  packaging verification alone is not a claim of live publication.

## Why one exact scene field may differ

Official engine revision **6b1d9928daae3867beddb1110a99468b4b09cf34**.
The scene export path [loads and repacks](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/editor/export/editor_export_platform.cpp#L993-L1019)
the source scene. Text loading uses an [unassigned unique ID](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/scene/resources/resource_format_text.cpp#L185-L205)
if none was authored. Scene packing [generates a positive 31-bit ID](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/scene/resources/packed_scene.cpp#L1099-L1123)
and stores it [separately](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/scene/resources/packed_scene.cpp#L1781-L1782)
as `node_ids`. The ID generator uses [random bytes](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/core/io/resource_uid.cpp#L104-L116).
The binary resource reader [decodes the counted PackedInt32Array](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/core/io/resource_format_binary.cpp#L479-L487).

In this **specific original** `ui/main.tscn` there is only one Control root
`Main` and no authored unique_id, child, connection or ID path. Source SHA256
`5e989f26f613c948cfaf4024e25779f3fcc6df01b89b6d33f4f70d59333a4b95`, unchanged
compiled script SHA256
`254fdc640c336150ee62b2dca02c59b15ae53c6315ebf5858687679c96501ff6`.
Independently, QA loaded the two actual 861-byte exported .scn resources
through pinned native Godot ResourceLoader and verified identical names,
node data, seven property values, script and every other scene state field.
[Real native probe](history/actual_scene_probe.gd),
[actual output](history/probe.log). The two byte-exact extracted fixtures and
source/remaps are in [fixtures](fixtures/).

The only differing bytes are 685–688 inclusive (zero-based), the sole
positive signed 31-bit integer in the counted `node_ids` array:
1369416945 → 193529588. All other scene bytes match. No PCK was normalized
or altered. This is not permission to ignore `.scn` changes.

## Gate for future packaging-only exports

1. Code owner and independent QA freeze a candidate exact Git tree. Verify
   all tracked source blobs, unchanged raw terrain bytes, and only explicitly
   approved texture metadata edits. Use official pinned Godot and template.
2. Use the true Godot Web Release export and **mandatory**
   `python3 game/tools/web/package_web.py <web-dist> --site-release`.
   Actual PCK payload ≤24,000,000 bytes; every upload file ≤26,214,400 bytes.
   Fail closed before publishing. Do not split PCK or modify the Godot loader.
3. Keep all original raw export/package hashes and logs. Run the existing
   packaging tests, shell checks and official WASM binary verification. For
   source-only release work, compare resource payloads with exact prior PCK.
4. Use [scene_id_guard.py](scene_id_guard.py) for this one already proven
   scene case. The helper verifies every resource MD5 and exact resource key
   set in both packs. It requires version-only project binary change, each
   explicitly approved .ctex change, and all other payloads identical.
   If the precise root-ID exception is invoked, it also verifies exact source,
   exact scene/remap path, exact script/remap, one node, no connections/paths,
   count-one typed positive ID, and the known 861-byte masked comparison hash.
   It compares outside-ID byte slices and does not write either pack.
   Any future source, script, path, engine serialization, node-count, ID
   placement or other payload change **fails** and requires a fresh review.
5. Retain independent QA and visual/physical/device gates; size reduction is
   not a substitute for gameplay checks. Publish only the verified bytes.

Reusable Python API:
`verify_packaging_pck(prior_pck_bytes, candidate_pck_bytes, approved_ctex=[...], prior_main_source=prior_tscn_bytes, candidate_main_source=candidate_tscn_bytes, old_version="...", new_version="...")`.
For CLI arguments run `python3 docs/qa/site-package-cap/scene_id_guard.py --help`.
Pass each `--approved-ctex` from the independently reviewed source metadata
allowlist, never from unreviewed output differences. The helper enforces
PCK target even before the full Site per-file guard; full Site validation is
still mandatory.

Unit test:
`PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s docs/qa/site-package-cap -p 'test_scene_id_guard.py' -v`.

[11/11 lightweight unit tests PASS](history/scene-guard-unit-tests.log),
including genuine scene fixture pair; negative byte, source, remap, script,
extra node/connection/path, multiple fields, bad type/count, zero/negative/
out-of-range ID, extra resource and non-version project change cases. The
small synthetic PCK unit sample is only a test fixture; the actual 765-resource
PCK pair was separately rechecked using the reusable guard, [PASS log](history/reusable-guard-actual-pck.log).
