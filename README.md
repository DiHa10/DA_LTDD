<p align="center">
  <img src="play/feature_graphic_1024x500.png" alt="Pinmo – Nhật ký du lịch" width="720">
</p>

# Pinmo – Nhật ký du lịch

Pinmo là app Android viết bằng Flutter để lưu lại chuyến đi. Mở app là vào ngay màn chụp ảnh, giống Locket. Mỗi chuyến đi gồm ảnh chụp nhanh, nhật ký theo ngày, lịch trình, danh sách hành lý và chi tiêu.

Đây là đồ án môn **Lập trình di động** (HUTECH).

## Chức năng

| # | Nhóm | Chức năng |
|---|---|---|
| 1 | Chuyến đi | Tạo chuyến: tên, nơi đến, ngày đi và ngày về, ảnh bìa, ngân sách |
| 2 | Chuyến đi | Sửa và xóa chuyến (xóa chuyến thì xóa luôn ảnh của chuyến) |
| 3 | Chuyến đi | Danh sách chuyến theo trạng thái *Đang đi / Sắp tới / Đã xong* |
| 4 | Chụp nhanh | Chụp ảnh vuông ngay khi mở app, có flash và đổi camera trước/sau |
| 5 | Chụp nhanh | Ghi chú ngắn và địa điểm, tự gắn giờ chụp |
| 6 | Chụp nhanh | Chọn nhanh chuyến đi đang chụp, xem dải ảnh gần đây |
| 7 | Chụp nhanh | Xem ảnh và xóa ảnh |
| 8 | Nhật ký | Viết, sửa, xóa nhật ký theo ngày (viết mới hoặc viết từ một ảnh) |
| 9 | Nhật ký | Đính kèm tối đa 10 ảnh, xem toàn màn hình, vuốt và phóng to |
| 10 | Nhật ký | Chọn tâm trạng và thời tiết |
| 11 | Cài đặt | Đổi ngôn ngữ giao diện Tiếng Việt / English, app nhớ lựa chọn |
| 12 | Kỷ niệm | Dòng thời gian gộp ảnh và nhật ký theo từng ngày |
| 13 | Tài khoản | Đồng bộ dữ liệu chuyến đi lên Cloud Firestore, đăng nhập máy khác vẫn còn |
| 14 | Kế hoạch | Lịch trình từng ngày, có giờ, đánh dấu việc đã xong |
| 15 | Kế hoạch | Danh sách hành lý có gợi ý sẵn, thanh tiến độ soạn đồ |
| 16 | Chi tiêu | Ghi khoản chi theo danh mục, tính bằng VND |
| 17 | Chi tiêu | Đặt ngân sách, xem số tiền còn lại và biểu đồ tròn theo danh mục |
| 18 | Tìm kiếm | Tìm chuyến đi, nhật ký, ảnh mà không cần gõ dấu |
| 19 | Yêu thích | Gắn sao cho ảnh và bài nhật ký; chia sẻ ảnh vuông hoặc bài nhật ký |
| 20 | Tài khoản | Đăng ký, đăng nhập bằng email hoặc Google, quên mật khẩu, xóa tài khoản |

## Công nghệ

- **Flutter** 3.50 (Dart 3.14), giao diện Material 3, phông **Nunito**
- **sqflite**: lưu dữ liệu trên máy, mỗi tài khoản có một file cơ sở dữ liệu riêng
- **Firebase Authentication**: đăng nhập bằng email/mật khẩu và Google
- **Cloud Firestore**: sao lưu phần chữ của từng chuyến tại `users/{uid}/chuyen/{mã chuyến}`
- **camera**, **image_picker**: chụp ảnh, chọn ảnh từ thư viện
- **share_plus**: chia sẻ ảnh và bài viết
- **shared_preferences**: nhớ ngôn ngữ đã chọn
- Biểu đồ tròn vẽ bằng `CustomPainter`, không dùng thư viện ngoài

## Cấu trúc thư mục

```
lib/
  main.dart                 Khởi động Firebase; chưa đăng nhập thì vào màn đăng nhập, đã đăng nhập thì vào màn chụp
  firebase_options.dart     Cấu hình Firebase (do flutterfire tạo)
  models/
    mo_hinh.dart            Các model: chuyến đi, ảnh, nhật ký, lịch trình, hành lý, chi tiêu
  data/
    co_so_du_lieu.dart      SQLite: bảng, nâng cấp phiên bản, xuất và nhập chuyến
    tai_khoan.dart          Tài khoản Firebase (email, Google, xóa tài khoản)
    dong_bo.dart            Đồng bộ chuyến đi với Firestore
  screens/
    dang_nhap.dart          Đăng nhập, đăng ký, quên mật khẩu
    chup_nhanh.dart         Màn chụp ảnh (màn mở đầu)
    trang_chuyen_di.dart    Danh sách chuyến đi
    form_chuyen_di.dart     Thêm và sửa chuyến
    chi_tiet_chuyen.dart    Chi tiết chuyến: Kỷ niệm / Kế hoạch / Chi tiêu
    nhat_ky.dart            Nhật ký, dòng thời gian, xem ảnh
    ke_hoach.dart           Lịch trình, hành lý, chi tiêu, biểu đồ
    tim_kiem.dart           Tìm kiếm và lọc yêu thích
  utils/
    tien_ich.dart           Giao diện chung (theme, nút, ô nhập tiền) và các hàm dùng chung
    ngon_ngu.dart           Đổi ngôn ngữ: hàm tr() và từ điển tiếng Anh
    chia_se.dart            Yêu thích, cắt ảnh vuông, chia sẻ
test/widget_test.dart       Test cơ sở dữ liệu và giao diện
play/                       Hồ sơ đăng CH Play (hướng dẫn, chính sách bảo mật, ảnh bìa)
firestore.rules             Luật Firestore: mỗi người chỉ đọc và ghi dữ liệu của chính mình
```

## Chạy thử

Cần có Flutter 3.50 trở lên, Android SDK, và một điện thoại Android (bật gỡ lỗi USB) hoặc máy ảo.

```powershell
git clone https://github.com/DiHa10/DA_LTDD.git
cd DA_LTDD
flutter pub get
flutter run
```

Repo đã có sẵn file cấu hình Firebase (`android/app/google-services.json`, `lib/firebase_options.dart`) của project `pinmo-f2e49`. Vì vậy clone về là đăng ký và đăng nhập bằng email được ngay.

**Đăng nhập Google** chỉ chạy khi mã SHA-1 của khóa ký trên máy bạn đã được thêm vào Firebase. Xem mã SHA-1 bằng lệnh dưới, rồi gửi cho chủ project để thêm vào *Firebase Console → Project settings → Android app*:

```powershell
cd android; ./gradlew signingReport
```

## Kiểm thử

```powershell
flutter analyze
flutter test
```

Test dùng SQLite chạy trên máy tính (`sqflite_common_ffi`) và một tài khoản giả, nên không cần Firebase hay điện thoại.

## Build bản phát hành

```powershell
flutter build apk --release        # file APK để cài thử
flutter build appbundle --release  # file AAB để nộp CH Play
```

Khi chưa có `android/key.properties`, bản release được ký bằng khóa debug: cài thử được, nhưng CH Play không nhận. Cách tạo khóa ký và các mục cần khai báo trên Play Console có trong [play/HUONG_DAN_PHAT_HANH.md](play/HUONG_DAN_PHAT_HANH.md).

## Giới hạn hiện tại

- **Ảnh không đồng bộ:** ảnh chỉ lưu trên máy, Firestore chỉ lưu phần chữ (Firebase Storage cần gói trả phí). Đăng nhập trên máy khác thì ảnh cũ hiện ô trống.
- **Xóa không đồng bộ giữa các máy:** chuyến đã xóa ở máy A vẫn còn ở máy B, và máy B sẽ đẩy chuyến đó lên lại.
- **Chưa có bản iOS:** app mới chạy thử trên Android.
- **Địa điểm nhập bằng chữ:** app không dùng GPS.
