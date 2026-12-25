# Kho thóc (31–40), technical evidence

Actual Dev1 candidate `90b61c60fbf9b9c4f0a2ef40e6d01f9c0a00c727` (Astra 6.2 Max), exact native integrated tree `331480da349cc92bd38c009e85c1ce8ed269a6f9` / `17605fad47643f00eee91a33bb9d1ed0dddbeeda`. Independent QC Astra 6.2 Ultra repeated on both candidate and integrated tree. Only docs added after this frozen test.

- [×1](merged40-1.log), [×2](merged40-2.log), [×4](merged40-4.log): native real map/battle/reward/save load route 265 checks per speed = 795/795. From actually earned/copied stage30 save; unchanged bytes at load. Each of 31–40 won and paid once.
- Stage40 Vua Chuột 150 ticks, 112 events, one call places two real visible rats IDs10,11 at cells1,3; walls6,8 remain blocked. No live duplicate/invalid position. One Xoáy arrival and Tốt red-collar reward, retained after reload. Actual map labels background temporary, no generation.
- Prior 1–30 three formations each = 90 real native battles, 10,308 ticks; [baseline](base30-parity.log) vs [after](merged40-parity30.log) identical aggregate SHA256 `cdd570bacee9cee34e58e1f021ac59834e42dcc148dae031480767bf08dfb28a`.
- [Full integrated Godot 4.8 Linux suite](chapter4-combined-suite.log): **37/37**, native CH4 223/223 including bounded summons/no room/partial and skills blocked by sacks, UI roster676, UI journey4584; all old parity checks remain. Run `GODOT=/usr/local/bin/godot bash game/tests/run_all.sh`.
- [Fresh save→40](../earned-campaign/README.md) developer evidence: 48 actual fights, eight early losses, legitimate earned currency/gear and chest, no injected funds or replay farm; save reload at20,30,40. One automated route alone does not prove difficulty or retention.
- No human Gate A, graphical capture, physical FPS, Windows run or public release approval. Keep old backup and don't open new saves in a shorter older build.
