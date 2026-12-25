# Kiểm tra trên Android

Trạng thái ngày 2026-12-24: **đã xuất được APK debug arm64, đã mở được trên máy ảo Android 14. Chưa chạy trên điện thoại thật nào.**

## Đã thấy trên máy ảo

- Cài được, mở được, danh sách màn hiện đúng, chữ tiếng Việt đủ dấu.
- Chạm mở được màn Ngõ tre, bàn cờ và 5 cún hiện đúng.
- **Chưa thử:** đánh hết một trận bằng tay, nút Back, chuyển app, tốc độ khung hình. Máy ảo phải dịch lệnh arm64 nên tốc độ của nó không nói gì về máy thật.
- Nhật ký có lỗi shader 3D khi máy ảo vẽ bằng CPU. Dùng card đồ họa của máy tính thì không thấy lỗi này. Game chỉ vẽ 2D.

## Còn thiếu

- Một điện thoại Android thật, và một máy dùng GPU Mali.

## Gói SDK mà Godot 4.8 cần

Theo [tài liệu export Android của Godot 4.8](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html):

| Gói | Phiên bản |
|---|---|
| `platform-tools` (có `adb`) | mới nhất |
| `build-tools` | 36.1.0 |
| `platforms` | android-36 |
| `cmdline-tools` | latest |
| `ndk` | 29.0.14206865 |
| `cmake` | 3.22.1 |

JDK: Godot khuyên dùng 17, bản cao hơn vẫn được hỗ trợ. JDK 21 đã xuất được APK.

Godot 4.8 đòi đúng `build-tools/36.1.0`. APK hiện tại xuất bằng `build-tools` 37.0.0 đặt dưới tên 36.1.0, vì bước xuất không Gradle chỉ dùng công cụ ký. NDK và CMake chỉ cần khi bật Gradle.

## Cài và build (người dùng tự làm, tự đọc và nhận giấy phép)

Cách dễ nhất: mở project bằng Godot 4.8, chọn **Project > Setup Android Build...**. Godot sẽ tải SDK và Java.

Cách làm tay (PowerShell, chạy tại thư mục repo):

1. Cài [Android CLI](https://developer.android.com/tools/agents/android-cli#install), rồi:

```powershell
android sdk install platform-tools build-tools/36.1.0 platforms/android-36 cmdline-tools/latest ndk/29.0.14206865 cmake/3.22.1
```

2. Tạo debug keystore. Khi được hỏi mật khẩu, dùng mật khẩu debug mặc định công khai của Android (đúng với ô `Debug Keystore Pass` trong Editor Settings). Keystore này chỉ để thử, không đưa vào repo.

```powershell
New-Item -ItemType Directory -Force "$env:APPDATA\Godot\keystores"
& "<thư mục JDK>\bin\keytool.exe" -genkeypair -v -keystore "$env:APPDATA\Godot\keystores\debug.keystore" -alias androiddebugkey -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
```

3. Trong **Editor > Editor Settings > Export > Android**:

- `Java SDK Path`: `<thư mục JDK>`
- `Android SDK Path`: `%LOCALAPPDATA%\Android\Sdk` (ghi đường dẫn đầy đủ)
- `Debug Keystore`: tệp vừa tạo, user `androiddebugkey`

4. Export:

```powershell
$godot = "<thư mục Godot>\Godot_v4.8-stable_win64_console.exe"
New-Item -ItemType Directory -Force build
& $godot --headless --path game --import
& $godot --headless --path game --export-debug "Android" ../build/overdogs-debug.apk
```

Không commit thư mục `build/`.

5. Cài lên điện thoại. Trên máy: bật Tùy chọn nhà phát triển và Gỡ lỗi USB, cắm cáp, chấp nhận hộp hỏi.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
& $adb install -r build\overdogs-debug.apk
& $adb shell monkey -p com.example.overdogs -c android.intent.category.LAUNCHER 1
```

`com.example.overdogs` là tên gói tạm. Đổi trước khi phát hành. APK chỉ có arm64-v8a, không xin quyền nào.

## Phiếu thử trên máy

Chỉ ghi dòng máy, GPU và phiên bản Android. Không ghi số serial, IMEI, email, tên người.

| Bước | Việc làm | Đạt khi |
|---|---|---|
| 1 | Cài và mở game | Vào được màn chọn, chữ tiếng Việt đủ dấu |
| 2 | Đánh một trận ở x1, x2, x4 | Không văng, không đứng hình |
| 3 | Màn chọn > **Đo máy (bản debug)** > 10 phút. Game tự đánh liên tục ở x4 | Không văng, máy không nóng bất thường |
| 4 | Đọc bảng kết quả hiện ra sau 10 phút | 95% khung <= 33 ms |
| 5 | Đóng hẳn rồi mở lại 20 lần, ở nhiều lúc khác nhau (giữa trận, ngay sau trận, lúc đang đổi đội hình) | Cả 20 lần mở được, đội hình, tốc độ, màn đã qua và số trận không lùi so với lần đã lưu xong |
| 6 | Bấm nút Back, chuyển app, khóa màn hình | Quay lại vẫn đúng |
| 7 | Làm lại bước 1 đến 6 trên máy GPU Mali | Như trên |

Đóng hẳn app ở bước 5:

```powershell
& $adb shell am force-stop com.example.overdogs
```

Ghi chú cho bước 4: kết quả cũng nằm trong `user://frame_report.txt`. Nút Đo máy chỉ có ở bản debug và không đụng vào bản lưu.

## Kết quả

Chưa có. Điền sau khi chạy thật.

| Ngày | Dòng máy | GPU | Android | Bản build | Bước 1-2 | 10 phút x4 | % khung <= 33 ms | Đóng/mở (đạt/20) | Bước 6 | Ghi chú |
|---|---|---|---|---|---|---|---|---|---|---|
| | | | | | | | | | | |
| | | Mali | | | | | | | | |

## Đã thử trên máy tính (không thay cho máy thật)

- Giết tiến trình đang lưu rồi mở lại trên Windows: 20/20 đạt, 174 lần lưu đã xác nhận.
- Chạy trận liên tục 50 giây, bỏ nhịp: 3116 trận, số đối tượng không tăng. Chỉ đo luật trận, không vẽ hình.
- Đo máy 1 phút trên một laptop Windows có card rời: 3.596 khung, 99,97% <= 33,3 ms, chậm nhất 140 ms (chưa rõ vì sao). **Đây là số máy tính, không nói gì về điện thoại.**
- **Chưa thử:** chạy 10 phút trên máy thật, thời gian khung, nhiệt, pin, GPU Mali, ghi tệp trên Android, mất điện đột ngột (game chưa ép ghi xuống đĩa bằng fsync).

Chạy lại:

```powershell
& $godot --headless --path game --script res://tests/test_save_store.gd
& $godot --headless --path game --script res://tests/tools/kill_restart.gd -- 20
& $godot --headless --path game --script res://tests/tools/soak.gd -- --seconds=50 --turbo
& $godot --headless --path game --script res://tests/tools/soak.gd -- --seconds=600 --speed=4
```

## Mua hàng trong app (chưa làm)

Plugin [godot-google-play-billing](https://github.com/godot-sdk-integrations/godot-google-play-billing/releases):

- Bản mới nhất: 3.3.0, dùng Google Play Billing Library 9.1.0.
- Ghi chú phát hành 3.3.0 không nêu phiên bản Godot. README nhánh `master` ghi hỗ trợ Godot 4.2 trở lên. Chưa thử với 4.8.
- Bắt buộc bật **Gradle build** (`gradle_build/use_gradle_build`). Preset hiện đang tắt.
