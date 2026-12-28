# Sáu boss đường dài: một pose báo đòn cho mỗi vùng

Đây là sáu **key pose concept**, chưa phải sprite động đã vẽ đủ frame, chưa có gameplay, không bật mở màn. Đối chiếu [roadmap](../../../docs/ROADMAP_SPACE_2026-12-24.md) và [6 quái thường](../foe-concepts-regions-v01/README.md).

![6 key pose boss](six-boss-windups-master.png)

| Vùng, boss (theo thứ tự trái → phải, trên → dưới) | Dấu nhìn thấy trước đòn | Phần bắt buộc vẽ/thử ở lượt production |
|---|---|---|
| Đồng quê · Lươn Mang Lưới | Hai mép vây lưới đưa lên rõ chữ V, thân còn cuộn. | Pha nghỉ phải cụp vây để tạo tương phản; thêm đường báo theo cột thật khi lướt, không chỉ đổi màu nước. |
| Đô thị · Nhện Cáp | Hai chân trước giang ra, căng một sợi ngang, phía dưới có khoảng trống lớn. | Dây mảnh hụt khi xem 48px; làm dày dây trong bản pixel thật, không chồng lên HP. |
| Liên vùng · Cá Đuối Mùa Gió | Một cánh dựng, cánh bên kia là thấp; hướng nghiêng chỉ vùng xoáy lệch. | Cần cặp pose trái/phải rõ, giữ đuôi trong ô, thử nhận hướng khi bỏ màu. |
| Thế giới · Cự Giáp Cực Quang | Mặt bên hở khi các tấm giáp xòe như bậc thang. | Tách mảng hở bằng khoảng âm, không dựa vào lõi vàng; cho quái quay hai hướng để lộ hai sườn. |
| Phòng tuyến quỹ đạo · Kén Nhật Thực | Hai cánh vuông dựng song song như màn trập trước khi khép. | Vẽ rõ hai cực mở/đóng; hiệu ứng trên ô bàn phải báo được hai hàng sắp khuất. Không dùng animation nhấp sáng thay dấu. |
| Không gian sâu · Mẫu Sào Tinh | Lõi nằm trong các phiến cánh hoa lệch lớp, lộ ra khi chuyển giáp. | Hai pha cần silhouette khác nhau hơn trạng thái hiện có. Đừng tính đã dạy được luật bằng một pose tĩnh. |

Tệp [48px màu](48px-color.png) và [48px mức xám](48px-gray.png) là thumbnail cắt theo ô 48×48 cho so sánh tư thế; **không phải ảnh chụp màn hình Godot**. File gốc, [prompt nguyên văn](prompt.txt), [hash và provenance](provenance.json) giữ trong kho. Sinh mới từ chữ; chỉ review kín, chưa chứng minh quyền phát hành/chưa có owner sign-off. Không đổi gameplay Gate A.
