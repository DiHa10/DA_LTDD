# Phát hành Pinmo lên Google Play

Thư mục này gồm:

- `chinh_sach_bao_mat.html`: trang chính sách quyền riêng tư (cần điền email rồi đăng lên một địa chỉ công khai).
- `feature_graphic_1024x500.png`: ảnh bìa cho trang cửa hàng.
- `screenshots/v5/`: ảnh màn hình của bản 1.1.0, cỡ 1080×2160 (tỉ lệ 2:1).
- Icon 512×512: `assets/logo/pinmo_play_512.png`.

## 1. Việc bạn phải tự làm

### 1.1. Tạo khóa ký (chỉ làm một lần, giữ kỹ)

Chạy lệnh này trong PowerShell. Lệnh sẽ hỏi mật khẩu, bạn tự đặt:

```powershell
keytool -genkey -v -keystore D:\keys\pinmo-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Mất file `.jks` hoặc quên mật khẩu thì không cập nhật app được nữa (trừ khi xin Google đặt lại khóa tải lên). Hãy sao lưu file này ở chỗ an toàn, **không** đưa lên git.

### 1.2. Tạo file `android/key.properties`

```
storePassword=<mật khẩu kho khóa>
keyPassword=<mật khẩu khóa>
keyAlias=upload
storeFile=D:/keys/pinmo-upload.jks
```

File này đã có trong `.gitignore`. Khi chưa có file này, bản release được ký bằng khóa debug. Bản đó chỉ dùng để chạy thử, Google Play không nhận.

### 1.3. Build gói AAB

```powershell
flutter build appbundle --release
```

Kết quả: `build\app\outputs\bundle\release\app-release.aab`. Mỗi lần nộp bản mới, tăng số sau dấu `+` trong `pubspec.yaml` (ví dụ `1.0.0+1` thành `1.0.1+2`).

### 1.4. Trên Play Console

1. Tạo ứng dụng: tên **Pinmo**, ngôn ngữ mặc định **Tiếng Việt**, loại **Ứng dụng**, **Miễn phí**.
2. Đăng `chinh_sach_bao_mat.html` lên một địa chỉ công khai (ví dụ GitHub Pages hoặc Google Sites). Điền email liên hệ vào trang trước khi đăng.
3. Điền các mục ở phần 2, 3, 4 bên dưới.
4. Tài khoản nhà phát triển cá nhân mới thường phải chạy **thử nghiệm kín với ít nhất 12 người trong 14 ngày** trước khi được phát hành chính thức. Hãy kiểm tra lại yêu cầu hiện tại trong Play Console.

### 1.5. Lưu ý về mã ứng dụng

Mã ứng dụng là `com.OT.pinmo`, có chữ hoa. Mã này hợp lệ nhưng ít gặp. Sau khi đăng lên Play thì **không đổi được nữa**. Nếu muốn đổi (ví dụ thành `com.ot.pinmo`), hãy đổi trong `android/app/build.gradle.kts` **trước** lần tải lên đầu tiên.

## 2. Nội dung trang cửa hàng (từ bản 1.1.0)

### Tiếng Việt

**Tên ứng dụng** (tối đa 30 ký tự):

```
Pinmo – Nhật ký du lịch
```

**Mô tả ngắn** (tối đa 80 ký tự):

```
Chụp ảnh, viết ghi chú, xem lại nhật ký theo ngày. Không cần đăng nhập.
```

**Mô tả đầy đủ:**

```
Pinmo giúp bạn giữ lại từng khoảnh khắc bằng một tấm ảnh và vài dòng ghi chú.

📸 CHỤP
Mở app là thấy máy ảnh. Zoom 1x, 1.5x, 2x, 3x, đổi camera trước và sau.

📝 GHI CHÚ
Chụp xong thì viết ghi chú rồi lưu vào nhật ký. Muốn viết lại thì sửa lúc nào cũng được.

📖 XEM LẠI
Ảnh và ghi chú xếp theo từng ngày. Lưu ảnh về máy khi bạn cần.

🔒 RIÊNG TƯ
Không cần đăng nhập, không cần mạng. Ảnh và ghi chú nằm trên máy của bạn. Không quảng cáo.
```

### Tiếng Anh

**Mô tả ngắn:**

```
Take a photo, write a note, look back day by day. No sign-in needed.
```

**Mô tả đầy đủ:**

```
Pinmo helps you keep each moment with a photo and a few lines of notes.

📸 CAPTURE
Open the app and the camera is ready. Zoom 1x, 1.5x, 2x, 3x and switch between front and back cameras.

📝 NOTE
Write a note after each shot and save it to your journal. You can edit it at any time.

📖 LOOK BACK
Photos and notes are sorted by day. Save a photo to your device whenever you need it.

🔒 PRIVATE
No sign-in, no internet needed. Your photos and notes stay on your device. No ads.
```

**Ghi chú phát hành bản 1.1.0:**

```
<vi>
- Bỏ đăng nhập, mở app là chụp ngay
- Giao diện gọn hơn, chỉ còn chụp ảnh và nhật ký
- Sửa lỗi ảnh camera trước bị ngược
</vi>
```

**Danh mục:** Du lịch & Địa phương.

## 3. Mục "An toàn dữ liệu" (Data safety)

Từ bản 1.1.0, app không gửi dữ liệu ra khỏi máy.

| Câu hỏi | Trả lời |
|---|---|
| Ứng dụng có thu thập hoặc chia sẻ dữ liệu người dùng không? | **Không** |
| Ứng dụng có cho tạo tài khoản không? | **Không** |

**Khi nào được đổi mục này:** Google xét theo mọi bản đang phát hành, kể cả ở kênh thử nghiệm. Khi bản 1.0.0 còn ở một kênh nào đó thì chưa được khai "Không". Hãy đưa bản 1.1.0 lên mọi kênh đang dùng trước.

**Dữ liệu người dùng cũ:** email và phần chữ của người dùng bản 1.0.0 vẫn còn trên Firebase (dự án `pinmo-f2e49`). Bản mới không có nút xóa tài khoản, nên bạn phải tự xóa khi có người gửi email yêu cầu.

## 4. Các mục khai báo khác

- **Quảng cáo:** Không có quảng cáo.
- **Quyền truy cập ứng dụng:** Mọi chức năng dùng được ngay, không cần đăng nhập. Xóa tài khoản Google thử đã điền trước đây.
- **Phân loại nội dung:** Ứng dụng tiện ích hoặc nhật ký, không có bạo lực, không có cờ bạc. Người dùng **không** tương tác với nhau trong app.
- **Đối tượng mục tiêu:** từ 13 tuổi trở lên.
- **Quyền nhạy cảm:** chỉ có CAMERA.

## 5. Kiểm tra trước khi nộp bản 1.1.0

- [ ] Đã cập nhật từ bản 1.0.0 trên S23+: ảnh và nhật ký cũ vẫn còn.
- [ ] Đã thử camera trước: ảnh lưu ra giống khung ngắm.
- [ ] Đã thay mô tả và ảnh cửa hàng, cả tiếng Việt và tiếng Anh.
- [ ] Đã đưa trang chính sách bảo mật mới lên GitHub Pages.
- [ ] Đã sửa mục An toàn dữ liệu và Quyền truy cập ứng dụng.
