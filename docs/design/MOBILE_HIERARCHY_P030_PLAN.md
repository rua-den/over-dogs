# Mobile hierarchy | first implementation pass
Base: a60086798e2fe75be2322f861608e74dc741ab5f. Prototype: prototypes/game-map/screens.js. Visual audit: [P029 brief](https://github.com/rua-den/over-dogs/blob/2facd9e7321b961dca682d506941065a6f388a26/docs/design/MOBILE_HIERARCHY_P029.md).

1. Yard: four persistent, equal-fit places (dogs, inventory, formation, map), one existing contextual adventure CTA. Fold unlocked Tower, Weekly, Expedition into a labeled Modes disclosure; mode in at most two taps. Preserve story/replay, lesson, rewards, care, goals, photo, settings, save state and Back.
2. Battle: distinguish an actual boss from an ordinary foe even when they share art. Use contrast plus geometry. State the real per-foe multiplier. Cycle visible speed 1→2→4→1; pause independently. No simulation or save changes.
3. Acceptance: native phone 320/412 VI/EN and desktop, screenshots before/after, genuine taps and all unlock conditions; campaign/side-mode receipt parity, cold reload, independent QA/review and official Web. No physical Android claim unless tested. No public deployment in this change.
