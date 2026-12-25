# OVERDOGS • Kế hoạch thiết kế v0.6

[Sổ triển khai v1: scope, asset, người phụ trách và nghiệm thu](ROADMAP_WORKPACK_V1.md) · [Matrice test và bàn giao](WAVE2_ACCEPTANCE.md).

21/12/2026, cập nhật 23/12/2026 · Bản rà soát dựa trên 48/48 câu trả lời · Chờ duyệt các giả thuyết chơi thử

## Cập nhật 23/12/2026 · Chọn Godot, gọn phạm vi

Phần này thay các đoạn cũ bên dưới khi hai bên khác nhau. Đoạn đã thay được gạch ngang và ghi **Đã thay**, để vẫn đọc được lịch sử. Số liệu chi tiết nằm ở [GAME_DESIGN.md](GAME_DESIGN.md).

**Công nghệ:** Godot 4.8, GDScript có kiểu. Không dùng React hay Capacitor. Bản HTML giữ làm tham chiếu.

**Giữ nguyên**

- 5 cún, lưới 5×6, tự đánh, tốc độ ×1 / ×2 / ×4, màn hình dọc, chó không đánh chó.
- 70% đánh, 30% chăm. Vàng đi được từ trận đầu tới trùm cuối.
- Giữ cọc, đất có cún canh, cứu hộ cún, đồ mặc thấy được.

**Giữ nhưng làm gọn**

- Con non lớn lên: chỉ Vàng đổi dáng, ở cấp 10 và 20.
- Cùng giống khác tính cách: mỗi cún có tính cách riêng, mở cái thứ hai bằng gắn bó. Hai con cùng giống để bản cập nhật sau.
- Đất bị đánh khi vắng nhà: thành trận thưởng tự chọn, không mất đất.
- Mục tiêu trận: hạ hết, giữ cọc, sống sót. Phá căn cứ và hộ tống để sau.
- Nâng cấp còn 4 thứ: cấp, sao, chiêu, ô đồ.

**Bỏ, vì phạt người mới học chơi**

- Thua mất cơm và thể lực.
- Cún đói bị yếu đi.
- Kho chó vô hạn lúc ra mắt.

**Thứ tự làm**

| Bước | Việc |
|---|---|
| 0 · Dọn hướng (xong) | Cập nhật tài liệu cho khớp. Lập [sổ quyền dùng](RIGHTS_LEDGER.md) cho tranh, âm thanh, font |
| 1 · Khung Godot trên máy thật (đang làm: đã có khung và APK, **chưa thử trên điện thoại**, xem [phiếu Android](ANDROID_CHECK.md)) | Chuyển phần tính trận sang GDScript, cùng đội hình ra đúng từng đòn như bản web. Thử trên Android rẻ (có cả chip Mali): ×4 trong 10 phút, tắt mở 20 lần, thử plugin mua hàng. Đạt khi 95% khung hình ≤33 ms và không mất bản lưu |
| 2 · Số liệu và máy cân bằng | Cún, đồ, màn, giá nằm trong tệp dữ liệu. Máy cân bằng chạy trên đúng luật trận của game. Bản lưu có phiên bản, bản dự phòng, sổ mua hàng riêng |
| 3 · Bản 20 màn | Chương 1 và 2, 6 cún, tập tính, 2 bộ đồ, 3 món ăn, chụp ảnh. Sau đó cho người lạ chơi thử |
| 4 · Đủ 60 màn, 12 cún (bản kỹ thuật Linux; chưa nghiệm thu người chơi/phát hành) | Thêm tháp, trùm tuần, nhiệm vụ, tiếng Anh. Sau đó thử kín trên Google Play |
| 5 · Ra mắt nhỏ | Đo người chơi quay lại trước khi làm thêm |
| 6 · Mở bán | Chỉ sau khi Bước 5 đạt |
| 7 · Mở rộng | Vùng đồng quê, tài khoản, bày trận quái, sàn diễn |

**Tình trạng 24/12/2026:** Bước 1 còn thiếu phép thử trên điện thoại thật (hoãn, làm bản PC trước). Bước 2 xong phần máy: 12 cún nằm trong khoảng cho phép, không ai kẹt quá 2 ngày trong mô phỏng, xem [BALANCE](BALANCE.md) cho các chỗ còn lệch. Bước 3 chơi được đủ 20 màn trên PC, động tác đánh, trúng đòn, ngã làm bằng code; đã có [atlas riêng cho Cóc Tía](../art/source/coc-tia-v01/README.md), kiểm import/màn 19–20 trên Linux; chưa duyệt hình trong viewport và chưa đo độ mượt mới. **Quyết định của chủ dự án, 24/12/2026 14:47 ICT:** bắt đầu phát triển Bước 4 mà không đợi Cổng A; không đánh dấu Cổng A đạt. Chưa đo trên 10–15 người chơi lạ. Phép thử và ngưỡng trong [phiếu A](PLAYTEST_A.md) giữ nguyên. Quyết định này không cấp quyền phát hành công khai hay thay phép đo máy thật.

**Biên bản kỹ thuật cuối 24/12/2026:** 60/60 màn chiến dịch + 30 tầng Tháp, 12 mã cún với lịch nhận, native Trùm tuần, Nhiệm vụ ngày, đổi Xu/Bánh thưởng, đoạn kết và lựa chọn Việt/Anh; 55/55 tệp test Godot Linux. Xem [bàn giao](HANDOFF.md) và [bằng chứng từng gói](qa/step4). Giá đổi và nhịp chơi chưa cân bằng theo người thật; hình/nền một số chương là tạm. Không thay điều kiện Cổng A, kiểm thiết bị hoặc quyền công bố. English kiểm các tuyến chính, không tuyên bố đã dịch mọi copy.

[Đường đi sau màn 60: quái từng vùng, phòng tuyến quỹ đạo và kết truyện](ROADMAP_SPACE_2026-12-24.md) có mẫu native Đồng nước 61–63 với dòng nước, giữ cọc và trùm Lươn Mang Lưới báo cột lướt; Đô thị có mẫu native 64–66 với luật đèn, giữ cọc và Nhện Cáp phóng điện theo đoạn đã báo trước. Liên vùng Việt Nam có mẫu native 67–69 với gió báo hàng/hướng trước khi đẩy ngang, giữ cọc và Cá Đuối Mùa Gió. Mạng tiếp sức thế giới có mẫu native70–72 luật giáp gương, giữ cọc và Cự Giáp Cực Quang; giữ thưởng mốc mỗi10. Phòng tuyến quỹ đạo có mẫu native73–75 kéo từ trường báo trước, giữ cọc và Kén Nhật Thực với vùng che. Không gian sâu đã có mẫu native76 Vườn bào tử: báo ô tách rồi chỉ sinh con trên ô trống một lần. Tiếp nối: 77 là màn giữ cọc, 78 là trùm hai pha và đoạn kết hữu hạn [đã kiểm qua native UI](qa/post60/zs/continuation/earned-75-to-78.log) trên nhánh tích hợp. Không mở màn 79. Phát triển bản Godot theo [từng gói Bước 4](ROADMAP_SPACE_2026-12-24.md#goi-buoc-4), ưu tiên gameplay trên Linux; thiếu tranh mới không chặn code.

## Điều chỉnh đã chốt · Các cún không đánh đồng loại

Người chơi lập đội **cún đồng minh**, không dùng chó làm đối thủ. Các trận Xóm nhỏ chuyển sang chống sinh vật không phải chó: từ sâu bọ, chuột, chim quấy phá tới quái đầm lầy và quái giả tưởng. Giữ bàn cờ, ATB, điều kiện thắng, tài nguyên, dữ liệu người chơi và mã stage hiện có; chỉ đổi đối thủ và cách diễn giải. Bộ chó đã chốt giữ cho đội đồng minh và thư viện. Những ví dụ bên dưới cho chó đánh chó ở bản cũ không còn là mục tiêu.

Lộ trình có thể mở rộng đến sinh vật ngoài hành tinh trong chương tương lai; prototype hiện tại không có chặng vũ trụ. Mục PvP bất đồng bộ mà hai đàn cún đánh nhau không còn là mục tiêu của P6. Nếu cần thử online, chỉ giữ các yêu cầu hạ tầng đã có như đồng hồ máy chủ và chống nhận thưởng trùng; chưa chốt một chế độ online thay thế.

## 1. Trải nghiệm cốt lõi

**Chốt phe của bản chơi 22/12/2026:** mọi cún đều là đồng đội hoặc cún để nuôi; không có cún địch. Cả hướng dẫn lẫn năm chặng đều là PvE. Mở ở xóm với chuột, bọ và quạ; qua bờ mương gặp cóc đầm, đốm lửa ma; cuối xóm gặp Hộ Vệ Đa Cổ. Đối thủ ngoài hành tinh dành cho giai đoạn vũ trụ sau này, không phải màn đã có. Các mockup cũ thể hiện hai đàn chó không còn là hướng dùng cho phe địch. Việc này không đổi ATB, đội hình năm cún, mục tiêu giữ cọc, phí hay thưởng.

Từ một chú chó cỏ ở xóm nhỏ Việt Nam, người chơi nuôi và chỉ huy một bầy năm con trên bàn cờ chiến thuật. Khi cả đàn đã có giáp vũ trụ, chú chó đầu tiên vẫn có thể đi đánh boss cuối nhờ được nuôi và huấn luyện đúng cách.

Bốn điều người chơi muốn giữ gồm gắn bó, sưu tập, xây đội hình và hành trình thành anh hùng. Câu 48 chưa xếp thứ tự. Đề xuất dùng câu hỏi “Đổi vị trí hoặc đổi một con có tạo ra cách thắng mới không?” để đánh giá chiến đấu, và “Người chơi còn muốn mang chú chó đầu tiên trở lại không?” để đánh giá tiến triển.

**Trọng tâm** — 70% chiến đấu, 30% chăm sóc. Người chơi là huấn luyện viên vô hình. Sân nhà có vài hành vi tự nhiên. Mỗi lần về nhà nên có ít nhất một quyết định hữu ích cho trận tới. Đo tỷ lệ thời gian trong phiên chơi bình thường sau hướng dẫn, loại thời gian treo máy.

**Giọng điệu** — Sự thiếu thốn, tranh đất và giông bão mang sắc thái sinh tồn. Tập tính chó tạo tiếng cười. Kỷ niệm với đàn chó tạo cảm xúc. Hội thoại ngắn, có thể bỏ qua. Chó choáng, bỏ chạy hoặc bị thương nhẹ, không già chết. ~~Thua mất một phần thức ăn và thể lực.~~ **Đã thay:** thua không mất cơm hay thể lực.

## 2. Những thay đổi so với bản đầu

| Quyết định từ JSON | Bỏ hoặc điều chỉnh trong bản cũ | Hệ quả |
|---|---|---|
| 7, 38, 41 · Dọc 9:16, top-down cả hai cảnh | Bỏ khung ngang 640×360 và đấu ngang | Duyệt ở kích thước điện thoại trước, dùng chuột để thử trên máy tính |
| 6–8, 13 và quyết định 49C | Ưu tiên xếp đội trước trận | ATB, Full Auto mặc định, ×1 / ×2 / ×4 |
| 14–20, 47 · Một chó ban đầu, ~~kho không giới hạn~~ (**Đã thay:** không làm kho vô hạn lúc ra mắt), thời gian thực | Bỏ giả định thoát game là dừng và mô phỏng sân quá sâu | Tách danh sách sở hữu, đội ra trận, chó đang hiện trong sân và khẩu phần |
| 26, 35–37 · Đồ mặc thấy được, giống chó dễ nhận ra | Hoãn vẽ hàng loạt | Thử giáp phủ toàn thân trên nhiều dáng chó ngay ở kích thước ô thật |
| 30–34 · Sản xuất, canh đất, sự kiện có thể diễn ra khi vắng mặt | Đưa một lãnh thổ có thu nhập vào bản chơi đầu | Tách quyền sở hữu đất khỏi sản lượng tạm thời để thử mức phạt |
| 40–45 · Mobile chính, PC và web, thương mại lâu dài | MVP thử cục bộ, không khóa khả năng online về sau | Lên kế hoạch riêng cho hạ tầng và quảng cáo. Ý định PvP hai đàn từ khảo sát cũ đã được thay bằng hướng PvE. |
| 44, 46, 48 · Bảo vệ Trái Đất rồi chơi tiếp | Không bắt buộc chinh phục cả thiên hà để xem kết | Đề xuất đánh trận cuối ở ngoài không gian, sau đó mở chế độ vô tận |

## 3. Phase 0 • Vẽ và bấm thử trước khi lập trình gameplay

Các kích thước, số lượng, tên và luật thử dưới đây là đề xuất. Duyệt bố cục, khả năng đọc và thao tác trước khi chốt thông số.

### Trình tự thực hiện v0.6

P0A–P0G là thứ tự công việc. Các mã P0-Fxx cũ vẫn dùng để tra cứu sản phẩm cần duyệt. P0-F01 tách thành A, B và C. Các mốc sau P0A là kế hoạch.

| Mốc | Phạm vi | Bằng chứng để chuyển bước |
|---|---|---|
| P0A • Chuẩn bị | [Art Bible](ART_BIBLE.md), [9 skill và quy trình](ASSET_PIPELINE.md), [hướng dẫn UI](UI_UX_GUIDE.md), [sổ asset](ASSET_CATALOG.md) | Khung tài liệu liên kết được, từng skill có đầu vào, quy trình và cách kiểm tra. Chưa sản xuất hình |
| P0A.5 • Trải nghiệm người chơi | [Luồng mở game, sân nhiều cún và thử sản xuất](PLAYER_JOURNEY.md) | Bản bấm thử đầu tiên và một sprite mẫu có nguồn, kiểm tra ở sân 1/5/10 cún. Nếu chưa đạt thì sửa trước khi nhân rộng |
| P0B • Khám phá | F01A–C, thử lưới và HUD F03–04 | Có các phương án so sánh ở cỡ thật, phản hồi chọn hướng và ghi nhận thử thao tác một tay |
| P0C • Chốt phong cách | F02, mẫu đeo đồ và thử chuyển động sớm của F11 | Ghi quyết định của chủ dự án, hình mẫu và ngoại lệ vào Art Bible. Cập nhật skill theo mẫu đã duyệt |
| P0D • Bộ UI | F10, nút menu, icon và trạng thái trong UI Gallery | Đọc được ở cỡ nhỏ, nhận biết được trạng thái và dùng chung được trên nhiều màn |
| P0E • Mockup | Hoàn thiện F04–09 bằng bộ UI | Sáu màn cốt lõi nhất quán, có cả trạng thái thiếu tài nguyên và thua |
| P0F • Prototype | F12, HTML dùng dữ liệu giả | Người thử tự đi hết luồng thắng, thua và trở lại sau khi vắng mặt trên điện thoại |
| P0G • Kiểm chứng sản xuất | F11, thử xuất và kiểm tra một bộ mẫu nhỏ | Tái tạo được từ nguồn, ghép đồ và chuyển động đúng, có kết quả QA. Quyết định phạm vi sản xuất riêng trước khi nhân rộng |

### P0B • So sánh phong cách trong bố cục đã thử ở P0A.5

Dùng lại nền, luồng thao tác và kích thước đã thử. Nếu một phương án thay đổi dáng, góc hoặc số lớp, thử lại trên mẫu nhỏ trước khi triển khai F02.

1. **F01A** — Cùng một chó cỏ vàng, tai dựng, đuôi cong, vòng cổ đỏ. So sánh retro, dễ thương, chi tiết và hoạt hình giàu biểu cảm. Giữ tư thế, góc và kích thước hiển thị giống nhau.
2. **F01B** — Trên hướng được chọn, thử mật độ pixel, tỷ lệ, góc vẽ và kích thước riêng từng biến. Xem cả bản phóng và bản trong ô thật. Chưa cần vẽ mọi tư thế cho cả bốn hướng.
3. **F01C** — Ghép ba bảng phong cách theo [Art Bible](ART_BIBLE.md) và ba ảnh sân phơi tương ứng. Dùng lại cùng mẫu chó cỏ để kiểm tra khả năng phối với UI và môi trường.

### P0-F01C • Sân phơi

**Đầu ra màn hình** — Ba ảnh tĩnh dọc 9:16 để xem riêng trên điện thoại và một bảng đặt cạnh nhau. Dùng chung cảnh sân phơi có hàng rào tre, sân gạch và cây chuối. Giữ nguyên vị trí 5 cún đồng minh và 5 sinh vật đối thủ, ba cọc đánh dấu, một chó đang được chọn, một chó ít máu và hàng năm chân dung. Dùng cùng trạng thái trận và cùng cỡ chữ. Chưa cần code hay vẽ đủ bộ sprite.

| Bản thử | Chỉ thay cách thể hiện hình ảnh |
|---|---|
| A · Sân quê | Màu đất ấm, nét mềm, ít chi tiết nền |
| B · Hài hước | Biểu cảm phóng đại, mảng màu tươi, dáng chó dễ phân biệt |
| C · Chiến thuật | Nền giảm tương phản, viền phe rõ, trạng thái và cọc nổi bật |

Tạm dùng lưới 6×7 nhìn thẳng từ trên xuống và vẽ chó nghiêng 3/4 cho cả ba ảnh để dễ so sánh phong cách. Sau khi chọn phong cách, thử hai dáng chó tương phản ở kích thước ô thật, mỗi dáng có bản nhìn thẳng từ trên và bản nghiêng 3/4. Chỉ đổi phép chiếu cả bàn sang isometric nếu quyết định thử riêng bố cục đó. Kích thước bàn cờ chỉ được chọn sau P0-F03.

**Cách duyệt** — Xem từng ảnh ở kích thước điện thoại, không phóng to. Chỉ ra chó đang chọn, đồng đội ít máu và cọc đối thủ đang giữ. Ghi lại chỗ nhầm trước khi chọn phong cách. Có thể chọn chó ở bản này và HUD ở bản khác. Nếu cả ba đều khó đọc, sửa độ tương phản và mật độ chi tiết rồi thử lại.

### Sáu màn hình cần duyệt

| Màn hình | Hình ảnh cần thấy | Việc người thử phải làm được |
|---|---|---|
| Sân nhà | Sân gạch, mái tôn, cây chuối, bát cơm, chó cỏ. Một, năm và thử tải mười chó, thêm tình huống kho lớn | Nhận ra ai đói, cho ăn cả đàn và vào bản đồ |
| Hồ sơ chó | Tên riêng, giống, tính cách, con non và trưởng thành, kỹ năng bẩm sinh và học được | Giải thích vì sao mang con này vào trận, xem đồ đang mặc |
| Bản đồ xóm | Đất nhà, đất tranh chấp, sản lượng, vật phẩm có thể rớt, chó canh | Chọn mục tiêu vì phần thưởng, nhận ra nguy cơ khi rời game |
| Xếp đội | Kho có bộ lọc, năm vị trí, ô triển khai, thưởng theo giống, kích thước và vai trò | Thay một chó và thấy ngay hiệu ứng được hoặc mất |
| Trận đấu | Bàn cờ, HP, thanh ATB, nhật ký và tốc độ | Xếp đội, bấm Bắt đầu một lần và xem đến kết quả |
| Kết quả và trở về | Thắng, thua, thiếu thức ăn, thu nhập đất, đồ vừa nhận | Biết vì sao thắng thua, xem thay đổi tài nguyên, thử lại hoặc về sân |

Logo và menu chính có thể dùng bản đơn giản. Bắt đầu từ luồng mở game của P0A.5. Sau đó kiểm tra lại sân nhà và HUD chiến đấu đông nhất. Prototype HTML dùng dữ liệu giả, gồm đường thắng, đường thua và quay lại sau khi vắng mặt.

### Câu hỏi phải kiểm chứng bằng hình

- Tính kích thước trên vùng còn lại sau khi trừ phần khuyết màn hình và thanh hệ thống. Với lề ngang 12 mỗi bên, cạnh ô vuông bằng `floor(min((rộng − 24) / số cột, cao × 0.60 / số hàng))`. Đo trong vùng bàn cờ thực tế nếu có thêm khung hoặc khe. Không kéo giãn ô.
- Ví dụ với vùng dùng được 360 × 640, bàn cờ cao tối đa 384. Lưới 6×7 dùng ô 54, lưới 5×6 dùng ô 64. Với 320 × 568, hai giá trị là 48 và 56. Căn giữa phần còn dư. Đây là đơn vị UI, kích thước sprite được thử riêng.
- Thử vùng thông tin trên cùng 8%, bàn cờ 60%, điều khiển dưới 32%. Đặt tốc độ, tạm dừng và tiếp tục trong tầm ngón cái.
- Kiểm tra 5 đấu 5 với máu thấp, hồi chiêu, mục tiêu bị che, hiệu ứng mưa và chó đứng cạnh nhau. Dùng cả viền, hình và màu để phân biệt phe. Giảm số sát thương đồng thời nếu che ô.
- Vẽ năm dáng thử, chẳng hạn chó cỏ, Corgi, Phú Quốc, Husky và Chihuahua. Thử con non và trưởng thành. Làm kỹ hai dáng trái ngược với mũ, vòng cổ và bộ giáp đầy đủ. Nhìn từ trên vẫn phải đọc được tai, mõm, lưng và đuôi. Thử hướng quay, chạy, cắn và đánh dấu trước khi nhân số lượng.
- Giữ nguyên vị trí và nghĩa của nút khi đổi giao diện gỗ sang hologram. Dùng chữ tiếng Việt đủ dấu. Máy tính giữ khung dọc ở giữa, không ép kéo ngang. Không phụ thuộc rê chuột.
- Mời người thử chưa đọc tài liệu chọn đội, chiếm một điểm, thu thưởng và cho ăn mà không cần hướng dẫn miệng. Ghi lại chỗ bấm nhầm, bỏ sót và thao tác phải đổi tay. Chỉ chốt bộ asset sau lượt thử này.

### Thử thao tác từ P0-F03 và P0-F04

**Bản thử hiện có:** [So sánh bàn cờ](../prototypes/p0a5-04/compare/index.html) là nhánh thao tác riêng trong Cài đặt. [Biên bản P0B](P0B_GRID_COMPARE.md) tách kết quả trình duyệt khỏi đo một tay trên điện thoại. Chưa chốt lưới, chưa thay luật Xóm nhỏ và chưa hoàn tất P0B.

So sánh xếp đội ở lưới 5×6 và 6×7. Chạm một chó rồi chạm ô trống hoặc đồng đội để đổi chỗ. Ghi số lần chọn nhầm, đổi tay và vị trí khó thấy. Sau Bắt đầu, kiểm tra trận tự kết thúc mà không cần chạm. Thử đổi tốc độ và tạm dừng giữa lượt.

### Danh mục sản phẩm P0 theo mã

| Mã | Sản phẩm cần duyệt |
|---|---|
| P0-F01 | A · chó cỏ, B · tỷ lệ và góc vẽ, C · bảng phong cách và cảnh 9:16 |
| P0-F02 | Năm giống chó ở hai độ tuổi |
| P0-F03 | So sánh bàn cờ 5×6 và 6×7 bằng bản bấm thử |
| P0-F04 | HUD 5v5 đông nhất, thử thanh ATB, tốc độ và tạm dừng |
| P0-F05 | Sân nhà Việt Nam |
| P0-F06 | Hồ sơ, chăm sóc và trang bị |
| P0-F07 | Bản đồ lãnh thổ |
| P0-F08 | Xếp đội hình và xem thưởng phối hợp |
| P0-F09 | Kết quả, chi phí và phần thưởng |
| P0-F10 | Bộ chữ, màu, biểu tượng, nút và hộp thoại |
| P0-F11 | Thử chuyển động và ghép lớp trang bị |
| P0-F12 | Prototype HTML bấm được trên điện thoại |

## 4. Trận mẫu được đề xuất • Giành lại sân phơi

**Mục tiêu thử** — Giữ hai trong ba điểm mùi hương đủ 20 giây cộng dồn trong trận 90 giây. Cho phép thắng dù đối phương còn đủ quân. Đây là một stage giữa bản demo, không phải trận đầu tiên của chó con.

**Luật tạm để kiểm thử ở P2** — Mỗi phe có đồng hồ riêng. Cọc đang tranh chấp không tính cho bên nào. Đồng hồ chỉ chạy khi phe đó giữ ít nhất hai cọc, dừng mà không mất số giây đã tích lũy khi mất ưu thế. Đạt 20 giây thì thắng ngay. Khi hết 90 giây, xét mốc 20 giây trước, sau đó so thời gian tích lũy. Nếu bằng nhau thì hòa, cho thử lại miễn phí. Hiển thị cả hai đồng hồ và trạng thái cọc.

1. Trước trận, người chơi thấy phần thưởng là nguồn cơm và cơ hội rớt vòng cổ. Đặt chó cỏ ở trung tâm, một con chạy nhanh ở cánh, một con giữ điểm. Hai vị trí còn lại tùy người chơi.
2. Đàn cún đánh dấu cọc bằng mùi. Sinh vật đối thủ có thể tranh lại cọc. Biểu tượng trên cọc thể hiện chủ sở hữu và thời gian đang chiếm. Thử cho phép gián đoạn bằng sủa hoặc đẩy.
3. Đội mạnh dồn vào giữa có thể để hở hai cánh. Thử lại cùng đối thủ và cùng điều kiện, chỉ đổi vị trí ban đầu. Nếu chỉ tăng sức mạnh mới thắng, cần sửa luật và AI.
4. Thắng mở sản lượng và bảng rớt đồ. ~~Thua hiển thị chi phí trước khi thử lại. Nếu cạn thức ăn, đề xuất nhiệm vụ kiếm cơm miễn phí để tránh kẹt tiến trình.~~ **Đã thay:** đánh lại miễn phí. Cơm chỉ dùng để lên cấp.

### Quyết định 49C • ATB và Full Auto mặc định

Người chơi xếp đội trước trận. Sau một lần bấm Bắt đầu, cả hai phe tự chọn mục tiêu, di chuyển và dùng kỹ năng đến khi có kết quả. Không yêu cầu xác nhận từng lượt. Điều khiển tay và bán tự động nằm ngoài bản thử này.

- Mỗi đơn vị còn chiến đấu có thanh hành động độc lập tích theo Speed. Đầy thanh thì hành động và tiêu hao một lượt. Đơn vị nhanh có thể đi nhiều lần hơn. Nếu cùng thời điểm, dùng thứ tự ID ổn định. Bỏ qua đơn vị đã rời trận.
- Mặc định ×1, chuyển ngay ×2 hoặc ×4 kể cả khi trận đang chạy. Tạm dừng giữ nguyên trạng thái. Xử lý cùng chuỗi sự kiện theo thời gian mô phỏng ở mọi tốc độ. Không nhân sát thương, thay thứ tự hay đổi thưởng.
- P0A.5-01 thử 5v5 ở Sân phơi với bốn đồng đội mượn, thắng khi loại hết đối phương. Giữ nguyên một chó sở hữu ban đầu. Đây là bài thử nhịp xem trận và xếp đội. Kịch bản ba cọc phía trên dành cho P2, thời gian giữ cọc cũng tính theo đồng hồ mô phỏng.
- Kiểm tra cùng đội hình ở cả ba tốc độ, so từng hành động, HP cuối, kết quả và thưởng. Thay đội hình phải ảnh hưởng tiếp cận mục tiêu. Thử thua, xếp lại, chơi lại và nhận thưởng một lần.

**Độ sâu về sau** — Sau hai mục tiêu hạ địch và giữ điểm, thêm phá căn cứ, sống sót, hộ tống và bảo vệ. Thêm địa hình, ngày đêm và thời tiết từng bước. Khi đưa một tập tính thật vào thiết kế, lưu nguồn tham khảo riêng và đánh dấu phần nào được phóng đại vì hài hước. Giống tạo thiên hướng, cá thể cùng giống vẫn có tính cách và chỉ số riêng.

## 5. Nuôi đàn, tài nguyên và thời gian vắng mặt

- Nhận chó qua cứu hộ, cửa hàng, nhiệm vụ và thu phục. Mỗi trận tối đa năm chó. ~~Nuôi nhiều cá thể cùng giống. Kho sở hữu không giới hạn theo thiết kế.~~ **Đã thay:** ra mắt với 12 cún, hai con cùng giống để bản sau. Dùng tìm kiếm, lọc và đánh dấu yêu thích từ sớm.
- Tăng trưởng dựa trên ngày trong game, dinh dưỡng và huấn luyện. Thời gian thật khi offline dùng cho ăn và sản xuất. Chưa suy ra rằng chỉ cần chờ offline là chó trưởng thành. Lai giống để sau.
- ~~Đề xuất tự cho ăn theo nhóm đang hoạt động và canh đất. Chó trong kho nghỉ miễn phí. Cần duyệt vì sẽ thay đổi giá trị của thức ăn. Nếu muốn mọi chó đều ăn, thử bảng chi phí ở 5, 50 và 200 con trước khi quyết định.~~ **Đã thay:** không có khẩu phần. Cơm chỉ dùng để lên cấp.
- ~~Không chết vì thiếu thức ăn. Khi cạn kho, thử tạm dừng thưởng tăng trưởng. Hiển thị lượng tiêu thụ, thời gian còn đủ và chế độ chăm riêng hoặc hàng loạt.~~ **Đã thay:** không có đói, cún không yếu đi.
- Công trình ở vị trí cố định. Đất mở nguồn nguyên liệu, công trình, giống chó và cơ hội rớt trang bị. Thử hiển thị trước và sau khi chiếm. Cần phân biệt mở một món mới với tăng xác suất của món đã có.
- ~~Câu 31 chọn cả C và D. Tạm hiểu chỉ sự kiện đặc biệt mới có thể đánh đất khi offline. Đề xuất báo trước, bảo vệ sân nhà và cho cơ hội tái chiếm. Thử hai hậu quả là mất đất thật hoặc ngưng sản lượng tới khi phản công. Chưa chọn thay người chơi.~~ **Đã thay:** đất bị đánh khi vắng nhà thành trận thưởng tự chọn, không mất đất.
- Khi trở lại, hiển thị một bảng thu chi gồm thời gian vắng, lượng ăn, sản lượng, biến động đất và lý do. Kiểm thử mở lại hai lần, chỉnh lùi giờ máy, cạn kho, đội canh trùng đội xuất trận. Không cộng trùng thu nhập hoặc trừ trùng khẩu phần.

## 6. Roadmap và điều kiện kiểm chứng

**Đã thay** thứ tự P0–P11 bằng Bước 0–7 ở đầu tài liệu. Bảng dưới giữ để tra cứu lịch sử và ý tưởng.

| Phase | Phạm vi đề xuất | Kết quả cần thấy |
|---|---|---|
| P0 • Hình ảnh và UX | P0A–G, từ khung hình ảnh đến bộ mẫu kiểm chứng và prototype sáu màn | Duyệt hình ảnh, thao tác một tay trên điện thoại thật và khả năng làm lại bộ mẫu |
| P1 • Khung Godot | Dựng UI đã duyệt với dữ liệu giả, chuột và cảm ứng | Windows/Linux chạy được, thử web và điện thoại sớm, kiểm tra chữ và vùng chạm |
| P2 • Chiến đấu | Năm chó mẫu, AI, ATB tự động, hạ địch và giữ điểm | Cùng sức mạnh có thể đổi kết quả nhờ xếp đội. Đọc được trận đông và lý do thua |
| P3 • Nuôi và mở đội | Bắt đầu một chó, cho ăn, huấn luyện, tính cách, tuyển thêm, lưu và tải | Đi từ một tới năm chó. Chó đầu tiên tiếp tục hữu dụng. Tự cho ăn khi vắng hoạt động đúng |
| P4 • MVP xóm nhỏ | Sáu chó có thể sở hữu để chọn năm, ba vùng, năm stage gồm một boss, 10 món trang bị mẫu, một nguồn thu đất | Chơi trọn 15–25 phút, có thắng, thua, đổi đội, tái đấu, về nhà và tiếp tục từ bản lưu |
| P5 • Kinh tế và nội dung | Thêm nguồn thức ăn, canh đất, sự kiện, thời tiết, thêm mục tiêu, trang bị nhiều lớp | Thử kinh tế với đàn lớn. Người chơi quay lại hiểu được diễn biến khi vắng |
| P6 • Thử dịch vụ online | Hạ tầng đề xuất: xác thực kết quả, thời gian máy chủ, phần thưởng. Bỏ mục PvP hai đàn cún; chưa chốt chế độ online thay thế. Quảng cáo tự nguyện là đề xuất riêng | Tải lại không nhận thưởng hai lần. Không xem quảng cáo vẫn qua được nội dung |
| P7 • Nông thôn | Mở rộng xóm và đồng quê | Thử đội hình khác nhau theo địa hình |
| P8 • Đô thị | Thị trấn và thành phố | Mở mục tiêu chiến đấu và nguồn tiếp tế mới |
| P9 • Thế giới | Quốc gia, châu lục và thế giới | Các giống mới tạo lựa chọn chiến thuật riêng |
| P10 • Vũ trụ | Chiến dịch bảo vệ Trái Đất | Chó cỏ được nuôi tốt vẫn có vai trò cuối game |
| P11 • Vô tận | Thử thách sau chiến dịch | Tiếp tục sử dụng đàn chó cũ sau khi xem kết |

**Đo thời lượng trước khi mở rộng nội dung** — Đo riêng thời gian giao chiến từ lúc bắt đầu đến kết quả, thời gian xếp đội, chăm sóc và thời gian ở các màn khác. Tính cả trận tái đấu thực tế, tách hướng dẫn, tải, tạm dừng và treo máy. Báo tỷ trọng giao chiến trên tổng thời gian hoạt động sau hướng dẫn và báo riêng thời lượng toàn phiên. Nếu 15–25 phút đều là thời gian hoạt động, 70% tương ứng 10,5–17,5 phút giao chiến. Năm trận 90 giây chỉ đạt tối đa 7,5 phút nếu mỗi trận chơi một lần. Mốc 90 giây chỉ áp dụng cho trận mẫu. Đo một vòng rồi điều chỉnh mục tiêu thời lượng hoặc số trận, tránh ép người chơi thua hoặc lặp màn để đạt tỷ lệ.

Các con số MVP là ngân sách nội dung thử nghiệm, chưa phải cam kết phát hành. Có thể dùng năm giống và sáu cá thể để thử ngay hai con cùng giống khác tính cách. Chưa đưa PvP thật, quảng cáo, lai giống, hàng trăm giống hay chiến dịch vũ trụ vào MVP. Không đưa đội phòng thủ là đàn chó đối thủ vào P4.

## 7. Công nghệ đề xuất

- **Thiết kế** — Aseprite cho sprite, HTML/CSS/JS cho prototype cảm ứng. Figma hoặc Stitch tùy nhu cầu. Duyệt hình trong đúng kích thước chiến trường.
- **Game** — Godot 4.8 (đã chốt) và GDScript có kiểu. Thử renderer Compatibility sớm trên Windows, Linux, web và thiết bị di động. Tách nền pixel khỏi UI để chữ và vùng chạm không bị bó theo lưới pixel.
- **Mô phỏng** — Tách trạng thái ô, luật, AI và đồng hồ khỏi hiển thị. Lưu phiên bản luật, đội hình, chỉ số tại thời điểm vào trận, hạt giống ngẫu nhiên và lệnh theo nhịp mô phỏng. So kết quả phát lại giữa các bản build trước khi thử xác thực qua máy chủ.
- **Dữ liệu** — Tách giống, cá thể, ngoại hình, trang bị, kỹ năng, stage và bảng thưởng. Bản lưu có phiên bản. Dùng thời gian máy cục bộ cho thử nghiệm. Khi có phần thưởng cạnh tranh, chuyển quyền quyết định thời gian, kết quả và phát thưởng sang máy chủ.
- **Phân phối** — Mobile là chuẩn UX. Windows và Linux là nơi thử đầu tiên. Web dùng để chia sẻ nhanh. Chưa chốt thứ tự ra mắt Android, iOS và PC. Kiểm tra hiệu năng trên máy thật trước khi vẽ hàng loạt.

## 8. Các quyết định còn mở

Các lựa chọn dưới đây chưa được duyệt. Mã câu nối tiếp bộ khảo sát ban đầu.

| Câu | Quyết định | Phương án thử trước |
|---|---|---|
| 50 | ~~Chó nghỉ trong kho có tiêu thụ thức ăn không?~~ | **Đã thay:** không có khẩu phần |
| 51 | ~~Bị đánh khi vắng mặt sẽ mất đất, sản lượng hay tài nguyên?~~ | **Đã chốt:** không mất gì, thành trận thưởng tự chọn |
| 52 | Điều khiển khi PvP | Không áp dụng cho hướng PvE hiện tại; chưa chốt hướng online thay thế |
| 53 | Giữ lưới nhìn từ trên với sprite thẳng hoặc nghiêng 3/4, hay thử cả bàn isometric? | Thử góc nghiêng 3/4 để nhìn rõ mặt và thân |
| 54 | Vào game sẽ thấy sân nhà, menu, bản đồ hay đội hình? | Mở thẳng sân nhà có HUD |

### Khi nào cần quyết định?

- **P0-F01 → F02** — Duyệt phong cách và góc nhìn (53) trước khi nhân rộng các dáng chó.
- **P0A.5, P0-F04 và F12** — Thử điểm vào game (54) ngay ở P0A.5, thử khả năng đọc lượt ATB và đổi tốc độ ở F04 rồi kiểm tra lại cả hai ở F12. Kiểm tra lại nhịp bằng trận thật ở P2.
- **P3, P5, P6** — Khẩu phần (50) và mất đất (51) đã chốt ở trên. Còn phạm vi hạ tầng online; câu PvP (52) không còn là gate của hướng PvE.
