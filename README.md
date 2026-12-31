<p align="center">
  <img src="assets/logo/pinmo_play_512.png" alt="Logo Pinmo" width="120">
</p>

# Pinmo – Chụp ảnh và ghi chú nhật ký

Pinmo là app Android viết bằng Flutter. Mở app là thấy máy ảnh: chụp, viết ghi chú, lưu vào nhật ký. Không cần đăng nhập, không cần mạng.

Đây là đồ án môn **Lập trình di động** (HUTECH).

## Chức năng

| # | Màn hình | Chức năng |
|---|---|---|
| 1 | Chụp ảnh | Chụp ảnh |
| 2 | Chụp ảnh | Đổi camera trước/sau |
| 3 | Chụp ảnh | Zoom 1x, 1.5x, 2x, 3x |
| 4 | Chụp ảnh | Viết ghi chú cho ảnh |
| 5 | Nhật ký | Xem lại ảnh và ghi chú theo ngày |
| 6 | Nhật ký | Sửa ghi chú |
| 7 | Nhật ký | Lưu ảnh về máy (album Pinmo) |
| 8 | Nhật ký | Xóa |

App tự dùng tiếng Việt hoặc tiếng Anh theo ngôn ngữ của điện thoại.

## Cấu trúc thư mục

```
lib/
  main.dart                 Nơi app bắt đầu: mở kho dữ liệu rồi vào màn chụp
  models/
    muc_nhat_ky.dart        Một mục nhật ký: ảnh, ghi chú, thời gian
  data/
    kho_nhat_ky.dart        Thêm, sửa, xóa, đọc nhật ký (SQLite và file ảnh)
    gop_du_lieu_cu.dart     Lấy lại dữ liệu của bản 1.0.0
  screens/
    man_chup_anh.dart       Màn chụp ảnh và viết ghi chú
    man_nhat_ky.dart        Danh sách nhật ký theo ngày
    man_xem_anh.dart        Xem một mục, sửa ghi chú, lưu về máy, xóa
  utils/
    giao_dien.dart          Màu sắc, kiểu chữ và các mảnh giao diện dùng chung
    ngon_ngu.dart           Từ điển Việt - Anh
    ngay_gio.dart           Viết ngày, giờ thành chữ
    xu_ly_anh.dart          Lật ảnh camera trước cho giống khung ngắm
test/
  widget_test.dart          Test dữ liệu và giao diện
  camera_gia.dart           Camera giả dùng trong test
play/                       Hồ sơ đăng CH Play
```

## Dữ liệu được lưu ở đâu

- Chữ: file SQLite `nhat_ky.db`, bảng `muc_nhat_ky` (`id`, `anh`, `ghi_chu`, `thoi_gian`, `dia_diem`).
- Ảnh: thư mục riêng `anh/` của app. Bảng chỉ lưu tên file ảnh.
- Người dùng bản 1.0.0: lần đầu mở bản mới, app chép ảnh và nhật ký cũ trên máy sang. File cũ không bị xóa.

## Công nghệ

- **Flutter** 3.50 (Dart 3.14), giao diện Material 3, phông **Nunito**
- **sqflite**: cơ sở dữ liệu trên máy
- **camera**: khung ngắm và chụp ảnh
- **gal**: lưu ảnh vào Thư viện ảnh

## Chạy thử

```bash
flutter pub get
flutter run
```

Chạy test:

```bash
flutter test
```

## Giới hạn

- Dữ liệu chỉ nằm trên máy: mất máy hoặc gỡ app có thể mất hết. Ảnh quan trọng nên bấm "Lưu về máy".
- App mới chạy thử trên Android.
- Ghi chú và ảnh trong ảnh cửa hàng `play/screenshots/v5` là dữ liệu mẫu, nguồn ảnh ở `play/NGUON_ANH.md`.
