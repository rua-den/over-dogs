# OverDogs · Sân, xếp đội và HUD trên điện thoại

**Quyết định đề xuất:** chỉnh thứ tự người chơi nhìn thấy, không thay theme toàn game. Ở Sân, mắt nên tìm thấy đàn cún rồi đến một nút chơi; khi đánh, mắt ở trên bàn. Ba thay đổi đầu tiên là Sân, dấu trùm và nút tốc độ. **Đây là brief thiết kế, không phải bản đã sửa hay đã lên web.**

**Đối tượng đối chiếu:** [main `a600867`](https://github.com/rua-den/over-dogs/commit/a60086798e2fe75be2322f861608e74dc741ab5f), patch029 / game tree `d568ea6e01d179d7cdaaec88feb7e6d36d8bbb81`. Đã xem ảnh framebuffer thật lưu trong repo và đọc UI source; không tự nhận đã chơi lại hay chạy trên Android thật. [Biên bản gốc](../qa/patch029/oc-retest-2026-12-28/README.md) xác nhận Chromium/WebGL2 mô phỏng chạm 320×568, W1–5. Không suy ra trạng thái public từ main hay từ ảnh.

## Bằng chứng để xem trước khi làm

| Sân cuối tuyến, 320×568 | Xếp lượt 5, cùng viewport | Đang đánh, cùng viewport |
|---|---|---|
| ![Sân: bốn tab, hai nút cạnh nhau rồi một hàng viễn chinh](../qa/patch029/oc-retest-2026-12-28/yard-after-five.png) | ![W5: hai con giống bọ ở hàng sát cún; một trong hai là trùm](../qa/patch029/oc-retest-2026-12-28/setup-wave-5.png) | ![HUD đang đánh: ba tốc độ và tạm dừng nằm trọn một hàng](../qa/patch029/oc-retest-2026-12-28/live-wave-5.png) |

- Sân có **7 lối bấm trong 3 hàng** ở đáy (4 điều hướng, chơi lại M90, Tháp đèn, Viễn chinh). Từ mép trên hàng đầu tới mép dưới hàng cuối khoảng **151 px / 568 px**, tức **27%** chiều cao, chưa tính HUD phía trên. Nhắc “Bắp → Cấp 27” chiếm thêm một hàng riêng. “Chơi lại màn 90” mới là nút chính, nhưng nhìn xuống người chơi phải đọc cả ba hàng.
- Bàn xếp lượt W5 rộng khoảng **305 px**, phần nền vẽ từ y≈57 đến 470 trong ảnh 320×568. Dòng “Có trùm” đúng nhưng không chỉ ra con nào: cell 11 là **Ốc Mẹ Men Rạn** (`oc-me`, art `beetle`, pattern `boss`), cell 13 là **Bọ sừng** (`bo`, cùng art, pattern `near`). Đừng bắt người chơi nhận ra boss từ hai hình giống nhau.
- [Ảnh A/B cũ: chọn cún → đặt Vàng cánh trái → vào trận](https://github.com/rua-den/over-dogs/blob/b4c801a1574a13d1128253cd5dd857845b0f5aef/docs/qa/formation-board-design/compare-vi320.jpg). Bàn nửa sân **5×3** đã có trong [Team](../../game/ui/screens/team.gd). Không quay lại danh sách tích chọn. Màn cũ này là bằng chứng hướng tương tác, **không** phải ảnh mới của patch029.
- Thứ tự trong [HTML đã chốt, B1 và C3](../../prototypes/game-map/screens.js): Sân = phần thưởng/nâng cấp + một quyết định màn tiếp **trên** dock; xếp đội = bàn thật trước, danh sách sau. Mượn cấu trúc này chứ không đưa ví dụ kinh tế hay danh sách món từ prototype vào runtime.

## Học gì từ hai game có thật

1. **[TFT Mobile – Riot](https://teamfighttactics.leagueoflegends.com/en-gb/news/riot-games/teamfight-tactics-mobile-update/)** ([ảnh Sân](https://cmsassets.rgpub.io/sanity/images/dsfx7636/news_live/f5c959ebd9dcdd5897f468c24030ffbac01a1f60-2668x1500.png), [ảnh trong trận](https://cmsassets.rgpub.io/sanity/images/dsfx7636/news_live/9066b03a0475d54b1ca455dc34dd61d1529c729d-1228x636.jpg)). Riot tách khay vật phẩm cho tay chạm; cửa hàng đóng/mở để không che việc bố trí tướng. Ảnh màn chính có một hành động nổi rõ, chủ thể được thở. **Áp dụng:** một CTA Sân; thông tin phụ mở theo nhu cầu. Không bê bố cục ngang, bảng xếp hạng hay thêm shop.
2. **[Super Auto Pets – ảnh Android do Team Wood Games công bố](https://play.google.com/store/apps/details?id=com.teamwood.spacewood.unity)**. Ảnh 1: hàng đội đang dùng và nguồn chọn ở hai vùng khác nhau; mũi tên chỉ ô đặt, chỉ pet đang chọn có thẻ giải thích. Ảnh 2: hai bên đọc được qua vị trí/biểu tượng, không viết tên lên mọi con. **Áp dụng:** bàn và dự bị tách rõ; chạm đúng con mới thấy tên, vai, skill; dùng mốc phe và boss riêng thay chữ thường trực.
3. **[Matthew Davis, đồng sáng lập Subset, giải thích bản mobile Into the Breach](https://www.pocketgamer.biz/subset-games-matthew-davis-into-the-breach-netflix/)**. Họ để mục tiêu phụ/thông tin ô sau một chạm và nhắc thông tin hữu ích trước lượt. **Áp dụng:** giữ lời giải thích và số liệu thật, nhưng đặt ở thời điểm quyết định. Không thay các mô tả skill bằng chuỗi icon bí hiểm. Các liên kết/ảnh ngoài chỉ để đối chiếu, không sao chép vào trò chơi.

## Đợt 1 · Có thể giao dev ngay

### 1. Sân: một việc chính, chế độ phụ nhìn thấy được

```text
[Đàn Vàng  ·  ví cơm/đá]             [Học] [⚙]
[Nhắc nâng cấp / quà trận khi thực sự có]        ← gọn, không thành menu thứ hai

                     đàn cún và vật trên sân

[   Đi tiếp · Màn N    ] [Chế độ ▾]             ← 1 nút màu chính
[Đàn chó]   [Kho đồ]       [Đội]      [Bản đồ]   ← một dock cố định, icon + nhãn
```

- Nút chính **giữ nguyên 4 trạng thái**, không ưu tiên “Vô tận” thay cho cốt truyện: học lần đầu, đi tiếp, đọc đoạn kết, chơi lại khi hết chương. Màn mới chưa mở không hiện nút trống. Giữ nút trở lại bài học của người đã chơi. “Chế độ” mở danh sách chỉ các lối đã mở: **Tháp đèn**, **Viễn chinh vô tận**. Có nhãn thật (không phải dấu “…”); từ Sân vào từng mode tối đa 2 chạm. Back, chạm ngoài, Escape đóng mà không đổi tiến trình; focus trở lại đúng nút. Không nhân đôi mode như hàng footer thứ ba.
- Nếu đang thiếu cơm, cho thấy **số thiếu** trên nhắc ngắn; nếu có quà trận chưa nhận, giữ dấu **và lối vào trực tiếp**; không buộc rê chuột. Không bỏ chức năng chỉ để đạt chỉ số giảm chữ.
- Dàn dock đúng thứ tự và thứ tự mở hiện tại. Mục tiêu ở **320×568**: 2 hàng dưới, footprint từ control đầu đến cuối **≤112 px** (so với ≈151); trên/dưới bốn tab có cùng đường cơ sở. Kiểm tra lại vị trí mọi cún, bát, camera, rương sau khi đổi vùng đi lại; không ép cún ra khỏi sân.
- Điểm sửa: [`home.gd`](../../game/ui/screens/home.gd) `_build_tasks / _build_bottom / _layout / yard_rect`; giữ hợp đồng [`test_yard_compact_actions`](../../game/tests/test_yard_compact_actions.gd), [`test_ui_yard_bounds`](../../game/tests/test_ui_yard_bounds.gd). Test cập nhật theo **hành vi**, không giữ nút ẩn để đánh lừa selector cũ.

### 2. Trên bàn: nhìn một lần biết con nào là trùm

- Vẽ một marker ba chấu/vương miện có viền ở **cùng góc** với dấu phe của kẻ địch; thường vẫn là một tam giác. Không đặt thêm hàng chữ, vòng chân mới, mảng màu cả ô hoặc hiệu ứng chớp. Dùng hình chứ không chỉ đổi màu. Vương miện vẫn đọc được trên vạch sáng và 2 con sát nhau ở 320. Kiểm khi có đánh dấu, kéo chú ý, bọc khiên và HP/ATB; không chiếm góc trạng thái bên phải.
- Nguồn sự thật là [`UnitToken.is_boss()` và `_draw_sign()`](../../game/ui/unit_token.gd), **không** so tên/texture/vị trí. Dùng cùng nghĩa khi người chơi chạm con, đọc “Trùm · Ốc Mẹ Men Rạn” và trong accessibility name. Duy trì phân biệt phe; không đổi sim, targeting, HP hoặc art. Setup và lúc đánh giống nhau. Không chiếm diện tích bàn: giữ nguyên phần tử/ô ở cùng viewport.
- Ảnh nghiệm thu cạnh nhau: W5 cell 11/13; W1 không boss không xuất hiện vương miện; thêm một trùm chiến dịch từ dữ liệu thật. Capture ít nhất một frame **đang đánh**, không chỉ preview. Có dòng cảnh báo trùm trước khi đánh không thay thế dấu trên token.

### 3. Khi đã bắt đầu: 1 nút tốc độ + Pause độc lập

- Hiện có **3 nút riêng** gọi chung `set_speed` trong [`battle_screen.gd`](../../game/ui/battle_screen.gd) L302–310, L903–909. Nút mới hiển thị **giá trị hiện tại**, mỗi chạm chuyển **×1 → ×2 → ×4 → ×1**; chuột/Enter/Space tương đương. Nhãn đọc được ví dụ “Tốc độ ×2, nhấn để chuyển ×4”. Khi tạm dừng, nút tốc độ không làm trận chạy lại. Không thêm chế độ tự động hay đổi số lựa chọn mặc định trong Settings.
- Giữ `speed_changed`, quy tắc lưu ở từng mode, tốc độ tải từ Settings, Pause, Back và kết quả. Test hành trình VI/EN bắt đầu bằng ×2 và ×4 ngoài ×1, xem đủ chu kỳ, đóng/mở cài đặt, thắng và thua. Đối chiếu cùng input/đội hình ở cùng tốc độ cho kết quả gameplay như trước. Cập nhật QA web đang chạm tọa độ cũ: tìm control thật, đọc chỉ báo tốc độ rồi chạm đúng số lần, không hardcode “tap 2 lần = ×4”.
- Thanh trận chỉ gồm hai quyết định; đừng kéo dài nút Pause thành một khối quá khổ chỉ để lấp sạch chỗ trống. Khoảng trống có chủ đích hoặc dùng cho chỉ báo mục tiêu khi đúng loại màn. Không xóa gợi ý ATB của người mới.

## Quy ước chung cho UI trong đợt 1

- Giữ token hiện có từ [`ui_theme.gd`](../../game/ui/ui_theme.gd): nền `#13272D`, panel `#1B353B`, CTA `#6DE2CE` chữ `#112E34`. Chỉ hành động chính được đổ đầy màu nổi; đang chọn có viền + dấu, boss có hình khác, lỗi dùng cả chữ khi cần. Màu thô CTA/chữ có tương phản khoảng 9.17:1; **không phải** kết quả đo trên ảnh đã blend với sân.
- Nhịp cách 4/8/12/16; ngoài cùng 8–12 sau safe inset. Mục tiêu hiển thị trên màn hẹp: icon 20–24 px, nhãn đáy 12–13 px, thân 14–16 px, CTA 16–18 px. Rút chữ và nhóm lại trước, đừng thu chữ để nhét. Đích chạm thực tế ≥44×44 CSS px; giữ ràng buộc hiện tại ≥52 **logical** ở những nơi đã có. Đo rect sau scale, không suy từ cỡ icon. Bàn chiến đấu giữ diện tích/tọa độ hoạt động hiện thời; bảo toàn keyboard focus, phản hồi khi tắt hiệu ứng, tên đọc được của icon.
- Không thêm login, SDK, atlas, ảnh gen, mốc mở khóa, dàn cún, thưởng hay save schema cho đợt này.

## Đợt 2 · Backlog, không gộp vào PR đầu

| Màn | Đang có trong source | Thay đổi nên thử |
|---|---|---|
| [Xếp đội](../../game/ui/screens/team.gd) | Bàn nhà 5×3, ba cột thẻ cún, khối bonus nằm giữa tiêu đề đàn và các thẻ. Hỗ trợ kéo và chọn rồi chạm ô. | Đặt thẻ dự bị sát bàn; gom synergy thành một hàng icon + số, mở khi chạm để thấy diễn giải. Nhấn nhẹ đường “Phía đối thủ” thay vì vẽ lại sân. Giữ ô chặn, cún mượn, draft/swap/undo/cancel, nhận biết trước/sau. Không hiển thị đối thủ giả ở Team thường. |
| [Kho](../../game/ui/screens/bag.gd) | Đã có bộ đếm tổng/đang mặc, badge chủ, 100 ô 5 cột, một nút mặc nhanh. Phần cún đang mặc ghim, danh sách cún ngang và thanh hạng mục trước lưới. Chuyển hạng mục có thể tự mở phần nâng rãnh; **không** phải bộ lọc kho. | Cho lưới trở thành vùng đầu tiên dễ thấy sau một hàng bối cảnh. Nếu chưa duyệt behavior lọc thì giữ “rãnh” đúng nghĩa. Nâng hạng mục để trong phần chi tiết đúng hạng mục khi có chủ đích; hiển thị chủ đồ bằng badge chân dung có tên khi chạm, phân biệt bonus cố định của món với chênh lệch của từng cún. Không phá 5×20 hoặc bỏ số. |
| [Hồ sơ cún](../../game/ui/screens/dog.gd) | Tên/giống, chân dung ghim 112–140 logical, stats, skill và bốn chỗ đồ đang mặc; đã tách mặc nhanh sang Kho. | Cho người chơi đọc chiêu và con số/điều kiện mở bằng tiếng Việt; tóm tắt cạnh chân dung, chi tiết mở một chạm. Bốn ô đang mặc ở gần tên/skill; chỉ xem hoặc chuyển sang Kho đúng ô, không nhân đôi thao tác mặc/nâng. |
| [Settings](../../game/ui/screens/settings.gd) | Có ngôn ngữ, âm thanh, tốc độ, sổ tay, version; diagnostic có điều kiện, xóa save có hai xác nhận. | Ưu tiên các thiết lập chơi trước: âm thanh, tốc độ, ngôn ngữ; chuyển debug/log thành cụm riêng phía dưới và “Xóa bản lưu” xa nhóm sử dụng thường xuyên. Bảo toàn xác nhận, version, tải log và trạng thái. |

## Ma trận bàn giao

- **320×568 VI, 412×915 EN, desktop 1280×720 căn giữa**; test lại chuỗi Tiếng Việt dài khi rộng 412 và English ở 320. Đầu trận: save mới → bài học; trả về Sân chưa mở mode; giữa chiến dịch có quà và thiếu cơm; M90 chưa đọc kết; M90 đã đọc, mở Tháp/Viễn chinh, dùng Back về Sân. Không có 2 nút chính màu teal/khóa vô lý/đè vùng thú đi lại.
- W1 → W5 từ hồ sơ QA hoặc tệp fixture ghi rõ; kiểm 0/1 marker đúng danh tính, không che HP/ATB hay chỉ báo hiệu ứng; tạm dừng/tiếp tục, đổi tốc độ, thắng/thua, nhận thưởng một lần, reload. Kiểm coordinate của ô/kích thước/accessible name/keyboard focus sau scale. Setup vẫn kéo **và** chạm-chạm hợp lệ; thanh bên không che phần sân địch.
- Chụp cặp đúng khung + đúng state: Sân, sheet Chế độ, setup W5, live W5, result; lưu test cho mouse/keyboard và WebGL2 với touch events. Android giả lập ≠ điện thoại thật; ghi `NOT_RUN` ở nơi không có bằng chứng. Không quy đổi pass automation thành điểm “dễ dùng” hoặc giả định thời gian tìm nút của người thật.
- Đưa bằng chứng trên nhánh review đúng SHA/locale/size và tách rõ **đề xuất / đã code / đã kiểm / đang live**. Bản public có gate riêng; brief này không yêu cầu publish.
