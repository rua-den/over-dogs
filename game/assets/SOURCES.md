# Nguồn asset trong game/assets

Chép nguyên byte từ kho, không vẽ lại và không sửa. Trạng thái theo [sổ asset](../../docs/ASSET_CATALOG.md); không tệp nào được ghi là đã duyệt sản xuất.

| Tệp | Nguồn | Trạng thái |
|---|---|---|
| sprites/vang-battle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png | Sổ asset không có dòng riêng; thuộc bộ Idle mới của catalog trận (nhắc ở "Thư viện roster v003.1": "Idle không đồng nghĩa có Run"). Không ghi duyệt sản xuất |
| sprites/vang-battle_run.png | prototypes/p0a5-04/art/run-v2/vang-battle.png | "Vàng con · Run": atlas 4 hướng x 4 pose; sổ asset không ghi duyệt mỹ thuật |
| sprites/vang-battle_run.json | prototypes/p0a5-04/art/run-v2/vang-battle.json | Metadata của Run Vàng con |
| sprites/border-collie_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/border-collie.png | Thư viện roster v003.1: chân dung đã chốt, clip Idle không được ghi là duyệt |
| sprites/golden-retriever_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/golden-retriever.png | Như trên |
| sprites/dachshund_idle.png | prototypes/p0a5-04/art/battle-idle-v1/dachshund.png | Bộ Idle của catalog trận; battle-idle-v1/DESIGN-B.md: "chưa duyệt thành asset sản xuất" |
| sprites/milo_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/idle.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/milo_run.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/run.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/milo_bite.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/bite.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/rat_idle.png | prototypes/p0a5-04/art/battle-idle-v1/rat.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/crow_idle.png | prototypes/p0a5-04/art/battle-idle-v1/crow.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/bog-toad_idle.png | prototypes/p0a5-04/art/battle-idle-v1/bog-toad.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/wisp_idle.png | prototypes/p0a5-04/art/battle-idle-v1/wisp.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/root-guardian_idle.png | prototypes/p0a5-04/art/battle-idle-v1/root-guardian.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/kiln-crab_idle.png | prototypes/p0a5-04/art/battle-idle-v1/kiln-crab.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/idle-catalog.json | prototypes/p0a5-04/battle/idle-catalog.json | Dữ liệu khung, hướng, điểm neo |
| sprites/roster-manifest.json | prototypes/p0a5-04/art/roster-v003/canonical-manifest.json | Dữ liệu clip run/bite của Milo |
| bg/san-phoi.webp | prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp | od-san-phoi v001, bản chơi; sổ asset chỉ ghi "Sân phơi và sân nhà Goal v1 không thay hình", không ghi trạng thái duyệt |
| icon.png | cắt từ prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png, ghép nền xanh | Icon tạm để thử APK, chưa duyệt |
| fonts/regular.woff | prototypes/p0a5-04/ui/fonts/regular.woff | Yard Sans (tập con Noto Sans 2.004), SIL OFL 1.1; không thuộc sổ asset |
| fonts/bold.woff | prototypes/p0a5-04/ui/fonts/bold.woff | Như trên |
| fonts/OFL.txt | prototypes/p0a5-04/ui/fonts/OFL.txt | Giấy phép phông |
