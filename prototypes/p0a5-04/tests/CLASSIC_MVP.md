# Xóm nhỏ: classic prototype + playable campaign

Entry: serve the repository root, then open `prototypes/p0a5-04/index.html`.
No launch page or ballot. The original gate, naming, feeding, yard, kennel, tutorial map, lineup, ATB and three-rice reward remain. Campaign unlocks only after claiming that reward. The original save namespace is unchanged. Campaign state is written as an extension in the same record, in the same transaction. Never imports the archived MVP save. Corrupt campaign extension is not reset. This is a local, one-tab prototype, not concurrent/multi-device persistence.

**Yard.** Bounded, independent targets, pauses, separation and travel, not just sprite bobbing. Up to six visible; no animation frame loop on other views, when hidden or when reduced motion is requested. The mature example under Settings → Sân 6 cún has Mận (adult chó cỏ), Milo, Bắp (Golden), Mực (Border Collie), Lạp Xưởng and Bánh Bao (Pug). Six run sheets are the existing approved-variant-compatible motion candidates, not newly approved production art. On a real fresh save Vàng is still a puppy, not the adult chó cỏ or Na. Vàng's original standing frame translates with a stride and horizontal facing; the UI icon atlas is not a directional puppy run sheet.

**Player loop.** One owned puppy → four tutorial guests → claim 3 rice → recruit four friends individually, bring five to Ngõ tre → clear, claim first land / coins / collar → recruit the sixth and choose five. Five stages in three regions include timed 3-stake control and a telegraphed boss; retry and retreats, training, four equipment slots/ten items, and an offline territory ledger with capped time and single claims. Free recovery at zero rice. The fixture roster is deliberately different from an earned starting household. No ads, PvP or backend; clothing art overlays and final game balance aren't signed off.

## Reproduce from this folder

Run from `prototypes/p0a5-04`:

    node battle/battle-test.cjs
    node tests/yard-roam.test.cjs
    node --test tests/economy.test.cjs
    node tests/campaign-battle.test.cjs
    node tests/classic-campaign.test.cjs

- Classic tutorial: ×1/2/4 same trace, win 72 ticks / 55 actions, loss 115 / 74. No campaign engine replaces it.
- Real browser preview: normal entry → adopt, move Vàng's actual hit target (595,369 → 740,388 CSS pixels) → feed → original 5v5 → win and claim → four individual recruits → Ngõ tre win / claim → territory → sixth Pug → train Vàng / equip red collar → reload six outdoors → live three-stake board with two clocks. No save injection on this journey.
- Economy suite 14/14. Seeded matches compare every action at ×1/2/4 in all five stages; a contested 90 s draw and an alternative formation loss, boss cue/splash. Save/routing integration runs all 5 wins, reward reloads, duplicate claims, team changes, recovery and view teardown. Winning route battle durations: 25.8 + 53.4 + 33.3 + 28.8 + 26.4 = 167.7 simulated seconds, excluding tutorial and time in menus.
- 15–25 min natural first-time **human** session, physical iPhone/Android, production Godot performance and animation/gear visual sign-off: NOT RUN. Functional HTML MVP is testable; these gates are open.
