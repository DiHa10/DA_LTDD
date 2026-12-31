import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

// ---- Màu sắc và kiểu chữ ----

/// Tông màu Pinmo: xanh dương trên nền trắng nhạt.
const mauXanhDam = Color(0xFF1B6FA3);
const mauXanhNhat = Color(0xFF8ECFF0);

/// Màu nền của mọi màn hình.
const mauNen = Color(0xFFF7FAFC);

/// Màu nền của ô nhập chữ, thẻ nhật ký và khung ảnh trống.
const mauNenO = Color(0xFFE6EFF6);

/// Màu chữ phụ: giờ, ngày, địa điểm.
const mauChuPhu = Colors.black54;

/// Giao diện chung của cả app: nền trắng nhạt, phông Nunito, nút to dễ bấm.
final giaoDienPinmo = ThemeData(
  fontFamily: 'Nunito',
  colorScheme: ColorScheme.fromSeed(seedColor: mauXanhNhat).copyWith(
    primary: mauXanhDam,
    onPrimary: Colors.white,
    surface: mauNen,
    surfaceContainerLow: mauNenO, // Nền thẻ nhật ký.
    surfaceContainerHigh: Colors.white, // Nền hộp thoại.
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: mauNenO,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(textStyle: _chuTrenNut),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      side: const BorderSide(color: mauXanhNhat),
      textStyle: _chuTrenNut,
    ),
  ),
);

const _chuTrenNut = TextStyle(
  fontFamily: 'Nunito',
  fontSize: 16,
  fontWeight: FontWeight.w800,
);

// ---- Các mảnh giao diện dùng lại nhiều nơi ----

/// Ảnh vuông bo góc. File gốc giữ nguyên tỉ lệ, chỉ cắt vuông khi hiện.
class AnhVuong extends StatelessWidget {
  final String tenFileAnh;
  final double boGoc;
  const AnhVuong(this.tenFileAnh, {super.key, this.boGoc = 16});

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(boGoc),
      child: Image.file(
        File(khoNhatKy.duongDanAnh(tenFileAnh)),
        fit: BoxFit.cover,
        // Giải mã ảnh nhỏ lại cho đỡ tốn bộ nhớ.
        cacheWidth: 1080,
        // File ảnh bị mất thì hiện hình ảnh vỡ thay vì báo lỗi.
        errorBuilder: (_, _, _) => const ColoredBox(
          color: mauNenO,
          child: Icon(Icons.broken_image_outlined),
        ),
      ),
    ),
  );
}

/// Dòng chữ thông báo nằm giữa màn hình.
class ChuGiuaMan extends StatelessWidget {
  final String noiDung;
  const ChuGiuaMan(this.noiDung, {super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(noiDung, textAlign: TextAlign.center),
    ),
  );
}

// ---- Các hàm tiện dùng ----

/// Mở một màn hình mới đè lên màn hình hiện tại.
Future<void> moMan(BuildContext context, Widget man) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => man));

/// Hiện dòng thông báo ngắn ở cuối màn hình.
void thongBao(BuildContext context, String noiDung) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(noiDung)));
}

/// Chạy [viec]. Nếu có lỗi thì báo cho người dùng thay vì để app treo.
/// Trả về true khi làm xong, false khi có lỗi.
Future<bool> lamVaBaoLoi(
  BuildContext context,
  Future<void> Function() viec,
) async {
  try {
    await viec();
    return true;
  } catch (loi, dauVet) {
    debugPrint('$loi\n$dauVet');
    if (context.mounted) thongBao(context, dich('Có lỗi: {}', loi));
    return false;
  }
}
