# Viễn chinh vô tận · chương trình sau kết thúc
**Mục tiêu:** Sau khi xem đoạn kết Bữa cơm chung (M90), tiếp tục nuôi đàn và đánh những đợt do game tự tạo; không cần thêm ID màn, hình vẽ hay sửa từng màn bằng tay. M91 "Chốt cửa đầu ngõ" vẫn tùy chọn. Campaign 1–91, Tháp30 và Trùm tuần vẫn độc lập.

## Bản đầu được triển khai và tiêu chuẩn nghiệm thu

- Luồng opt-in tại Sân/Bản đồ sau khi M90 đã nhận thưởng và đọc đoạn kết: Viễn chinh → xem đợt/đội quái/bản đồ/quà → xếp đội → **DogBattle** hiện tại → nhận quà một lần → đợt kế. Thua không tốn cơm/không tiến đợt; đổi đội/đồ tại Sân và trở lại cùng đợt. Trận bắt đầu rõ ràng do người chơi; không tự khởi động trận khi vào màn, khi xem kết quả hoặc tải save.
- Không cần M91, không tạo M92. Squad là đàn đã sở hữu cùng chỉ số/trang bị hiện có; không mượn cún, không dùng/tiêu hao bữa ăn chiến dịch. Không gọi các biên nhận campaign, không đổi đếm trận/quest/replay/tower/weekly.
- Sinh trận thuần dữ liệu theo `(rules_version, seed, wave)`. V1 dùng seed chuẩn cố định 20261228; hàm sinh chấp nhận seed được giới hạn để kiểm tra tái lập; không dựa thời gian, RNG toàn cục, nền tảng hoặc số lần xem preview. ID namespaced, wave integer, giữ nguyên ở retry/reload; không lưu toàn bộ các map. 3 biome với pool quái và bản đồ đã có trong game; bố cục được kiểm hợp lệ, không thể spawn vào phần cún, không chồng ô. Chỉ dùng art/runtime đã nhập; archive là nguồn nghiên cứu không tham gia release.
- Đợt 1 thấp hơn; sau đó tăng độ đa dạng, tổng sức mạnh và lượng quái có trần. Tối đa 6 quái ban đầu; có đợt trùm mỗi 5. Một trận vẫn dùng luật ATB 5×6 và trần tick của DogBattle; chưa thêm summon/split/gate/relay/hazard đặc biệt phụ thuộc ID màn. Chốt mức khó dựa trên 3 đàn ở save M90 đã kiếm được, kiểm bố cục khác nhau cùng sức mạnh; không quảng cáo đạt cân bằng vì chỉ chạy solver.
- Thưởng theo đợt lần đầu: cơm 450 + 20 × min(wave,25), đá 3; mỗi 5 thêm 250 cơm + 2 đá. Cơm/đá thực tế không vượt ví tối đa hiện có; không mở cún, đồ, tiền xu hay mảnh mới. Cùng biên nhận không thể nhận lại; quay về Sân không đổi sequence. Farm campaign cũ vẫn có trần hàng ngày. Viễn chinh tiếp tục qua đợt mới và có trần kỹ thuật wave 1.000.000 để giới hạn số học (không tạo mảng 1.000.000 dòng). Độ khó plateau ở dải hữu hạn, không tăng vô hạn đến overflow.
- SaveStore v6 chỉ phát sinh khi đã nhận quà Viễn chinh lần đầu. V4 đến màn60 và v5 với tiến trình campaign sau60 chưa Viễn chinh giữ đúng. State gồm seed/version và high-water mark riêng, ghi cùng quà bằng giao dịch SaveStore đang dùng. Đọc/ghi payload không hợp lệ hoặc phiên bản mới hơn fail-closed; không xóa/khởi động lại watermark để trả quà hai lần. Bản cũ thấy v6 và từ chối ghi. Khi lỗi lưu không được coi là đợt đã được lưu; tiếp tục chỉ sau retry save hoặc nạp lại bản lưu có thật.
- Kết hợp icon, tên đợt, tên biome VN/EN và bố cục địch/biên nhận; dùng màn Setup/Result/Team/Yard thật. Kiểm visual thật 320×568 và 412×915; không gọi mock ảnh là gameplay. M90 chưa đọc, M90 đã đọc, M91 cũ, fresh profile, loss→retry, win→next→Yard/cold resume, save failure, duplicate/stale callbacks đều có case riêng.

## Các cửa kiểm chứng
1. Generator: cùng input → cùng dict & trận; nhiều seed & đợt cho thay đổi quái, vị trí hoặc dải khó thực; input sai, cap, wrap; ít nhất 1.000 đợt hợp lệ; không lịch sử/campaign sửa trong bộ nhớ. Số quái, ô, dữ liệu, boss và sức mạnh đều trong ngân sách.
2. Receipt/Save: kiểm roster, stage dictionary, difficulty và terminal thực (không chỉ `outcome="won"`), quyền sở hữu; cấm stale/wrong/mutated/preview/synthetic. Atomic reward + watermark, v4/v5 migration, v6 old-reader rollback (mọi MAIN/TEMP/BAK, sáu điểm ngắt), không tác động các mode cũ.
3. Native integration: suite canonic 138 cũ + mới; so sánh 186 trace cũ; các tuyến M69/C15/M91/formation giữ nguyên. 3 profile M90 thật, multiple outcomes + tactical winning routes, tốc độ x1/x2/x4 cùng event digest. Native frame thật; technical PASS tách visual.
4. Actual official Godot4.8 release/debug, WebGL2 fresh old route + Viễn chinh từ save M90 đã xác minh; full PCK body, cold/reload, touch/mouse, locale. Package budget bắt đầu patch028 23.326.396B; reserve250k dưới cap24MB. Không giảm chất lượng raster/không lược asset cũ chỉ để vừa. Linux software/Chromium không phải chứng nhận Android, Windows, human playtest.

## Sau bản đầu (chưa được coi là hoàn thành bởi tài liệu này)
- Nếu dải wave đủ cân bằng, mở thêm template biome và luật chiến thuật tái sử dụng đã có sau kiểm cho **từng** loại; generator v1 phải tái tạo exact encounter cũ. Điều chỉnh luật mới cần version riêng chứ không thay retroactive.
- Có thể bổ sung thử thách cụm đợt, record run, hoặc auto-next tùy chọn nếu người chơi thật muốn; không mặc định ép chạy liên tục, không reset/đổi đàn. Thử trước trên thiết bị mục tiêu.
- Không sản xuất thêm map/atlas/gacha/đồ hoặc mở roster chỉ vì generator đã chạy; source-only archive giữ nguyên.

## Bảng khóa cân bằng trước khi đóng bản
- So sánh thật tại cùng 3 profile M90, bằng chi tiêu Player và giới hạn replay cũ, tới wave80: profile 17.6m/440k (29/19/30 ngày replay-cap trong phép thử) bị loại. Chọn tổng threat plateau 13.5m và bước 320k, tutorial riêng W1–W3; kết quả có thể vượt W1–80 với 5/0/4 ngày replay-cap trong mô hình native. Đây không phải số ngày người thật đã chơi.
- Generator khóa SHA256 cấu hình `a8c03ab8dcac72451583f2a8827ac4458b48ebb5e459155278eaf6c1773aac23`; trong thử nghiệm trước tích hợp, 96.208/96.208 checks, 4.008 encounter. Ở plateau các đội LV40/45 với đồ cũ có nhiều kết quả khác nhau theo đội hình; đội giả lập Lv60 max-build không đại diện người chơi đã đạt cấp60.
- Quyết định với một triệu wave là giới hạn kỹ thuật, không phải một triệu kịch bản đã viết tay, không phải cam kết số màn mới sau M90. Chỉ tham số và logic sinh được lưu trong runtime.

## Nghiệm thu patch029
Các quy tắc V1 đã được thực thi. Xem [receipt exact, screenshot thật và hướng dẫn Pull/F5](qa/patch029/README.md). Kết quả ở đó thay cho trạng thái gợi ý trước khi tích hợp; không có public deploy.
