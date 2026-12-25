# OverDogs · P0A.5-04 (bản thử, chưa duyệt mỹ thuật)

**Mở [index.html](index.html)** sau khi giải nén đầy đủ. Nếu muốn xem trên điện thoại qua Wi-Fi, phục vụ cả thư mục chứa `prototypes/` bằng HTTP và mở `/prototypes/p0a5-04/index.html`. Không cần tài khoản. Không cần mạng khi mở file cục bộ. Chạy từ bản checkout đầy đủ vì hình công khai cũ nằm ở `../p0a5-03/`.

**Lần đầu:** gọi tên Vàng → đón về → cho ăn 1 phần → mở bản đồ → xem Sân phơi → xếp đội → ATB → nhận 3 phần vào túi. Không đổi Vàng thành Milo; 4 vị trí mượn không cộng vào chuồng nhà. Trong sân nhiều cún, chạm cún để xem hồ sơ, hoặc vào Chuồng để tìm/lọc. Cún ngoài sân, số sở hữu, đội hình trận là ba dữ liệu khác nhau. Bấm biểu tượng cài đặt để dùng kịch bản sân 1, 5, 6, 10 cún, trở về có thưởng hoặc đội hình thua; kịch bản thử sử dụng khóa lưu riêng và không thay đổi lượt chính. Quà lãnh thổ mô phỏng bằng dữ liệu giả, không phải đồng hồ offline thật. 100 ô là khung thử, không phải quyết định dung lượng tối đa. Dữ liệu 15 cá thể trong sổ đàn mẫu là fixture, không phải bộ sưu tập thật.

## Chơi thử bản hiện tại

- **Lượt thật:** đặt tên chó con bằng nút Đón về hoặc Enter; chạm vào đúng thân cún để mở hồ sơ ngay cả trước bữa ăn đầu. Bấm **Bản đồ** sau khi ăn, xếp đội 5v5 với 4 cún hàng xóm rồi thắng và nhận 3 cơm. Sau đó kết bạn, chiếm đất, trang bị và đi hết 5 chặng trong 3 vùng. [Luật và đường chơi](tests/CLASSIC_MVP.md).
- **Lượt quay lại:** mở lại đúng URL để tiếp tục đàn đã nuôi. Quà chưa nhận không phải số dư trong túi. Sân thường có tối đa 6 cún tự nuôi; trận chỉ mang theo 5.
- **Sân đông:** vào Cài đặt → Sân 1 / 5 / 10 cún để thử mật độ. Mười là mười cún thực sự đứng trên sân, không phải số trong kho. Nút **Chọn cún** mở danh sách đúng những cún ngoài sân; dùng khi hai bạn đứng chồng nhau. Sân 10 là dữ liệu mẫu riêng, không mở khóa chó trong lượt thật. **Cài đặt → Về lượt chơi đã lưu** để trở lại.
- **Na và Milo:** nhấn **4 hướng**, chọn con và hướng. Tạm dừng hoặc nhấn **Bước 1 khung** để xem từng pose; giảm chuyển động hệ thống sẽ tắt tự phát.
- **Bằng chứng mới:** chạy `CHROME_BIN=/path/to/chromium python3 qa/yard_touch.py --output /tmp/overdogs-yard` từ thư mục này để kiểm tra vùng chạm, hồ sơ, sân chồng nhau và lượt lưu ở 320/360/390 px. Chạy tiếp `node tests/motion-preview.test.cjs` và `python3 qa/motion_touch.py` để so từng khung/hướng của cả hai cún, hoặc `python3 qa/campaign_touch.py` để chơi từ cổng qua năm chặng và kiểm thưởng sau reload. Các bộ mở Chromium dùng biến môi trường `CHROME_BIN`. Các kiểm thử cũ `qa/test.py` và `qa/journey.py` chấp nhận `OVERDOGS_QA_DIR` để ghi ra ngoài repo.

## Thiết kế và nguồn hình

- Baseline: `main@c4ef6c4bace5a79a5173887abcb5ec3fe558183f`. Giữ riêng P0A.5-03 để đối chiếu. Goal v1 khóa cảm giác sân Việt có nắng và sáu cún ở lần trở lại, không mô tả lần đầu gặp Vàng. Không thay đổi Goal v1.
- Lane B dùng trực tiếp `.agents/skills/od-ui-design/SKILL.md` (navigation/state/nhãn), `od-environment-design` (sân, vùng chạm, HUD/phân lớp), `od-icon-design` (hình bao, ý nghĩa/nhãn), `od-art-direction` (đối chiếu Goal v1) và `od-asset-qa` bản repo cùng SHA. Đã đối chiếu `docs/{PLAN,ART_BIBLE,PLAYER_JOURNEY,ASSET_PIPELINE,ASSET_CATALOG,UI_UX_GUIDE}.md`. Repo cho phép đọc trực tiếp skill khi runtime không tự nhận.
- **Vẽ mới B:** bộ 16 glyph vector, huy hiệu sân/thu hoạch, bát cơm tách riêng có vùng chạm, thẻ điều hướng, thẻ nuôi, sổ chuồng và thẻ hồ sơ. Nguồn sửa được là HTML/CSS/SVG/JS; không gọi ImageGen để vẽ phần B và không gán hình sân hay chó cũ là sinh mới. Ví dụ: [icon](art/ui-glyphs-v001.svg), [ấn thu hoạch](art/harvest-seal-v001.svg), [bát cơm](art/rice-bowl-v001.svg). Game render trực tiếp cùng hình vector, nhãn tiếng Việt là DOM riêng. `yard.png` của bản trước có bát xanh gắn vĩnh viễn cạnh xe. Một [chậu cây rời](art/veranda-planter-v001.svg) che đúng vị trí đó ở mọi tỷ lệ khung; bát cơm mới bên cạnh Vàng là mục tiêu cho ăn duy nhất. Không thay đổi file nền gốc.
- **Tái sử dụng B:** `../p0a5-03/yard.png` cho sân, `scenes.png` cho cảnh cổng/bản đồ, `dogs.png` cho Vàng, `na256.png`, `milo256.png`, `pack.png` cho sân trưởng thành. B không nhân các blob này trong Git. Pose đứng và nhịp thở CSS là minh họa chọn/chăm, không phải vòng animation bốn hướng/đo hiệu năng; bản cũ vẫn giữ công cụ kiểm atlas. Milo trong hồ sơ B là **atlas công khai hiện hữu**, không phải bản mới dựng từ ảnh riêng.
- **Lane A:** xem [BATTLE_README](battle/BATTLE_README.md) cho skill, art Sân phơi mới, nguồn dog cut, input, QA và giới hạn. Chỉ mô phỏng điều khiển 5×6/ATB với dữ liệu giả, không phải code gameplay sản xuất.
- Không chứa ảnh người dùng gửi hoặc dữ liệu tài khoản. Chưa duyệt mỹ thuật/giống theo sản phẩm. Không tuyên bố quyền thương mại cho các asset kế thừa.

## Bằng chứng kiểm tra

**Code+art pin:** `a00d3876d6c5d85690700e5b55f12c5016598992` (bản báo cáo/evidence có thể là một commit chỉ thêm tài liệu về sau).

| Kiểm tra | Kết quả |
|---|---|
| Màn chăm sóc/nhấn/chặn/đọc lưu/xuất icon; mở từ file cục bộ | 86/86, Chromium giả lập cảm ứng 320×568, 360×640, 390×844. [JSON](qa/b-results.json) |
| Lần đầu từ trang thật → Vàng → cho ăn → bản đồ → Sân phơi → đội → ATB thật ×4/tạm dừng → thắng → nhận → reload vẫn 3 | PASS trên HTTP, 360×640. [JSON](qa/journey-results.json) |
| Trận thua mẫu → thử lại/đặt lại đội hình → quay bản đồ → về sân, không mất cơm | PASS trên HTTP, 320×568. Không có request lỗi hoặc JS exception ở hai luồng. |
| Bộ A điều khiển trận riêng, giữ vết lượt/HP ở ×1/×2/×4; kiểm vùng bấm, lưới, ảnh | [Kết quả gốc](qa/battle-browser-results.json) và `node battle/battle-test.cjs`. |
| Gắn Idle Milo dự phòng | 6/6 cấu hình với atlas cũ, atlas Idle v002 thật hoặc sai kích thước × chuyển động thường/giảm. [JSON](qa/milo-idle-results.json). Atlas v002 chỉ dùng trong bản fixture tạm; ZIP prototype này vẫn mặc định dùng Milo cũ. |
| Điện thoại thật, thao tác một tay, rớt khung mobile/Godot, thẩm mỹ chủ dự án; so lưới 5×6 với 6×7, quy mô 50/200 chó | **Chưa kiểm**. Không suy ra FPS hay độ dễ bấm từ Chromium. |

Xem [ảnh tổng hợp](qa/overdogs-p0a5-04-preview.jpg) và từng ảnh PNG thật trong `qa/`. [Chạy lại kiểm thử sân](qa/test.py) và [kiểm thử hành trình](qa/journey.py) bằng Python + Playwright + Chromium. Có thể đặt `CHROME_BIN` tới executable Chromium. Từ gốc repo:
```bash
python3 prototypes/p0a5-04/qa/test.py "file://$PWD/prototypes/p0a5-04/"
python3 prototypes/p0a5-04/qa/journey.py
node prototypes/p0a5-04/battle/battle-test.cjs
```
**Đang chờ chủ dự án:** chọn mức độ HUD/độ phủ thẻ ở điện thoại, đánh giá đọc giống trong trận/chuồng, rồi mới chốt bước vẽ tiếp theo.


### Ghép Milo v002 khi asset đã được duyệt
Trong `art/asset-set.js`, đổi `miloIdle:null` thành `miloIdle:"../../assets/milo/v002/idle.png"` **chỉ khi đóng gói cùng PNG thật**. Kích thước hợp lệ 512×1.024 (2×4 ô 256); app kiểm sau khi load. Hai khung front Idle thật mỗi khung 420ms; chế độ giảm chuyển động giữ khung đầu. Không lấy một khung đang chạy ép thành đứng. Cấu hình legacy không gọi tệp ngoài. Chạy `python3 qa/milo-idle.py /đường/dẫn/idle.png` khi cần kiểm từng trạng thái.
