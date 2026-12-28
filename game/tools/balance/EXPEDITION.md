# Viễn chinh vô tận — rule v1 balance protocol

Pure stage generation is in meta/expedition.gd and data/expedition.json. This is
not a second combat engine; every sampled battle below uses DogBattle. The
namespace is expedition:1:<seed>:<wave>. The seed is explicit (default 20261228);
ordinary calls support 1..2147483646 and waves 1..1000000. Retry is deterministic.
The stage has no inherited campaign terrain, blocked cells, or ending.
Only existing registered foe rows and the visual arena IDs 3, 12, 79 are used.

Tutorial stages use 3/4/4 foes; W6–11 use 5 and W12 onward use 6. Every fifth
wave includes exactly one existing generic boss. Composition-based approximate
threat normalisation preserves authored enemy base stats, speed and attack
patterns. Pressure grows by 320,000 per wave after W3, capped at budget 13,500,000 (boss premium
10%) and per-foe scale 1,600..16,000 per mille. This is not a proof that every
layout has identical difficulty. First-clear-only reward quote: 450 +20*min(w,25)
rice, +3 stone; a boss adds +250/+2. Settlement belongs to the save/Player authority.

## Reproduce

Use Godot 4.8, exact earned M90 fixture directories 0,1,2 from previous
independent C16 native artifact 18041837007 (baseline main 9a173848); each
directory contains save.json. SHA256 respectively:
- 0: 75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4
- 1: 2de7923b01e21e5cb469b9c621106db4defe7d0e6182de1d5788e2a10164e2e5
- 2: 91331f66a987ad1e613defd42e6c6a551c35865d26e9a4fdb832e9519764f1bd

From repository root:

    godot --headless --path game --import
    godot --headless --path game --script res://tests/test_expedition_generator.gd
    godot --headless --path game --script res://tools/balance/expedition.gd -- <fixture0-dir> <fixture1-dir> <fixture2-dir>
    godot --headless --path game --script res://tools/balance/expedition.gd -- --plateau-sweep <fixture0-dir> <fixture1-dir> <fixture2-dir>
    godot --headless --path game --script res://tools/balance/expedition_wallet.gd -- <fixture0-dir> <fixture1-dir> <fixture2-dir>

The structural test locks representative canonical seed stages by SHA256. All
4,008 generated stages are checked structurally and through DogBattle.check.
The 44 paired actual runs compare event-recording on/off at terminal state.
The ordinary balance probe uses 37 checkpoints and four placements for each of
three real Lv26/27 teams and three explicitly synthetic upgrade levels. The
plateau sweep uses four seeds, 154 waves and four placements (7,392 bouts).
Synthetic high builds raise levels to60, stars5, currently equipped gear to
tier3 and shared slots to20; no claim that those resources have been earned.

The wallet probe starts with each actual 24,100 rice/160 stone M90 snapshot,
tries four legal formations, spends via existing Player.level_up/star_up/slot_up
only when stuck, and credits the exact quote once after each real win. It is an
in-memory balance probe, not a substitute for testing the production receipt
or persistence code. No saved fixtures are written. First walls 21/26/23 with four distinct formations;
actual earned-only wallet extends clear through 29/34/28 respectively. Standalone
Expedition does NOT self-fund maximum progression for these teams; after that
limit, existing campaign replay is available. On each terminal build the probe
independently won actual M69 and got +444 rice/+3 stone through Player.replay_reward
(existing cap10/day). This fallback is outside Expedition reward settlement.

The final plateau sweep used four distinct formations and produced 7,392 wins and zero losses, no tested
seed/wave/build had zero winning placement, and all 1,848 default-seed bouts won.
The earlier 17.6m/440k pre-release profile was rejected for its substantial
farm cost; only the 13.5m/320k table is final. In the final checkpoint sample,
earned Lv26/27 teams win all twelve attempts through W18; Lv35-only builds
win W1–25 in all twelve and 9/12 at W26; Lv45-only still show losses at
plateau. Max upgrades are intentionally sustainable, not a competitive mode.
These are sampled actual deterministic simulations, not a human/device visual
or difficulty signoff, nor a mathematical claim of guaranteed wins at all 1M waves.
