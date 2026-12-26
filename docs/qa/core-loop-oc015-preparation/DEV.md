# Dev checkpoint — recovery after no tested one-step win

Plan parent 2c6b2e7 (main11945ef). Release version placeholder 26.12.2026-patch004 so the separate direct battle-label fix can ship first. Do not deploy this checkpoint until rebased/integrated with the exact new main and all gates pass.

A true second (or later consecutive) forward *loss* with completed bounded empty hint now exposes a concise Prepare action. A separate actual-loss counter preserves existing successful loss/draw solver semantics. A snapshot uses the actual ordered starting dog IDs + loan flags and formation, not the post-loss rebuilt squad. It must match the current player, day, forward stage, valid saved formation, and current squad. Route lives only in Main memory; invalid state routes to ordinary map with an explanation; old callbacks, reload, save failure, stage advance, unrelated route, party change or changed date cannot silently restore old decisions or start combat.

The small routing screen shows individually affordable owned training participants through existing Dogs/Profile, positive compatible unworn stock through existing Bag, and current free meal charges through the same factored meal picker as Home. All spending and equipment choices still use existing transactions. Back from a dog goes to the recomputed eligible training list, then preparation; Bag Back returns preparation; leaving hub cancels to Home. Explicit Return opens actual original stage setup, not the fight. No duplicate inventory, automatic action, progression/economy/mechanics/save schema changes.

Native Dev evidence on this checkpoint:
- opportunity unit fixture 12/12; read-only, guests excluded, no-resource/maximum/locked/invalid item/positive compatible stock and active/free meal.
- native actual M9 fixture replay from the authorized synthetic prior earned study save: 117/117. Two repeated losses and actual bounded no-win hint. Player manually used training roster to select each of 5 dogs, 3 actual +1 actions each, 1200 rice total; actual Bag equipped eight earned items; existing free meal picker selected Cháo; direct Return preserved stage 9, same ordered team and initial formation [17,16,15,25,29], actual SETUP before manual Start. Actual combat won at tick142, event trace 30732abe8df15656576aa8e6d8d499ccabb046d1c75dfda2bae4f16441ee9531.
- Fixture in tests only, copied from independently earned synthetic study, no real user's save.
- Independent 320/390/412 VI+EN, stale/cancel/save/reload, full suite, exact new-main parity and Web export pending. Native headless tests do not verify physical Android or framebuffer/human satisfaction.

