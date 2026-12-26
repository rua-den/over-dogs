# Recruit relay: three rescues with a way to revisit them

**Owner request:** 26 December 2026, 12:01 ICT. Plan deeper storytelling alongside gameplay, with six shared lanes for OverDogs and VOID. This is the OverDogs slice, based on `90072c0e15200be4a878a59b0929685ff8888ea7`. No VOID or image-generation changes.

## Why this slice

The real reward screen already plays an arrival animation and lets players welcome or skip a recruit. Its authored story table omits three campaign milestones. Instead of writing another tutorial or a compulsory cutscene, give the actual rescues a small, linked arc about finding a way home. Each must make sense on its own, even if the player skipped the other two.

| Actual first clear | Earned recruit | Art and narrative constraint |
| --- | --- | --- |
| 40 – Ngai bằng thóc, Kho thóc | Xoáy (Phú Quốc) | Make the choice to join legible through the dog's action in the granary. |
| 47 – Chòi giữ ruộng, Ruộng ngô | Bông (Pembroke) | Show a small protective or companionable action in the cornfield. |
| 52 – Thành gạch rêu, Giếng cổ | Xù (Poodle) | Pay off the motif with a distinctive action by the old well. |

Canon sources: `game/data/economy.json` (earned dog), `game/data/campaign.json` (location), `game/data/dogs.json` (art/role), `game/ui/screens/reward.gd` (existing skippable arrival and seen persistence). Preserve authored early arrivals and M60/M78 epilogues. No assumption about who fought in any given squad.

## Player experience

- At genuine first recruit, keep the existing animation and Skip/Welcome action count. Replace the one-line generic fallback for the three eligible dogs with two short, localized lines. No explanatory stats or extra combat text.
- On the corresponding selected, **already cleared** map node, let a player who owns the recruit and acknowledged the arrival tap their actual portrait to revisit those same lines. One optional, localized, accessible control; no permanent new panel or text on the normal path. A different node starts collapsed. An old save can revisit a previously acknowledged generic rescue without redoing the campaign.
- A retrospective is presentation only. No dog, rice, XP, gear, story receipts or progression awarded, no replay or new save key. Keep tactical information and start/replay reachable; no claiming a pending or borrowed dog early.
- Native Godot UI only. Keep the deep-space background work on its separate branch. Patch number resolves against the actual release at integration.

## Ownership and gate

OC: plan, coordinate and own the sole merge for this repo. Advisor: independent scope and exact-head release review. Design/Visual: bilingual beats + native portrait/animation direction. UI/UX: map interaction and compact/accessible semantics. Dev: one remote source writer after this plan commit; integrate the scoped contributions and tests. QA: independently exercise real Godot routes plus existing Linux suites. One branch `work/story-recruit-relay`, one reviewed PR, no direct main writes.

QA: first clear, Skip and Welcome, old acknowledged and pending saves, replay and loss, locked/not-owned/mismatched stages, untouched early and finale stories. Cover VI/EN at small phone logical sizes, deliberate touch, return to normal setup, no obstructed CTA, persistence/economy and combat parity. Test entry points in actual Godot; make the real web export from the qualified tree. Windows and gamepad checks are NOT_RUN by owner request. Never weaken required checks to force a pass. Do not infer physical Android, browser rendering, human retention or release from headless assertions.