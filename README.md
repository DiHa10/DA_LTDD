<p align="center">
  <img src="play/feature_graphic_1024x500.png" alt="Pinmo – Nhật ký du lịch" width="720">
</p>

# Pinmo – Nhật ký du lịch

Pinmo là app Android viết bằng Flutter để lưu lại chuyến đi. Mở app là vào ngay màn chụp ảnh, giống Locket. Mỗi chuyến đi gồm ảnh chụp nhanh và nhật ký, xếp chung trên một dòng thời gian theo ngày.

Đây là đồ án môn **Lập trình di động** (HUTECH).

## Chức năng

Tính theo quy tắc mỗi thao tác là một chức năng, app có 20 chức năng:

| # | Nhóm | Chức năng |
|---|---|---|
| 1 | Tài khoản | Đăng nhập bằng Google |
| 2 | Tài khoản | Đăng xuất |
| 3 | Tài khoản | Xóa tài khoản cùng toàn bộ dữ liệu |
| 4 | Chuyến đi | Thêm chuyến: tên, nơi đến, ngày đi và ngày về, ảnh bìa |
| 5 | Chuyến đi | Xem chuyến: danh sách theo trạng thái, dòng thời gian từng ngày |
| 6 | Chuyến đi | Sửa chuyến |
| 7 | Chuyến đi | Xóa chuyến (xóa luôn ảnh của chuyến) |
| 8 | Chụp ảnh | Chụp ảnh vuông ngay khi mở app, kèm ghi chú và địa điểm |
| 9 | Chụp ảnh | Đổi camera trước/sau |
| 10 | Chụp ảnh | Zoom 1x, 1.5x, 2x, 3x |
| 11 | Chụp ảnh | Bật/tắt đèn flash |
| 12 | Ảnh | Xem ảnh |
| 13 | Ảnh | Lưu ảnh về máy (album Pinmo) |
| 14 | Ảnh | Chia sẻ ảnh vuông |
| 15 | Ảnh | Xóa ảnh |
| 16 | Nhật ký | Viết nhật ký: tối đa 10 ảnh, tâm trạng, thời tiết |
| 17 | Nhật ký | Xem nhật ký |
| 18 | Nhật ký | Sửa nhật ký |
| 19 | Nhật ký | Xóa nhật ký |
| 20 | Ngôn ngữ | Đổi tiếng Việt / tiếng Anh |

App tự đồng bộ phần chữ lên Cloud Firestore. Lần đầu mở, app theo ngôn ngữ của máy; đổi trong menu Tài khoản thì app nhớ lựa chọn đó.

Lịch trình, hành lý, chi tiêu, yêu thích đã bỏ khỏi giao diện từ bản 1.0.0+4. Các bảng dữ liệu cũ vẫn được giữ và đồng bộ, nên người dùng bản trước không mất dữ liệu.

## Công nghệ

- **Flutter** 3.50 (Dart 3.14), giao diện Material 3, phông **Nunito**
- **sqflite**: lưu dữ liệu trên máy, mỗi tài khoản có một file cơ sở dữ liệu riêng
- **Firebase Authentication**: đăng nhập bằng Google
- **Cloud Firestore**: sao lưu phần chữ của từng chuyến tại `users/{uid}/chuyen/{mã chuyến}`
- **camera**, **image_picker**: chụp ảnh, chọn ảnh từ thư viện
- **gal**: lưu ảnh vào Thư viện ảnh của máy
- **share_plus**: chia sẻ ảnh
- **shared_preferences**: nhớ ngôn ngữ đã chọn

## Cấu trúc thư mục

```
lib/
  main.dart                 Khởi động Firebase; chưa đăng nhập thì vào màn đăng nhập, đã đăng nhập thì vào màn chụp
  firebase_options.dart     Cấu hình Firebase (do flutterfire tạo)
  models/
    mo_hinh.dart            Các model: chuyến đi, ảnh, nhật ký, lịch trình, hành lý, chi tiêu
  data/
    co_so_du_lieu.dart      SQLite: bảng, nâng cấp phiên bản, xuất và nhập chuyến
    tai_khoan.dart          Tài khoản Firebase (Google, xóa tài khoản)
    dong_bo.dart            Đồng bộ chuyến đi với Firestore
  screens/
    dang_nhap.dart          Đăng nhập bằng Google
    chup_nhanh.dart         Màn chụp ảnh (màn mở đầu)
    trang_chuyen_di.dart    Danh sách chuyến đi
    form_chuyen_di.dart     Thêm và sửa chuyến
    chi_tiet_chuyen.dart    Chi tiết chuyến, xem ảnh
    nhat_ky.dart            Nhật ký, dòng thời gian, xem ảnh
  utils/
    tien_ich.dart           Giao diện chung (theme, nút) và các hàm dùng chung
    ngon_ngu.dart           Đổi ngôn ngữ: hàm tr() và từ điển tiếng Anh
    chia_se.dart            Lưu ảnh về máy, cắt ảnh vuông, chia sẻ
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

Repo đã có sẵn file cấu hình Firebase (`android/app/google-services.json`, `lib/firebase_options.dart`) của project `pinmo-f2e49`.

App chỉ có **đăng nhập Google**, và cách này chỉ chạy khi mã SHA-1 của khóa ký trên máy bạn đã được thêm vào Firebase. Xem mã SHA-1 bằng lệnh dưới, rồi gửi cho chủ project để thêm vào *Firebase Console → Project settings → Android app*:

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
