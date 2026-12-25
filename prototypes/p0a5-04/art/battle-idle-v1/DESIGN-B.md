# Sáu bộ Idle thử nghiệm • nhóm B

Sáu atlas minh họa, chưa duyệt thành asset sản xuất. Bản xem 48 px giữ bốn góc **trước, trái, phải, sau**. Mỗi hướng có hai khung, canvas 256×512, cell 128×128 và điểm chân [64,119]. Thời gian là dữ liệu của catalog, không gắn với ATB. Nhóm này không tự thêm cún vào đội hình hoặc dùng làm phe đối thủ.

Nguồn: OpenAI ImageGen với hình dẫn xuất đang có trong repo, không dùng ảnh riêng của người chơi. Yêu cầu tạo: giữ giống, màu lông và dấu hiệu nhận diện; hai cột của bốn hướng, khung đứng tỉnh rồi thở/nhắm mắt/động nhẹ tai; giữ chân trụ, nền alpha, không bóng, lưới, chữ hay lật khung bằng code. Đóng gói crop về lưới, scale chung theo cá thể bằng nearest và đặt về điểm chân; không vẽ lại pose. Chớp mắt chỉ ~160 ms để cún không nhắm mắt gần nửa chu kỳ.

| ID | Tham chiếu trong repo | Khung 1/2 (ms) | SHA-256 ảnh nguồn trước khi đóng gói |
|---|---|---:|---|
| `dachshund` | [`dachshund-v2.webp`](../roster-v003/dachshund-v2.webp), [`dachshund.webp`](../run/dachshund.webp) | 1060/160 | `97ba2d2a84a16cb8150572ab5d716b53c6352eb4b0ed87c7c145dc1d58483d6f` |
| `pug` | [`pug-v2.webp`](../roster-v003/pug-v2.webp), [`pug.png`](../roster-v003/atlas/lab/pug.png) | 1060/160 | `bc4380b48e4892fc0e3fd681933a299fe4632107df1d4584cef34f42d05c1e99` |
| `phu-quoc` | [`phu-quoc-v3.webp`](../roster-v003/phu-quoc-v3.webp), [`phu-quoc.png`](../roster-v003/atlas/lab/phu-quoc.png) | 620/320 | `4faccfe63a96a27221d9d9e403a5bbe4d8b14404be83b9c65700252806b10283` |
| `poodle` | [`poodle-v2.webp`](../roster-v003/poodle-v2.webp) | 1060/160 | `af9bfed2787cc8b0079533d0c8714025822fcfeb93d97dc6453c0d97784df1c5` |
| `schnauzer` | [`schnauzer-v2.webp`](../roster-v003/schnauzer-v2.webp) | 620/320 | `afb3bf169a272b3064bd2f3a66cdfd2b3d12ef2b1294ffabebab7d056ef9a942` |
| `na` | [`na256.png`](../../../p0a5-03/na256.png) | 1060/160 | `178e1e582765211803af66cf79e1b17a9f93b63076cd90d8fa97d4d4259444fe` |

Xem `design-b-qa.json` cho SHA-256 PNG, kích thước, crop, chênh alpha giữa các khung, điểm chân và giá trị drift. Kết quả: 24/24 cặp khác pixel, phần chân thấp nhất lệch tối đa 1 px theo trục dọc giữa hai khung (0.375 px ở cỡ 48 px), tâm vùng chân lệch tối đa 2.14 px tại atlas (0.80 px ở cỡ 48 px). Các hướng trái/phải độc lập, không phải pixel đảo gương. Các con khác và kết quả import Godot do bộ kiểm tích hợp ghi riêng.
