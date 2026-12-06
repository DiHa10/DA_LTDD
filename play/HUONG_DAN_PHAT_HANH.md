# Phát hành Pinmo lên Google Play

Thư mục này gồm:

- `chinh_sach_bao_mat.html`: trang chính sách quyền riêng tư (cần điền email rồi đăng lên một địa chỉ công khai).
- `feature_graphic_1024x500.png`: ảnh bìa cho trang cửa hàng.
- `screenshots/`: ảnh chụp màn hình **bản nháp**, chụp trên máy ảo (ảnh camera giả, chữ không dấu). Nên chụp lại trên S23+ với ảnh thật.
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

## 2. Nội dung trang cửa hàng

**Tên ứng dụng** (tối đa 30 ký tự):

```
Pinmo – Nhật ký du lịch
```

**Mô tả ngắn** (tối đa 80 ký tự):

```
Chụp nhanh, viết nhật ký, lên lịch trình và quản lý chi tiêu cho mỗi chuyến đi.
```

**Mô tả đầy đủ:**

```
Pinmo giữ lại từng khoảnh khắc của chuyến đi, ngay trên điện thoại của bạn.

📸 CHỤP NHANH
Mở app là thấy máy ảnh. Chụp, gõ một dòng ghi chú, lưu vào đúng chuyến đi.

📖 NHẬT KÝ
Viết nhật ký kèm tối đa 10 ảnh, chọn tâm trạng và thời tiết. Xem lại ảnh và nhật ký theo dòng thời gian từng ngày.

🗓️ LỊCH TRÌNH
Lên việc cần làm cho từng ngày, có giờ cụ thể, đánh dấu khi đã xong.

🧳 HÀNH LÝ
Danh sách gợi ý sẵn theo nhóm: giấy tờ, quần áo, vệ sinh, điện tử. Đánh dấu món đã soạn.

💰 CHI TIÊU
Ghi từng khoản chi theo danh mục, đặt ngân sách, xem biểu đồ tròn và số tiền còn lại.

🔎 TÌM KIẾM VÀ YÊU THÍCH
Tìm chuyến đi, nhật ký, ảnh mà không cần gõ dấu. Gắn sao cho những khoảnh khắc đáng nhớ.

📤 CHIA SẺ
Gửi ảnh vuông hoặc bài nhật ký cho bạn bè qua ứng dụng bạn chọn.

🔒 RIÊNG TƯ
Ảnh chỉ nằm trên máy của bạn; nhật ký được sao lưu riêng theo tài khoản. Không quảng cáo, không theo dõi.
```

**Danh mục:** Du lịch & Địa phương.

## 3. Mục "An toàn dữ liệu" (Data safety)

Pinmo dùng Firebase Authentication và Cloud Firestore, nên **có thu thập dữ liệu**.

| Câu hỏi | Trả lời |
|---|---|
| Ứng dụng có thu thập hoặc chia sẻ dữ liệu người dùng không? | **Có** thu thập, **không** chia sẻ |
| Dữ liệu có được mã hóa khi truyền đi không? | **Có** (HTTPS) |
| Người dùng có thể yêu cầu xóa dữ liệu không? | **Có**, trong app (Tài khoản → Xóa tài khoản) và qua email |

Các loại dữ liệu cần khai báo:

| Loại dữ liệu | Thu thập | Bắt buộc | Mục đích |
|---|---|---|---|
| Thông tin cá nhân → Địa chỉ email | Có | Bắt buộc | Quản lý tài khoản |
| Mã nhận dạng → Mã người dùng (User IDs) | Có | Bắt buộc | Quản lý tài khoản |
| Nội dung trong ứng dụng → Nội dung khác do người dùng tạo | Có | Bắt buộc | Chức năng ứng dụng |

Ảnh **không** khai báo, vì ảnh không rời khỏi máy. Việc người dùng tự bấm "Chia sẻ" sang app khác không tính là "chia sẻ dữ liệu".

**Đường dẫn xóa tài khoản trên web:** Play Console bắt buộc phải có. Dùng chính trang chính sách bảo mật đã đăng, vì trang đó có mục "Xóa tài khoản và dữ liệu" hướng dẫn xóa qua email. Bạn phải tự xử lý những email yêu cầu xóa này.

## 4. Các mục khai báo khác

- **Quảng cáo:** Không có quảng cáo.
- **Quyền truy cập ứng dụng:** Cần đăng nhập. Tạo sẵn một tài khoản thử (email + mật khẩu) và điền vào mục này cho người duyệt.
- **Phân loại nội dung:** Ứng dụng tiện ích hoặc nhật ký, không có bạo lực, không có cờ bạc. Người dùng **không** tương tác với nhau trong app.
- **Đối tượng mục tiêu:** từ 13 tuổi trở lên.
- **Quyền nhạy cảm:** chỉ có CAMERA (cộng INTERNET để đăng nhập và đồng bộ). App không xin quyền vị trí, đọc bộ nhớ hay ghi âm.

## 5. Kiểm tra trước khi nộp

- [ ] Chụp lại ảnh màn hình trên điện thoại thật, với ảnh và chữ tiếng Việt có dấu. Cần ít nhất 2 ảnh; cạnh dài không quá 2 lần cạnh ngắn.
- [ ] Đã điền email trong chính sách bảo mật và đăng trang lên mạng.
- [ ] Đã tạo `key.properties` và build AAB thành công.
- [ ] Đã cài bản release lên S23+ và thử chụp ảnh, nhật ký, chia sẻ.
- [ ] Đã thêm SHA-1 của khóa phát hành **và** của khóa ký ứng dụng do Google Play cấp (Play Console → Thiết lập → Tính toàn vẹn của ứng dụng) vào Firebase, nếu không thì nút Google không chạy trên bản tải từ Play.
