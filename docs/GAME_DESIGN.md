# OverDogs • Số liệu thiết kế

[Kế hoạch](PLAN.md) · [Sổ quyền dùng](RIGHTS_LEDGER.md)

**Đây là số khởi điểm, lấy từ máy mô phỏng. Chưa có người chơi thật kiểm chứng.**

Chưa mô phỏng:

- Màn giữ cọc, luật sân, món ăn, bùa.
- Thu nhập từ tháp, giá xu.
- Vùng sau màn 60.
- Số chỉ thử trên 4 đội quái mẫu.

Bản chơi HTML và khung Godot hiện tại chưa dùng bộ số này. Đưa số vào game thuộc Bước 2.

## 1. Chỉ số cún

Bốn chỉ số:

- **Máu**, **Lực**, **Tốc** (đầy thanh nhanh hơn), **Tầm** (đánh xa mấy ô).
- Đòn đánh không có may rủi. Cùng đội hình thì cùng kết quả.

Bốn vai: Đỡ đòn, Cắn, Sủa xa, Hỗ trợ.

### 12 cún ở cấp 1

| Cún | Giống | Vai | Máu | Lực | Tốc | Tầm | Riêng |
|---|---|---|---:|---:|---:|---:|---|
| Vàng | Chó cỏ | Đỡ đòn | 180 | 27 | 109 | 1 | |
| Mực | Border Collie | Đỡ đòn | 200 | 26 | 94 | 1 | Giảm 12% sát thương |
| Tuyết | Samoyed | Đỡ đòn | 215 | 23 | 90 | 1 | Giảm 10% sát thương |
| Milo | Corgi Cardigan | Cắn | 165 | 29 | 117 | 1 | |
| Lạp Xưởng | Dachshund | Cắn | 140 | 25 | 104 | 2 | |
| Xoáy | Phú Quốc | Cắn | 155 | 31 | 112 | 1 | |
| Bắp | Golden | Sủa xa | 110 | 22 | 106 | 3 | |
| Đậu | Beagle | Sủa xa | 112 | 21 | 104 | 3 | |
| Xù | Poodle | Sủa xa | 118 | 23 | 107 | 3 | |
| Mây | Husky | Hỗ trợ | 185 | 27 | 98 | 1 | |
| Bánh Bao | Pug | Hỗ trợ | 155 | 24 | 103 | 2 | |
| Bông | Corgi Pembroke | Hỗ trợ | 145 | 24 | 108 | 1 | |

Tên Tuyết, Xù, Xoáy là đề xuất.

## 2. Chiêu

Chiêu tự dùng ở lượt thứ 3. Riêng Lạp Xưởng ở lượt thứ 4.

| Cún | Chiêu | Tác dụng | Cái giá |
|---|---|---|---|
| Vàng | Che bạn | Chạy tới bạn dưới nửa máu, dựng khiên và kéo quái về mình | Phải rời ô |
| Mực | Lùa bầy | Đẩy quái một ô vào giữa, lùi 45% thanh của nó | Có thể đẩy nhầm vào hàng sau |
| Tuyết | Ôm ấm | Hồi máu các bạn đứng sát | Đứng cụm thì dễ dính đòn quét |
| Milo | Cắn gót | 160% lực, lùi nửa thanh | Con quái đó quay sang đánh Milo |
| Lạp Xưởng | Đào hầm | Chui ra sau lưng con đánh xa, 190% lực | Ra đó một mình |
| Xoáy | Vồ | Nhảy vào con yếu nhất trong 4 ô, 190% lực, hạ được thì thêm 40% thanh | Dễ phá đội hình |
| Bắp | Sủa vang | Trúng cả quái bên cạnh. Hạ quái thì tha đồ về, hồi máu cho bạn yếu nhất | |
| Đậu | Đánh hơi | Con bị đánh dấu chịu thêm 20% sát thương từ cả đàn | |
| Xù | Làm trò | Hai con quái đứng xem, lùi 55% thanh | Lượt đó không gây sát thương |
| Mây | Hú | Bạn trong 2 ô được thêm 55% thanh | Quái gần đó nhắm vào Mây |
| Bánh Bao | Ngủ khì | Tiếng ngáy hồi máu mọi bạn trong 2 ô | Lượt đó không đánh |
| Bông | Chạy cuồng | Tạo khiên cho bạn trong 2 ô rồi vụt sang cánh kia | |

## 3. Luật trận

### Khắc chế, chỉ 3 luật

- Cắn gây thêm 25% lên chuột và cóc.
- Sủa xa gây thêm 25% lên quạ, dơi và ma.
- Bọ, cua và ốc có vỏ: đòn thường giảm 15%, chiêu gây sát thương đánh đủ.

### Chống khóa lượt

- Quái vừa bị lùi thanh mà chưa kịp đánh thì lần lùi sau chỉ còn một nửa.
- Khi nâng bậc chiêu, tiếng hú của Mây chỉ mạnh tới 130%.
- Đã thử các đội nhanh nhất: quái mất tối đa khoảng 23% lượt, không bị đứng im.

### Phối hợp đội

| Điều kiện | Thưởng cả đội |
|---|---|
| 2 Đỡ đòn | +10% máu |
| 2 Hỗ trợ | +8% máu |
| 2 Cắn | +8% lực |
| 3 Cắn | +13% lực |
| 2 Sủa xa | +8% lực |
| Đủ cả 4 vai | +6% máu và lực |

## 4. Cách mạnh lên

Có 4 thứ: cấp, sao, chiêu, ô đồ.

### Cấp 1–60

- Mỗi cấp +4% máu và lực gốc. Cấp 60 bằng 3,36 lần cấp 1.
- Lên từ cấp L tốn 40 × L cơm. Cơm chỉ dùng cho việc này.
- Cún mới vào ngang cấp con thứ năm, nên dùng được ngay.

### Sao 1–5

- Mỗi sao +15%. Năm sao bằng 1,6 lần.
- Tốn 10, 15, 25, 40 mảnh, tổng 90 mảnh mỗi cún.
- Mảnh kiếm từ màn tự chọn, nên muốn nuôi con nào thì nuôi con đó.
- "Bánh thưởng" từ tháp và trùm tuần dùng được cho mọi con. Không quay ngẫu nhiên.
- Vàng được tặng đủ mảnh lên 5 sao theo cốt truyện.
- Mỗi sao đổi vẻ ngoài: vòng cổ sáng hơn, viền chân dung, dáng ăn mừng.

### Bậc chiêu 1–4

- Mở ở cấp 10, 25 và 40. Hiệu lực thành 120%, 140%, 160%.
- Riêng Bông mỗi bậc chỉ +10%, vì khiên của nó quá mạnh ở cuối game.
- Riêng tiếng hú của Mây dừng ở 130%.

### Hạng cún: Quen, Khéo, Độc

Hạng nói về độ khó dùng, **không phải mạnh yếu**. Mọi hạng lên cùng số sao.

- Quen: Vàng, Mực, Milo, Bắp, Lạp Xưởng.
- Khéo: Bánh Bao, Đậu, Mây, Tuyết.
- Độc: Xoáy, Bông, Xù.

### Gắn bó 1–10

Tăng nhờ tắm, gãi, ném bóng. Mở chuyện riêng, dáng chụp ảnh, tính cách thứ hai. Không cộng sức mạnh.

### Ví dụ: Vàng

- Cấp 1: 180 máu, 27 lực.
- Cấp 60, 5 sao, chưa mặc đồ: khoảng 968 máu, 145 lực.
- Thêm đồ tối đa, chưa tính bộ: khoảng 1.400 máu, 210 lực, 122 tốc.

## 5. Đồ

### Bốn ô

- Vòng cổ tăng Lực. Áo tăng Máu. Khăn tăng mỗi thứ một nửa.
- Giày tăng Tốc, bằng 40% mức của ô khác.

### Ba bậc đồ

Thường +5%, Tốt +10%, Quý +15%.

### Nâng ô, không nâng món

- Mỗi ô có cấp 1–20, mỗi cấp +0,75%. Lên từ cấp L tốn L đá rèn.
- Đổi món không mất gì, nên thử cách ráp thoải mái. Không ghép đồ, không đập đồ.
- Tối đa: +45% máu, +45% lực, +12% tốc.

### 12 món, 3 bộ

Mười món đã có tranh trên 6 cún. Còn thiếu 2 áo.

| Bộ | 4 món | Thưởng 2 món | Thưởng 4 món |
|---|---|---|---|
| Canh Sân | Vòng thiếc, Đai giữ cổng, Giày da, Áo canh đồng | +10% máu | Lần đầu xuống dưới 40% máu thì có khiên bằng 12% máu |
| Chạy Đồng | Vòng cói, Khăn xanh, Giày chạy, Áo mưa (cần vẽ) | +9% tốc | Vào trận với nửa thanh đầy |
| Săn Đêm | Vòng đỏ, Khăn vải, Giày mềm, Áo da (cần vẽ) | +12% lực | Đòn đầu lên mỗi con quái +40% |

### Sáu cách ráp

Đủ 4 món của một bộ, hoặc 2+2. Cách tốt nhất theo mô phỏng (đo trước khi giảm bộ Chạy Đồng và thêm luật chống khóa lượt, phải đo lại ở Bước 2):

- **Canh Sân 4:** Vàng, Mực, Milo, Xoáy. Xoáy lao vào giữa nên cần sống lâu hơn cần đau.
- **Săn Đêm 4:** Lạp Xưởng, Bắp, Đậu, Xù, Bánh Bao.
- **Chạy Đồng 4:** Mây, để hú sớm.
- **Chạy Đồng 2 + Săn Đêm 2:** Bông. Bắp và Đậu dùng cũng gần bằng bộ tốt nhất.
- **Canh Sân 2 + Săn Đêm 2:** Tuyết, ngang với Săn Đêm 4.

Chọn đúng bộ thay vì sai bộ đổi được khoảng 5–10 điểm phần trăm tỉ lệ thắng cho một con.

### Bùa, mở ở màn 43

Một mệnh lệnh nhỏ cho cún: "Đợi con đỡ đòn đi trước", "Đánh con có vỏ trước", "Đánh con yếu nhất", "Giữ nguyên ô", "Để dành chiêu cho trùm", "Ở gần Vàng". Đổi miễn phí, không cộng chỉ số. Chưa mô phỏng.

### Cho người chơi thấy đồ có tác dụng

Cuối trận ghi, ví dụ, "Canh Sân đỡ 312 sát thương". Lưu được 3 kiểu ráp. Thua thì đổi rồi đánh lại ngay.

## 6. Cân bằng và đội mạnh

**Không có con nào mạnh nhất mọi nơi. Đó là chủ ý.**

- Thử mọi đội 5 con ở cùng sức mạnh: các đội có một con bất kỳ thắng trung bình 48–52%. Cuối game là 50–54%, Mây thấp nhất. Nhờ vậy không ai phải có cún mới mới thắng được.
- Con nào vượt trội hơn 10 điểm ở mọi loại trận thì phải chỉnh lại.

### Mạnh theo từng việc

- **Dứt điểm:** Xoáy. Mạnh nhất khi gặp trùm có vỏ như Cua Gốm.
- **Dọn đám đông và ma:** Bắp, rồi Đậu.
- **Chọc hàng sau:** Lạp Xưởng. Đứng đầu cùng Bắp khi đánh Hộ Vệ Đa Cổ.
- **Giữ đội sống:** Bông, rồi Tuyết.
- **Gánh trùm:** Vàng. Hạng nhì khi đánh Cua Gốm, yếu khi gặp nhiều quạ.

### Năm đội mạnh cuối game

Đo lại ngày 23/12/2026 theo luật chống khóa lượt và bậc chiêu mới, chưa mặc đồ. Đội trung bình thắng khoảng 50%.

| Đội | Thành viên | Tỉ lệ thắng |
|---|---|---:|
| Lùa rồi vồ | Vàng, Mực, Milo, Lạp Xưởng, Xoáy | 77% |
| Đàn săn | Vàng, Tuyết, Milo, Lạp Xưởng, Xoáy | 74% |
| Tường dày | Vàng, Mực, Tuyết, Lạp Xưởng, Xoáy | 65% |
| Vàng dẫn đàn | Vàng, Lạp Xưởng, Xoáy, Bông, Bắp | 63% |
| Ôm nhau bắn xa | Mực, Tuyết, Bánh Bao, Bắp, Đậu | 60% |

**Phải chỉnh ở Bước 2:** Vàng, Lạp Xưởng, Xoáy có mặt trong hầu hết đội mạnh. Đội xoay quanh Mây và Bông chỉ còn 50–55%.

Đội tệ nhất thắng 13%: Vàng, Mực, Tuyết, Bông, Xù, nhiều con đỡ mà thiếu con cắn.

**Xếp đội có nghĩa thật:** cùng sức mạnh, thế đứng tốt nhất chịu được quái mạnh hơn 15%. Thế tệ nhất chỉ chịu được quái yếu hơn 14%.

## 7. Nhịp mạnh lên và kinh tế

### Độ khó

- Màn 1–10: quái +5,5% mỗi màn. Từ màn 11: +3,5%. Màn trùm nhân thêm 1,1.
- Đã thử nhân 1,25 cho trùm: người chơi kẹt một chỗ 5–8 ngày. Giữ 1,1 thì chỗ kẹt dài nhất khoảng 3 ngày, trong lúc đó vẫn lên sao, lên chiêu.
- Thua thì màn hình nói rõ vì sao và gợi ý: đổi chỗ, đổi bộ đồ, hay nâng cấp.

### Bốn loại tiền

| Loại | Dùng để | Nguồn |
|---|---|---|
| Cơm | Lên cấp | Qua màn n lần đầu được 100 + 20 × n |
| Đá rèn | Nâng ô đồ | 40 mỗi ngày, thêm 10 mỗi màn mới |
| Mảnh cún | Lên sao | 8 mỗi ngày, thêm 10 mỗi trùm chương |
| Xu | Đổi mảnh, đá, mũ cơ bản ở cửa hàng | Nhiệm vụ ngày và tháp. Lượng xu và giá chưa cân |

### Nguồn thu lặp lại

- Đánh lại màn cũ được 30% thưởng, tính 10 trận đầu mỗi ngày.
- Rương vắng nhà và nhiệm vụ ngày cộng lại bằng 3 lần thưởng màn hiện tại.
- Đồ rơi cố định: mỗi màn mới một món. Màn 1–20 Thường, 21–40 Tốt, 41–60 Quý. Vừa đủ cho 5 cún.

### Nhịp với 20 trận mỗi ngày

| Ngày | Tới màn |
|---|---:|
| 1 | 14 |
| 3 | 24 |
| 7 | 39 |
| 14 | 51 |
| khoảng 25 | 60 |

- Khoảng trống dài nhất không có gì mới là 2 ngày.
- Chơi 10 trận thì xong khoảng ngày 29, có thể trống tới 4 ngày. Chơi 40 trận thì khoảng ngày 21.
- Lúc qua màn 60: khoảng cấp 40, 4 sao, ô đồ cấp 16. Nâng tối đa thì mạnh hơn màn 60 khoảng 1,35 lần, nên không ai bị kẹt cứng.
- Nhịp này nhạy: đổi 3,5% thành 4% có thể làm chậm khoảng hai tuần. Phải chỉnh lại bằng số liệu người chơi thật.

## 8. 60 màn, 6 chương

Trùm nhỏ ở màn 5 của chương, trùm lớn ở màn 10. Mỗi chương thêm một luật sân.

| Chương | Quái | Luật sân hoặc bài học | Trùm lớn |
|---|---|---|---|
| 1. Xóm nhỏ | Chuột, bọ, quạ | Học đứng trước, đứng sau, giữ cọc | Hộ Vệ Đa Cổ: quét ngang |
| 2. Bờ mương | Thêm cóc, đốm lửa ma | Ô nước đi chậm | Cóc Tía: gọi mưa |
| 3. Sân lò gốm | Thêm ốc bươu | Ô nóng mất máu | Cua Gốm: vỡ vỏ mới đau |
| 4. Kho thóc | Thêm dơi | Bao thóc chắn đường | Vua Chuột: gọi đàn |
| 5. Ruộng ngô | Thêm châu chấu, rắn nước | Bụi ngô che tầm nhìn | Bù Nhìn Rơm: dọa cún lùi lại |
| 6. Giếng cổ | Thêm cua đồng | Trời tối, tầm ngắn đi 1 | Thuồng Luồng |

- Sau khi thắng chương 6 có vệt sáng rơi xuống: mở lời cho vũ trụ.
- Đã có tranh: 5 loại quái, Hộ Vệ Đa Cổ, Cua Gốm. Cần vẽ: 5 loại quái, 4 trùm.

### Lịch nhận cún

Mỗi con có một chuyện cứu hộ ngắn.

| Khi nào | Cún |
|---|---|
| Màn 1–4 | Mực, Milo, Bắp, Lạp Xưởng |
| Màn 8 | Bánh Bao |
| Màn 20 | Đậu |
| Ngày chơi thứ 7 | Mây |
| Màn 40 | Xoáy |
| Màn 47 | Bông |
| Màn 52 | Xù |
| Tháp tầng 30 | Tuyết |

Vàng đi cùng từ đầu.

### Chế độ phụ

- **Tháp đèn:** 30 tầng, mở ở màn 20, 5 tầng đổi luật một lần. Không giới hạn lượt.
- **Trùm tuần:** mở ở màn 30. Mọi cún về cùng sức mạnh, cho mượn con còn thiếu.

### Sau màn 60

Đồng quê → thành phố → thế giới → vũ trụ → vô tận. Mỗi vùng thêm một bậc đồ và một luật sân. Số cho đoạn này chưa mô phỏng.

## 9. Điều kéo người chơi

Điểm chính là **tập tính chó thật**: Husky hú là cả đàn nhanh lên, Lạp Xưởng đào hầm ra sau lưng quái. Đồ, cấp và sao chỉ phục vụ điều đó.

### 10 phút đầu

| Phút | Việc |
|---|---|
| 0–1 | Đặt tên và cho Vàng ăn |
| 1–3 | Đội mượn, Vàng lao ra che bạn, rồi lên cấp lần đầu |
| 3–6 | Bốn cún lần lượt về đàn, mỗi con giải được một màn |
| 6–7 | Một trận chỉ thắng được khi đổi chỗ một con, không cần nâng cấp |
| 7–9 | Trùm nhỏ, mượn Mây để xem cả đàn hú |
| 9–10 | Chụp ảnh đàn, mở rương, thấy mục tiêu kế tiếp |

### Ngày 1 tới ngày 7, mỗi ngày mở một thứ

| Ngày | Mở |
|---|---|
| 1 | Đồ và bộ 2 món |
| 2 | Nhiệm vụ, đất canh |
| 3 | Đậu, tháp đèn |
| 4 | Bộ 4 món, trùm tuần |
| 5 | Lên sao |
| 6 | Tủ đồ |
| 7 | Mây |

### Tuần 2 tới tuần 4

- Ngày 8–14 vẫn có thứ mở thêm: bùa, đất thứ hai, tính cách thứ hai, Xoáy, Bông.
- Vài ngày một cún mới. Luật trùm đổi mỗi tuần. Kết mùa ở trùm chương 6.

### Chăm cún có ích cho trận (phần 30%)

- Mỗi lần về nhà chọn 1 trong 3 món cho cả đàn, dùng trong 5 trận: cháo (khiên 8% máu), cơm nắm (vào trận sẵn 20% thanh), xương hầm (chiêu đầu +20%). Miễn phí, chưa mô phỏng.
- Cún dự bị đi canh đất, mang đồ về.

### Việc nhỏ đáng làm

- Mỗi cún có một cảnh hài 5 giây, tắt tiếng và không cần chữ vẫn hiểu.
- Tập tính đó cũng thấy ở sân nhà, nên chơi với cún là học luôn cách dùng nó.
- Sổ cún có chuyện thật về từng giống. Một mục tiêu ghim trên màn hình.
- Ảnh đàn và đoạn trận ngắn để chia sẻ. Báo "rương đầy", chỉ khi người chơi bật.
- Nghỉ lâu quay lại có quà bắt kịp, không mất gì.
- Không quá một dòng tên chiêu trên màn hình cùng lúc.
- Chiêu của Mực, Đậu, Xù khó đọc trên màn hình nhỏ: cần mũi tên, dấu chân và dấu hỏi.
