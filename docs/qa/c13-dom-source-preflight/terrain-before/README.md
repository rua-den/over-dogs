# Before crop correction: C13 independent actual visual HOLD

2026-12-27 14:43 ICT. Exact product 8a4b8447dc3740173f892061f180ab4c34ff837e / game tree f92718a7e5d2176af1744369288f342f8c93d7e5. [Successful X11 CI](https://github.com/rua-den/over-dogs/actions/runs/52076631679), [original 26 PNGs + geometry](https://github.com/rua-den/over-dogs/actions/runs/52076631679/artifacts/17962533817) archive SHA256 017f7ea7da751f338d3723be597ea6dff331da68056d6fd531dbc9885b245522, 423/423 native checks. All 26 actual render-frame files verified and viewed; eight unmodified PNGs retained here. Pinned Godot4.8 actual X11 Mesa. Original fixture uses level50/star2 to unlock stage81 and test Map plus actual 4 Board scenes; no production save/recruit/release.

Physical shared texture source SHA256 1a3e646f85fa6101497df6defed6d3da837d309c215097833871fb59db2580cc; single imported mipmapped CTEX 123,388 B SHA256 5f7baad2f604032bb9c0f4a8764d27991179f338015b02013d91fd6e0da37dfd. All four stage background and actual Map and Board resource identity same RID. This is true import size only, not final PCK delta. Raw archive preserved outside game. Attractive subdued texture, good legibility of all enemies, satchel cell, active/later markers, blocked sacks and HUD; central ground works. However, mail-station landmark (cabinet with envelopes, upper right) clipped entirely on both Map bottom/M79 and almost entirely on EN412 Map top/M82 and tall Boards. VI320 board also partial cabinet. Therefore **visual HOLD** on crop, independent of green technical checks.

Proposal: C13-only square texture aspect cover aligned top/right Map at both scroll extremes; no misleading art anchor overlays or second generation; C13-only Board top/right, all existing old center crops unchanged. Additional minor actual EN issue M79 untranslated/clipped VI title and M81 elided title; UI lane scoped separately. First stamp snapshots from this run were taken with b.process=false without calling actual Board.advance to redraw marks; header changed, tile mark stale. This is a fixture limitation; report it honestly, do not use these stamp images as product marker proof. Next QA capture should advance real overlay rendering before screenshot.

## Before, unchanged native screenshots

VI320 M79 Map bottom / M82 top:

![VI320 bottom](vi-320-map-bottom-M79.png)
![VI320 top](vi-320-map-top-M82.png)

EN412 M79 Map bottom / M82 top:

![EN412 bottom](en-412-map-bottom-M79.png)
![EN412 top](en-412-map-top-M82.png)

M79 and M82 Board actual native fight snapshots:
![VI320 M79](vi-320-M79-fight.png)
![EN412 M79](en-412-M79-fight.png)
![VI320 M82](vi-320-M82-fight.png)
![EN412 M82](en-412-M82-fight.png)

[Native log](native.log) / [geometry](geometry.json) / [complete original frame checksums](SHA256SUMS). No new terrain regeneration; final art gate awaits corrected actual framebuffer, source truth and final packaging. Physical Android NOT_RUN.
