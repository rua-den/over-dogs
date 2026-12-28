# Independent Advisor — GO for exact formation board candidate

Reviewed HEAD `86fb47a21ae67ddc8419bd21de39d2c918aec15d`; root tree `c370dd1e7da27ee2e1d542a67e9eb9e1614ae4c5`; game tree `b278ec2eb9f2d06cda430abd9a04b72a1a73b01d`. Final revision after earlier semantic check 52c967a fixes only tall sprite fit. Product diff against e0672f51 has exactly 8 files, no simulator, economy, stage, save schema, art or UID additions. Local source root matches; final official Godot4.8.stable.official.6b1d9928d primary PCK verified and loaded directly for all native tests reported below, not rebuilt or approximated.

## Exact artifact and capacity

* Official deploy artifact ID 18040815271, ZIP34,067,599B SHA256 `7d40c89159818186ad45273b2ad3d84645aad3b395cfce9a01ed44301b292d5d`.
* PCK `b8a8fc74fd02e63d0b41f2812ef4ea485e39df30bd728fdd01fc4bc6d8e96936`, 23,232,052B (+7,888B vs live026), 767,948B soft headroom / 517,948B beyond protected250k reserve.
* Independent PCK parser checks all 795 path/size/MD5 records for base and candidate. Identical membership and UID cache (380 IDs); all 298 encoded CTEX bytes identical (hence all lossy resources unchanged). Only 5 compiled GDScripts and versioned project settings changed, plus four bytes (offset685–688) in generated 861-byte main.scn. Source main.tscn untouched. Independent comparison of official repeat and debug archives finds exactly those same generated-scene offsets differ, while all other 794 payloads byte-identical.
* No engine performance claim; physical Android NOT_RUN. Host Web QA and actual native visual design are separate lanes.

## Actual native regression results (official PCK)

* 364 actual MainScene setup/editor/cancel traversals (4 synthetic home presets ×91 campaign stages), 10,563/10,563 assertions, full observations exactly equal old live026. All 360 unobstructed cases preserved; 4 M87–90 crate conflicts resolve by unchanged baseline rule and stage editor discloses the adjusted arrangement. It does not guarantee unchanged Home positions on maps with blocks. Setup-only editing never writes. Editor shows actual ordered positions and blocked tiles; cancellation retains same paused setup.
* 127/127 transaction checks: real blocked SaveStore, concurrent separate writer, future version refusal; keep both committed fields/draft/no success event/revision/disk mutation; one durable retry only. Validate malformed types/counts/IDs, M1 guest and intentionally synthetic partial M5 loaned-Mây fixture, C13 one-owner/four reserves and C14/M91 transient layout, M87–90 explicit fallback save.
* 31/31 actual Tower/weekly/practice UI navigation guards: editor inaccessible in those side encounters, legal local moves and Back leave campaign data, revision and disk unchanged.
* 182 old campaign deterministic trace rows across all91 stages (15,953 ticks /10,997 events) byte-identical. 204 Tower-weekly trace rows (10,075 ticks/7,306 events), 1,126/1,126 side assertions and all six side save files byte-identical. Row and save digests recorded in parity.json. Fixtures isolated from owner save; synthetic automated layout choices are not a claim of human play.
* Expected Can't open file warning was deliberately triggered by refusal test. No failing assertions, unexpected errors or skipped traces.

**Verdict:** GO from Advisor for exact source and verified official primary PCK. Independent Design and QA returned their own GO/PASS for same source. Merge/publish is OC decision following remaining CI and deployment verification. Source/branch not edited by Advisor; evidence-only branch. Public live deployment not tested in this run, physical Android NOT_RUN.
