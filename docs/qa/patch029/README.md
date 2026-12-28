# Patch029 · Viễn chinh vô tận · cổng nghiệm thu

Nguồn game chuẩn: [936b552d](https://github.com/rua-den/over-dogs/commit/936b552df151b5804d076db128864f14cb563725) · game tree `d568ea6e01d179d7cdaaec88feb7e6d36d8bbb81` · Godot 4.8 stable. [Đặc tả và luật](../../EXPEDITION.md) · [JSON biên bản kiểm thử](receipt.json).

## Người chơi
Pull main và mở `game/project.godot` bằng Godot 4.8, F5. Sau khi **thắng M90 và đọc đoạn kết Bữa cơm chung**, nút **Viễn chinh vô tận** xuất hiện tại Sân. M91 vẫn hoàn toàn tùy chọn. Xem đội địch, biên nhận lần đầu, xếp đội, bấm bắt đầu. Thắng thì game tự tạo đợt tiếp; thua không mất cơm, thử lại đúng seed/đợt hoặc về nâng đàn. Không chế độ auto-battle thứ hai, không tạo hình/thêm dog hay ID màn mới.

Giữ nguyên campaign 1–91, Tháp30, trùm tuần và cơ chế farm đã có. V4/v5 giữ schema đến khi thật sự nhận quà Viễn chinh đầu tiên; sau đó v6 lưu quà+watermark cùng một giao dịch. **Không mở save v6 bằng bản game cũ**. V6 bảo vệ tiến trình thay vì silently hạ version.

## Kết quả đúng nguồn
- Canonic **141/141 PASS, 0 fail**; legacy độc lập 93 rows/186 trận/21.236 tick byte-identical. Generator 96.208 kiểm tra/4.008 trận sinh dữ liệu, 44 cặp event-mode; không dùng RNG toàn cục và không lưu mảng stage.
- Independent native: 3 hồ sơ M90 thật ×80 = **240 thắng tự sinh được nhận thưởng, ghi và mở lạnh từng đợt**; 2.079 kiểm tra, 18 điểm ngắt bản lưu v6 sau khi đã chơi, không cấp tiền thử hay claim hai lần. Bản đời đầu đọc v6 phải read-only; old-v5 reader thực tế 14/14.
- Cân bằng chọn plateau 13.5m/320k, thay cho bản thử 17.6m/440k (loại). Trong phép thử chi tiêu thực bằng Player và farm campaign đã có, 3 fixture đi tới W80 cần 5/0/4 ngày quota replay, không phải số ngày người thật đã chơi. Lv60 max-build là fixture tổng hợp. V1 chỉ thưởng mỗi đợt mới một lần; không cấp lại trong retry, không đổi kinh tế cũ.
- Native UI panel/gameplay: 429/429 checks, 30 ảnh thực VI320/EN412, gồm thắng→đợt kế, thắng hai đợt rồi thua W3→retry cùng W3 và write-failure→lưu lại→cold-resume. Một lần accelerated dummy-audio có cảnh báo dọn audio khi thoát; không có chứng nhận thiết bị/âm thanh.
- Web local thực tế: 6 tuyến nhập game cũ PASS, 2 tuyến Viễn chinh thực từ fixture M90 (chạm VI320 release, chuột EN412 debug) PASS. Mỗi tuyến có 13 frame, 2 PCK GET200 hoàn tất/checksum đúng. Hai đợt thực: ví 24.100/160 →24.570/163→25.060/166; đọc cold v6, đợt kế 3; formation/campaign/đàn không đổi. Một preflight thiếu executable và một preflight CDP ERR_ABORTED chỉ có server đủ byte đều **không** được tính là PASS. Rerun serial giữ nguyên body gate, nguyên nhân abort chưa chứng minh.
- Ba export official (release, lặp lại, debug) cùng 23.348.064 B PCK (+21.668 B). 299 texture encoded cũ, 381 UID cũ, 299 texture decoded/1.125 base+mip mỗi build nguyên vẹn. 401.936 B còn lại ngoài reserve250k; archive không vào game. Primary PCK SHA256 `8a322cd1be83d9a08f92797fe8e126f2ffc09a5f878a079d24eebb3391d755c4`.
- **GO cho native + local Web scope**, không phải deployment công khai, không chứng nhận Windows/Android/phone FPS hay người chơi thật.

## Ảnh thực (không gen)
[Xem trước Wave1](native-vi320-wave1-preview.png) · [Thua tự nhiên W3](native-vi320-wave3-natural-loss.png) · [Lỗi lưu và Retry](native-en412-save-failure.png) · [Web trận W1](web-vi320-wave1-live.png) · [Web quà thật](web-vi320-result.png) · [Web EN mở lạnh Wave3](web-en412-cold-wave3.png).


### OC trực tiếp chơi lại 28/12, 23:51 ICT
[W1–W5 boss và mở lạnh W6, ảnh gameplay thật, lỗi UX P2/P3](oc-retest-2026-12-28/README.md). Bản runtime không đổi.
