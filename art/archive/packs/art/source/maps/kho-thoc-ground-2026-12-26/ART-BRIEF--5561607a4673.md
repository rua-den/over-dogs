# Kho thóc ground – M31–40 (second asset)
**Status:** PLANNED · separate source lease, no generated image yet. Baseline main 44d7a4d59e2302a679be123d143065131f5343c2, runtime patch006. This branch contains source only until current Deep Space PR40 sprite/QA accepted; reconcile latest main before any runtime mapping. One genuine native ImageGen request using exact prompt.txt and refs in this order; no duplicate call or alternative provider.
| Ref RGB PNG | Repo path and blob | PNG SHA256 |
|---|---|---|
| san-phoi | game/assets/bg/san-phoi.webp – 7d96b2dd31d01712097990bc9b9e8e38a1bdec30 | 6efe7553f557b1d26e2d34825b82082a06e68f4f5531db49db880b33699329a0 |
| san-lo-gom | game/assets/bg/san-lo-gom.webp – aa4856a33df757168c9a6c2957f5382f924d5c39 | f5bce3ca768e46c087f00d094c7467e56b00bce91675bdd4bd568ecfcc43b49e |
| ground-ngo-tre | game/assets/bg/ground-ngo-tre.webp – a77524f18b9efd3e69a44ff2aa0d6b7b719ac5d5 | 400cc3826b19152f3acab83e88d761e0d0c562e8c345e0cd25ef8dacd2680495 |
- Native C4 map + board currently `san-phoi.webp` temp, M31-40 all use same board default with no late override. Keep flag true for preview; effective native M31–40 mapping, map first/end VI320/EN412 and actual board first/end + representative barrier/summon/held cell states. Same combat/economy/save inputs and outputs.
- Genuine dual-crop lesson from Deep Space: a visually good battle plate can become blank in Map parallax. Preserve raw PNG, true 640² ground and if needed a separately archived map-only crop from same master. No new layout, tint, overlays, or painted obstacles; actual frame review before clear. If initial capture rejected, retain original and exact corrective draft; no automatic regeneration. New version only after previous patch qualified. Physical Android, Windows/controller NOT_RUN.
