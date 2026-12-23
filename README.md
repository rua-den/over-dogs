# OVERDOGS

*From Strays to Stars*

Nuôi một chú chó cỏ ở vùng quê Việt Nam, tập hợp đội hình năm con và chiến đấu trên bàn cờ để giành lãnh thổ. Hành trình kết thúc bằng trận chiến bảo vệ Trái Đất và mở ra chế độ vô tận.

**[Kế hoạch thiết kế](docs/PLAN.md)** · [Số liệu thiết kế](docs/GAME_DESIGN.md) · [Sổ quyền dùng](docs/RIGHTS_LEDGER.md)

## Chơi thử Xóm nhỏ

Chạy `python3 -m http.server 8000 --bind 127.0.0.1` (Windows: `py -m http.server 8000 --bind 127.0.0.1`) từ gốc repo rồi mở **http://127.0.0.1:8000/**. Không cần npm, tài khoản hay Godot. [Điểm vào của game](prototypes/p0a5-04/index.html) dùng cùng bộ asset khi đưa lên web tĩnh; giữ cả thư mục `prototypes/p0a5-03/` vì chứa sân Goal v1 và sprite gốc.

1. Gặp Vàng, đặt tên, cho ăn rồi đưa đội năm cún vào trận hướng dẫn. Bốn bạn đầu là khách mượn; phần thưởng ba cơm chỉ cộng khi bấm nhận.
2. Kết bạn với đàn, xếp đội, mở năm chặng qua ba vùng. Có chặng giữ hai trong ba cọc, chặng đánh trùm, đất sinh cơm, huấn luyện và mười món trang bị.
3. Đóng tab rồi quay lại để xem sổ sân. Trong **Cài đặt → Kịch bản thử**, các ca mẫu có lượt lưu riêng; trở về lượt chính thì đàn và số cơm vẫn còn. Tiến độ chỉ ở trình duyệt đang dùng, chưa đồng bộ qua máy hay tên miền khác.
4. Mở **Cài đặt → Thư viện 16 cún** để phân biệt mẫu hình đã duyệt với chuyển động đã có. Sổ này không tự mở khóa cún hay đổi đội hình. Trong sân, **Chạy 4 hướng** cho xem Na và Milo chạy thật, có chạy chậm, dừng và xem từng khung. Chạm gạch trống để tối đa ba cún có sprite chạy gần nhất đuổi bóng.

Để thử riêng ngoại truyện **Sân lò gốm** và Cua Gốm: **Cài đặt → Thử Sân lò gốm**, hoặc thêm `?scene=kiln` vào cùng địa chỉ. Có sẵn đội 5 cún; thắng hoặc thua ở đây chỉ ảnh hưởng sổ thử. Nút **Về lượt chính** luôn mở lại đàn thật. Trong lượt chính phải nhận thưởng Đầu làng mới mở cửa lò.

Đây là **prototype HTML P0A.5**, không phải bản phát hành cuối. [Phạm vi, giới hạn và cách chạy QA](prototypes/p0a5-04/tests/CLASSIC_MVP.md) · [Cổng nghiệm thu còn mở](docs/PLAYER_JOURNEY.md) · [Sổ trang bị và chuyển động](prototypes/p0a5-04/art/generated-dogs/review.html).

Để host mà không công khai file nguồn, chạy `python3 tools/package-xom-nho.py ../xom-nho-web` với thư mục đích mới, rồi phục vụ riêng thư mục đó.

## Bản Godot

Dự án chuyển sang Godot 4.8. Thư mục `game/` là bản chơi 20 màn trên PC: sân nhà, bản đồ, nuôi cún, mặc đồ, chụp ảnh. Chưa thử trên điện thoại thật.

- Mở `game/project.godot` bằng Godot 4.8.
- Chạy kiểm tra: `game/tests/run_all.sh`. Đặt biến `GODOT` trỏ tới tệp chạy Godot nếu cần.
- Bản HTML ở trên giữ làm tham chiếu.
- [Bản đồ thiết kế](prototypes/game-map/index.html): 52 màn hình, đường đi giữa các màn, phần còn thiếu và công nghệ. Mở qua máy chủ tĩnh ở mục trên. Đây là đề xuất, chưa phải hình đã duyệt.

## Định hướng

**ATB · Full Auto mặc định** — Chọn vị trí, bấm Bắt đầu rồi xem trận tự chạy ở ×1, ×2 hoặc ×4.

- Pixel art 2D, góc nhìn từ trên xuống, màn hình dọc 9:16.
- Ưu tiên chơi một tay trên điện thoại. Thử nghiệm trên Windows, Linux và web.
- 70% chiến đấu, 30% chăm sóc và huấn luyện.

## Phase 0 • Hình ảnh và trải nghiệm

**P0A đã có khung tài liệu và 9 skill trong repo.** [P0A.5 • Trải nghiệm từ lúc mở game và thử sprite](docs/PLAYER_JOURNEY.md) có bản HTML chơi được ở trên. Thử luồng lần đầu, lần trở lại và sân nhiều cún trước khi chốt mẫu chó. Concept sân nhà thứ hai là tham chiếu về cảm giác và bố cục. Khả năng sản xuất sprite chưa được kiểm chứng.

- [Art Bible](docs/ART_BIBLE.md) phân biệt định hướng đã chọn với các thông số cần thử.
- [Quy trình và danh mục 9 skill](docs/ASSET_PIPELINE.md) hướng dẫn thực hiện từng loại công việc.
- [UI/UX và UI Gallery](docs/UI_UX_GUIDE.md) mô tả các thành phần, màn hình và thao tác cần kiểm tra.
- [Sổ asset](docs/ASSET_CATALOG.md) theo dõi nguồn, phiên bản, phê duyệt và QA.
- [Hướng dẫn cho agent](AGENTS.md) chỉ cách bắt đầu trong repo.
