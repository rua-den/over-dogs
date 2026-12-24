# Daily quest and old-save-safe v4

Exact combined 60+Tower+Weekly+Daily candidate `0df0ac4a041396bfcda2b9022bcc6cc11d05ddd0`, tree `c8177dd0813a0b37e5bc6e473c1d3500eb708796`. Astra 6.2 Ultra independent module/UI/host chain `69d53c6`, `4ca7e66`, `5f8ce7d`, `cdc2558`. Only docs added after frozen full regression.

- Day1 chest unchanged; from played day2, chest 2× + one completed actual campaign fight qualifies quest 1× and +1 coin; no double rice/stone/shard budget, Tower/Weekly don't count. Legacy fully-paid day remains closed. Coin and split are provisional game economy, not human balance approval.
- [Genuinely earned previous v3 fixture](oldv3-m40-t30-week1002.log), with stage40 + Tower30 + weekly1002, 585 coins/10 treats, and [actual combined independent 32/32 route](daily40-combined.log): chest1800 then ordinary campaign fight quest900 +10 stone +1 coin, intentional save write failure/Retry/reload once; claimed40/Tower30/week/treats unchanged.
- [Previous v3 program](older-v3-reader.log) detects v4 as newer; refuses to write, erase or archive newer save (ERR_UNAVAILABLE), leaves v4 and backup bytes identical. Preserve original backup.
- [Final isolated native Godot 4.8 full suite](daily-combined-isolated-suite.log): **48/48**, Daily module757, UI24, actual v4 route31, original 361 parity battles, full campaign+Tower+weekly. Existing test-only close fixture fixed after actual live WM_CLOSE separate process verified; no production changes to exit semantics.
- Technical QA only, not physical FPS/Windows/human Gate A/public distribution.
