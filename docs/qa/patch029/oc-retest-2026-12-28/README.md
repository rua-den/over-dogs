# OC chơi lại patch029 · 23:51 ICT, 28/12/2026

Nguồn đã kiểm: `7668107854dd9211f3ba2c772036ea34e7240242` (game tree `d568ea6e01d179d7cdaaec88feb7e6d36d8bbb81`), product `936b552df151b5804d076db128864f14cb563725`. Bản Web release có sẵn, **không build lại**, PCK 23.348.064 B, SHA-256 `8a322cd1be83d9a08f92797fe8e126f2ffc09a5f878a079d24eebb3391d755c4`. [Biên bản kiểm thử](receipt.json).

## Lượt chơi thực
Hồ sơ QA M90 đã thắng và đọc Bữa cơm chung, từ chính fixture v5 đã kiểm (không nhập tiến trình người dùng, không sửa save trong lúc chơi). Chromium 140, WebGL2 SwiftShader, chạm 320×568 tiếng Việt; 19 thao tác thực và 21 PNG. Đổi vị trí Vàng trên board W1 bằng drag thật, không sửa formation campaign. Next sinh đợt kế; W4 chuyển sang Bưu trạm, W5 xuất hiện trùm. Tốc độ x4 dùng nút thực.

| Wave | Cơm cộng | Đá cộng | Trạng thái |
|---:|---:|---:|---|
| 1 | +470 | +3 | Win, đã lưu |
| 2 | +490 | +3 | Win, đã lưu |
| 3 | +510 | +3 | Win, đã lưu |
| 4 | +530 | +3 | Win, đã lưu |
| 5 | +800 | +5 | Win trùm, đã lưu |
| 6 | 0 | 0 | cold reopen, chỉ preview |

Ví từ 24.100 cơm / 160 đá → 26.900 / 177. v6 watermark 5, seed/version giữ nguyên; reload lạnh hiện đúng W6; mở preview không cấp thêm quà. 2 GET200 PCK hoàn tất, hash body chính xác, không cache/redirect, không script/console/network error. Lần này W4–5 visual đã được chạy; ảnh do game render thật.

## Đánh giá OC
- **PASS vòng chơi và save.** Không thấy lỗi chặn. Native riêng/Windows/Android/phone thật không chạy lại trong lượt này.
- **P2 readability:** W5 cell11 là trùm Ốc Mẹ Men Rạn và cell13 là Bọ sừng, cùng dùng art beetle. Dòng "Có trùm" đúng nhưng token nhìn giống nhau, khó chọn mục tiêu lúc xếp quân. Đề nghị badge/viền trùm dùng tài nguyên hiện có; không gen ảnh chỉ để sửa dấu hiệu đó.
- **P3 wording:** "Sức quái ×..." là hệ số của mỗi quân, có thể thấp hơn wave trước khi số lượng đổi; đổi nhãn để người chơi không tưởng độ khó tổng giảm. Biome thumbnail hơi ít thông tin (crop đất) nhưng board thật đọc được. Đội hình drag chỉ có hiệu lực trận hiện tại; next khôi phục formation Sân đúng đặc tả, có thể cải thiện tiện dụng sau khi duyệt.
- Không sửa code/deploy, không thêm branch. Đây là retest, không phải duyệt thị giác/hardware của người chơi thật.

[Drag W1](04-arranged-wave1.png) · [Setup W5](setup-wave-5.png) · [Trận trùm thật](live-wave-5.png) · [Kết quả +800/+5](result-wave-5.png) · [Ví tại Sân](yard-after-five.png) · [Cold wave6](cold-wave6-preview.png)
