# C15 M87 Dev pilot evidence (private fixture only)

**Technical scoped Dev PASS; original proposed level at 400‰ balance HOLD.**
This is not a release, merge approval, new campaign row, new reward, or tuning change.

- Product base: c78c7012ed6cee31f6441ba8b60b96e164f6c597 (docs-only C15 plan now on main; live patch021 game tree 50cf1d6b256e1830807223a966d109b51a562b1c).
- Exact frozen private pilot: 0715b74ecc688aabeca61ea3cce7dca9ac8699ec. Whole repo tree 47d19f7bd828316684a30948a3e36c67df9f50a7, game subtree d6c59824737805dd32c88801d50ece94f644477b.
- Engine: genuine Godot 4.8.stable.official.6b1d9928d, SHA256 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a.
- 44/44 focused private fixture; 871/871 checks across 9 scoped original scripts, total 915/915. Full-suite, genuine Web, new UI and independent release gates are not claimed by these developer receipts.
- Native export-pack measured 23,644,020 bytes vs live021 exact 23,636,436 (+7,584); reserve 355,980 under 24,000,000. Strict MD5 records, unchanged 789 paths and 377 old UID pairs. Only four scoped compiled scripts differ, plus existing generated main node ID and UID ordering; no art, data, save code, version, or delivery.
- Detached GameData.validate() with a deep-copied CH15/M87 returns no errors; actual global registry remains byte-equivalent, exactly 86 stages. The live campaign and saves were never edited.

## Native matrix

The exact approved handoff's M87 row (rat at 7, beetle 10, toad 14, bat 2; three blocked crates 20/24/27, retain two) was compiled through real Progression and DogBattle, with exact 5855 effective multiplier (=400‰ tune). No new stage added to the campaign. Three synthetic prior frontier save fixtures already in the main docs-only plan were copied through SaveStore before use. Their source JSON/checksums were previously validated, not real user saves. All sampled formations came from the real 12 available ally cells with unique ordered arrangements; no boosted stats, and no saves changed.

Each profile: 300 unique full five-dog arrangements +100 unique four-dog prefix arrangements. 1200 total. All 1200 wins; 1198 intact=3, only two legal wins with one stolen supply crate; no autosettlement. Separately, actual C15 synthetic rule tests prove one real raider can take two different crates by separate earned warning→steal sequences and force correct loss. The original M87 geometry's near-zero objective salience is a **HOLD**, despite the core rules working.

## Multiplier sensitivity (diagnostic only, NOT a proposed implementation/tuning decision)

Same original layout, same three actual prior-profile builds, 100 matched original five-dog formations per profile; sample only 400/500/600/700/800/900/1000/1100/1200‰. Total 2,700 actual native DogBattle runs. No change to authored row, actor stats, art, or game implementation. At 600‰ wins 97/98/99%; only three single-thefts across 300. At 700‰ wins 74/84/54%, defeats mostly all allies knocked out, merely three genuine two-theft losses. Higher general strength alone undermines tactical objective salience by replacing crate-risk with brute-force KO pressure. Geometry/role placement investigation is preferable; OC/Advisor own any later approved authored revision.

## Files and reproduction

The two JSONL receipts are full unabridged original native outputs losslessly compressed with deterministic gzip; decompress to recover exact original bytes and verify the original hashes in MANIFEST.json. All original raw rows are preserved (1200 and 2700 respectively). Engine logs and ten test outputs have unchanged bytes. Scripts' local working path constants alone were adapted for portability; MANIFEST.json records original executed-script SHA256 and archived-script SHA256. The dry-pack receipt likewise only relocates its output path.

Use a separate checkout of the exact frozen product candidate and this QA-only evidence branch. Enter the candidate's `game/` directory, make `/tmp/c15-dev-evidence`, and run pinned Godot with fresh external XDG_DATA_HOME/XDG_CONFIG_HOME/XDG_CACHE_HOME:
```sh
godot --headless --path . --import
godot --headless --path . --script /path/to/qa-checkout/docs/qa/c15-dev-pilot-evidence/detached.gd
godot --headless --path . --script /path/to/qa-checkout/docs/qa/c15-dev-pilot-evidence/dev-matrix.gd
godot --headless --path . --script /path/to/qa-checkout/docs/qa/c15-dev-pilot-evidence/dev-sweep.gd
godot --headless --path . --export-pack "Web Playtest" /tmp/c15-dev-evidence/pilot.pck
```
Run each original focused test file listed in the test logs with `godot --headless --path . --script res://tests/test_NAME.gd`. For exact published PCK differential, compare to previously certified live patch021 artifact 18021211670, run 52223150264, PCK SHA256 ad001b40a92f778d2576c39600274c02f9bdf04e803c303ef81b8db5175e5172.
