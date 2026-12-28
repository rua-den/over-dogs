# Native visual backdrop reference — C14 only

**These are unaltered Godot C14 frames, not C15 captures.** C15 currently has no production UI and no new art. Both screenshots come from frozen C14 product `96e42376b2962c72dc02e5a67c32337710fd8787` in previous independent [Design QA](https://github.com/rua-den/over-dogs/blob/12ad85e4460b12448251e7aeeefe3f6d6bdfc389/docs/qa/c14-design/FINAL.md). They were fetched with the source commit and visually inspected for this proposal.

## Actual 320×568 VI battle, normal 1× animation

[Original native M85 PNG](https://github.com/rua-den/over-dogs/blob/12ad85e4460b12448251e7aeeefe3f6d6bdfc389/docs/qa/c14-design/evidence/x11-96-live/vi-320-M85-live.png) · sha256 `af95fff1002d69ea6e83b434d53904a74c9301a8b3c20c4ca609613a3243c115`.

- Roof and tree leaves retained at top. Slate-olive soil leaves room for gameplay shapes, rather than creating a second artificial floor.
- Small static objective glyphs and clock fit one compact header row between title and board. Existing 1× / 2× / 4× / pause controls remain fully visible; the C15 row should not be taller. Board side roughly 50 px during action and narrower if inspector open. Status/faction and HP/ATB occupy top-left and bottom; don't overlay raider text there. Some older lamp badges overlap muzzle on this exact C14 freeze—choose corner cue placement and inspect real C15 frames rather than inherit this problem.
- Original C14 M85 gust arrows and damage hatch belong to that stage, not a universal warning style. C15 warning proposal is a separate compact amber marker on the actual thief/target, not a borrowed gust/damage warning.

## Actual 412×915 VI map, current neighborhood

[Original native M85 map PNG](https://github.com/rua-den/over-dogs/blob/12ad85e4460b12448251e7aeeefe3f6d6bdfc389/docs/qa/c14-design/evidence/x11-96-smoke/vi-412-M85-map.png) · exact file SHA256 `da88ed033753f06280fc7bd979ffa499ad596e383e510d8d2563c7b53b4883b4` (separate smoke screenshot, not substituted for the continuous runner).

- Same roof, lamp and muted courtyard retain recognizable geometry. Existing chapter tabs already accommodate adjacent chapter labels and horizontal scroll. New chapter name can remain a short normal tab; the source assets should not duplicate.
- Goal line plus short practical tip visible above grouped foe thumbnails, existing reward and full Start CTA. C15 should fit within current density without giant labels or fabricated rewards.

**Recommendation:** retain the exact canonical same-neighborhood resource for C15. Reassess the new crate/ambient/telegraph legibility at actual native 320/412 × VI/EN and exact exported Web after an authorized implementation. These C14 screenshots certify neither C15 mark contrast nor C15 performance. Keep this evidence proposal and pilot core separate.

[Display/observer contract](C15-UI-HANDOFF.md).
