# OC007 · Free HUD pack review and integration

**Selected: Kenney UI Pack 2.0 (12 June 2024), CC0-1.0.** [Publisher page](https://kenney-assets.itch.io/ui-pack) explicitly grants CC0 commercial use and offers sprites and vector sources; [author asset page](https://kenney.nl/assets/ui-pack), [CC0 terms](https://creativecommons.org/publicdomain/zero/1.0/). [Unmodified publisher license](../../game/assets/hud/kenney-ui-pack/LICENSE.txt) shipped with all exports. Thanks Kenney.nl.

## Alternatives reviewed
- **Kenney UI Pack 2.0**: 400+ modern elements, true raised/flat state graphics, reusable vector frames; original gray assets readily recolor into existing jade/graphite. Selected.
- **[Kenney Fantasy UI Borders](https://kenney-assets.itch.io/fantasy-ui-borders)**: creator explicitly CC0-1.0; 130+ fantasy nine-slice elements. Actual archived panel-006/010/012 vectors/pixels inspected: bold angular ornate corners compete with dog cards and small phone layouts. Not imported.
- **[Kenney Pixel UI Pack](https://kenney.nl/assets/pixel-ui-pack)**: creator-authored CC0 notice names Kenney Vleugels and Lynn Evers. Archive preview of grey ancient + space nine-slices was inspected; subdued low-resolution outlines do little to solve the current flat modern UI. Not imported.

## Provenance (precise acquisition and integrity)
Direct publisher ZIP on kenney.nl and itch download were inaccessible to this environment; the publisher listing remained readable via web search. The publisher's own itch page provides the explicit license and vector package content. Only the following four exact original SVGs were recovered from two independent pinned public copies, with **identical Git blob hashes** in both; each source path is recorded below. The archival copy contains the original Kenney-authored pack license (release/date align with official UI Pack). This is dual-copy source integrity, not a claim that the official ZIP was downloaded or matched byte for byte. Official creator-owned Match-3, City-Builder and 3D kits were checked but do not contain the required HUD panel/button graphics.

- Archive: [Tiddybub/2d-assets/UI Pack](https://github.com/Tiddybub/2d-assets/tree/80795348682933eac10432ac1a55cf849f4304eb/ui/ui-pack/Vector) revision 80795348682933eac10432ac1a55cf849f4304eb (with included original License.txt).
- Independent copy: [Kingsmai Godot UI pack theme](https://github.com/Kingsmai/kenney-ui-pack-starter-kit/tree/0a0f4d073a33083f5cf37b46c3add8e793c41f87/themes/ui_pack) revision 0a0f4d073a33083f5cf37b46c3add8e793c41f87, credits original Kenney UI Pack. No code/plugin/theme files reused.
- Archive prefix `ui/ui-pack/Vector/`, independent prefix `themes/ui_pack/`; runtime originals `game/assets/hud/kenney-ui-pack/`.

| Runtime original | Common relative source | Blob SHA1 (both copies) | SHA256 (runtime original) |
|---|---|---|---|
| button_depth.svg | Grey/button_square_depth_gradient.svg | 132fe993ccaa48fbf2d91c4c92b685ea334070b6 | 4e8972dc282d5f50bdac45cd4059f7a0750c7c0231f18bde9af9cb72dc8ad7c8 |
| button_pressed.svg | Grey/button_square_gradient.svg | 677c2671a9f179835de5e344c126192d85e9b69b | a71daa70d6c579d9027a30ffe5ba94f178d2163b85609274ee756354d6160903 |
| panel.svg | Extra/input_outline_square.svg | 8f78e5d2b6f1c11bc41a4c0b76c596ddb0c43953 | baf9f0124c7206481836b11cba80b3dffc35e92faf72fef0f3d2bb1df30c64a7 |
| meter.svg | Grey/button_square_flat.svg | 899f90ed0b205dd582249489a595f61fdaa606b9 | 59e33b0c709e00b028f38f157a21d1d3181ea9dc73dfd8676413a74a08f65ced |

Runtime uses actual Kenney geometry. Palette-only `skin_*.svg` derivatives replace fill/stroke/gradient colors via [deterministic tool](../../tools/art/recolor_kenney_hud.py); no tracing, no generated or third-party font/music/art, no new shape paths. All source artwork is 64×64; tile margins are 8px, bottom 12px for raised styles. Content margins stay 6px buttons / 10px panels; portrait, touch area, layout and source dog/gear/Void art stay fixed. Source meter is drawn directly behind and within existing HP/ATB fills (GPU tint preserves color semantics), with unchanged widths, 6/5/14 heights, damage/shield overlays and pulse timing. UI skins reuse shared assets for raised normal/CTA, hover, pressed, disabled and inset panel frames; selected porcelain cards retain a jade accent; danger and reward frames retain red and gold respectively. New textures are lightweight SVG imports; no new runtime dependency.

Visual acceptance: actual native 320×568 and 390×844 screen captures and full fixture regression required; physical Android remains unverified. `test_modern_theme` samples actual imported gradient pixel contrast (not a promised color) and checks texture instance, padding, touch/icon semantics. No gameplay, saved data, roster, enemy, voice or audio changes.

**OC009 follow-up:** exact Kenney originals and license remain archived, but runtime colored skins now use original rounded curve adaptations and a rounded meter derivative rather than the initial square-geometry color-only derivatives. See [rounded HUD revision](OC009_SOFT_ROUNDED_HUD.md). All provenance above describes acquisition and the OC007 historical implementation.
