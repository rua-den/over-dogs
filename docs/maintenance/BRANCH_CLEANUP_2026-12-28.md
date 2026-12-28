# Dọn nhánh OverDogs · 28/12/2026

[Danh sách 197 nhánh tại mốc kiểm kê](branch-audit-2026-12-28.csv) · [Kho nguồn mỹ thuật](../../art/archive/README.md) · [Bằng chứng patch028](../qa/patch028/README.md)

Kiểm kê bắt đầu ở main `9a173848`, 197 đầu nhánh và 1.008 commit. 92 nhánh khác main là tổ tiên trực tiếp hoặc gián tiếp của main; 12 nhánh phân kỳ có cây nội dung trùng một phiên bản trong lịch sử main. **Chỉ danh sách 92 nhánh đầu được phép dọn bằng script bên dưới.** Các nhánh trùng cây, tài liệu, mỹ thuật và bằng chứng không tự động được phép xoá. CSV là ảnh chụp lúc kiểm kê, không phải trạng thái GitHub hiện tại.

Patch028 đã fast-forward vào main ở `7c3ae9e6`; toàn bộ nội dung game được giữ nguyên trong commit lưu trữ. Nguồn duy nhất chưa được tích hợp không đồng nghĩa với nội dung nên phát hành: `feature/oc010-octant-contract` là bộ thử nghiệm trình diễn tám hướng, danh sách nhân vật áp dụng còn trống; `qa/foe-lead-bat-reuse-20261227` là thử nghiệm hình dơi đã bị từ chối. Không gộp code/cấu hình cũ của hai nhánh đó vào game. Các PR thử lỗi Web #57, #58 và #60 không đạt; #61 chỉ ghi chẩn đoán; cách sửa thực tế của #59/#62 đã có trên main. #56 là đề xuất tài liệu trước khi C13 và Đốm được triển khai.

## Chạy trên bản clone của chủ repo
Dùng Git và Windows PowerShell 5.1+ / PowerShell 7. **Không cần cài hay đăng nhập GitHub CLI (`gh`).** Script đọc REST công khai của GitHub để kiểm tra repo, toàn bộ danh sách nhánh/SHA/protection và PR mở qua phân trang; không dùng token. Git tự dùng cơ chế xác thực push mà máy chủ repo đã thiết lập. Đảm bảo đang ở repo `rua-den/over-dogs`, đang ở main và đã lấy phiên bản script mới nhất. [Script kiểm tra/xoá 92 nhánh](../../tools/maintenance/cleanup-overdogs-92.ps1), SHA-256 `b3ab1122b070704cb2f89d32874c2041c1f691b019e37c4b4dcd5dc8f0da0a2e`.

```powershell
powershell.exe -NoProfile -File .\tools\maintenance\cleanup-overdogs-92.ps1
```

Lệnh mặc định chỉ liệt kê. Nếu đã kiểm tra đúng nhánh và đúng trạng thái, chủ repo mới chạy:

```powershell
powershell.exe -NoProfile -File .\tools\maintenance\cleanup-overdogs-92.ps1 -Execute
```

Script chỉ thao tác đúng các tên + SHA trong danh sách cố định, kiểm tra lại main, quan hệ tổ tiên, PR mở, nhánh được bảo vệ; chỉ `git push --delete` theo lease SHA chính xác và theo lô nguyên tử tối đa 10 nhánh. Quyền push được Git kiểm tại lúc thực thi. Khi tên/SHA đổi, có nhánh di động hoặc quyền không đủ, xem báo cáo thay vì dùng lệnh xoá hàng loạt khác. Tệp này không chứng nhận nhánh nào đã bị xoá khỏi GitHub.

REST công khai có giới hạn lượt đọc. Nếu API trả lỗi 403/429, không đủ dữ liệu bảo vệ hoặc thông tin khác với Git, script dừng an toàn; không bỏ qua kiểm tra để tiếp tục xoá. Nếu dùng PowerShell 7, có thể thay `powershell.exe` bằng `pwsh`. Đã kiểm parser PowerShell 7.4.6, REST thật chỉ đọc và chạy thử luồng xóa trên mô phỏng cách ly; chưa chạy xoá thật. Windows PowerShell 5.1 chưa được thử trực tiếp.
