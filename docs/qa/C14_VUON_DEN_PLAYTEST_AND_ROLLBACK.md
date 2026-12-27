# Vườn đèn / Lantern Garden — public qualification guide (C14)

Target: 27.12.2026-patch020. Candidate, not a released build until the exact artifact is independently verified. Baseline main: 5e94bcd (patch019). One integration branch, PR #73. No host, economy, party-size or roster change.

## Cách chơi / How to play

Giữ nguyên save ở M82, đọc chuyện Đốm nếu còn, rồi mở M83. Không cần đưa Đốm vào đội. Ở màn có hai đèn, xếp **hai cún thuộc đàn** lên dấu tròn và dấu thoi. Mỗi cún tự di chuyển tới đèn cùng hình bằng lượt thực của nó. Cả hai giữ đúng đèn, không có quái ở ô kề cạnh, **liên tục 6 giây** thì thắng. Một cún giữ đèn gục thì thua; nếu một cún bị đẩy ra hoặc bị quái áp sát, đồng hồ về 0. Đánh hết quái không thay thế mục tiêu. Nên đem đồng đội bảo vệ hai bên thay vì nhồi hết vào một lối.

- M83 Hai đèn đầu: choose who repairs and who covers each lane.
- M84 Sân hong đèn: the familiar **cumulative** three-stake hold; a different rule, not a 6-second paired hold.
- M85 Gió qua tán lá: watch the wind before repositioning the two keepers. Đốm's brace can help, but is not required.
- M86 Đường sáng về sân: protect both keepers through the longer approach to the round lamp. Reaching the ending does not grant another dog, a new currency or another combat tier.

## Save compatibility

Use the current build after clearing M83 or later. Expected behavior of old patch019 with such a save is a read-only newer-progress warning and **no writes**; a downgrade is not a playable rollback for this progress. Do not advise clearing site data. Gate the release on restoring exact saved bytes in patch020 after this round trip. Do not use a hand-edited advanced save as proof of ownership, first-clear receipts, or story.

## Evidence by scope (not Android/device claims)

- [Pre-C14 native baseline and authentic M82 fixture](https://github.com/rua-den/over-dogs/tree/4ff152f716631f5df98870b7ba11188db403d050/docs/qa/c14-independent/baseline). Comparisons cover 246 recorded native fixtures, 29,730 ticks across legacy and restoration encounters.
- [Independent pilot](https://github.com/rua-den/over-dogs/actions/runs/52121021782) ran actual M82→86, including a canonical M84 timeout lead/tie/loss and duplicate/no-proof receipts. [Advisor evidence branch](https://github.com/rua-den/over-dogs/tree/qa/c14-advisor-balance/docs/qa/c14-advisor) is for validation and does not ship as runtime.
- [Browser qualification lane](https://github.com/rua-den/over-dogs/actions/runs/52121210341); [save rollback + native MainScene lane](https://github.com/rua-den/over-dogs/actions/runs/52121258523). Read actual results; preliminary jobs do not qualify final bytes.
- The first combined dry Web pack without final C14 terrain is 23,418,112 B (not the release size). The existing 24,000,000 B soft limit is unchanged. WebP lossless compression effort is a packaging decision only: validate full old base levels/mips/alpha, not just dimensions, and preserve all lossy textures byte for byte. Source art is not deleted.
- Final gates: approved original orchard plate and authentic Map/Board captures; native suite and old battle parity; real WebGL2 production and first-entry routes; M82 → M86, cold reload and replay without reinjection; verified real host transfer. Windows/controller and physical Android are NOT_RUN unless explicitly evidenced.
