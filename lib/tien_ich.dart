import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

void baoLoi(BuildContext context, String noiDung) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(noiDung)));
}

/// Lỗi có câu báo sẵn cho người dùng (sai mật khẩu, mất mạng...).
class LoiNguoiDung implements Exception {
  final String noiDung;
  const LoiNguoiDung(this.noiDung);

  @override
  String toString() => noiDung;
}

/// Chạy [viec]; nếu lỗi thì báo cho người dùng thay vì làm app treo.
Future<bool> thu(BuildContext context, Future<void> Function() viec) async {
  try {
    await viec();
    return true;
  } on LoiNguoiDung catch (e) {
    if (context.mounted) baoLoi(context, e.noiDung);
    return false;
  } catch (e, st) {
    debugPrint('$e\n$st');
    if (context.mounted) baoLoi(context, 'Có lỗi: $e');
    return false;
  }
}

Future<bool> hoi(
  BuildContext context,
  String cauHoi, {
  String dongY = 'Đồng ý',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(cauHoi),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(dongY),
          ),
        ],
      ),
    ) ??
    false;

/// Mở Google Maps tìm theo [diaDiem] (app Maps nếu có, không thì trình duyệt).
Future<void> moBanDo(BuildContext context, String diaDiem) async {
  final url = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': diaDiem,
  });
  final ok = await launchUrl(
    url,
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) baoLoi(context, 'Không mở được bản đồ');
}

/// 📍 Địa điểm, bấm để mở bản đồ.
class DongDiaDiem extends StatelessWidget {
  final String diaDiem;
  final TextStyle? kieu;
  const DongDiaDiem(this.diaDiem, {super.key, this.kieu});

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: () => moBanDo(context, diaDiem),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(
            Icons.place_outlined,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          Flexible(
            child: Text(
              diaDiem,
              style: (kieu ?? const TextStyle()).copyWith(
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Chuỗi chữ số thêm dấu chấm ngăn nghìn: "1500000" -> "1.500.000".
String chamNghin(String so) {
  final b = StringBuffer();
  for (var i = 0; i < so.length; i++) {
    if (i > 0 && (so.length - i) % 3 == 0) b.write('.');
    b.write(so[i]);
  }
  return b.toString();
}

/// Số tiền trong ô nhập ("1.500.000") ra số; trống hoặc sai thì null.
int? docTien(String chu) => int.tryParse(chu.replaceAll('.', ''));

/// Ô nhập tiền: chỉ nhận chữ số, tự chèn dấu chấm ngăn nghìn khi gõ.
class NhapTien extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue cu, TextEditingValue moi) {
    final khongSo = RegExp(r'\D');
    final so = moi.text
        .replaceAll(khongSo, '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (so.isEmpty) return TextEditingValue.empty;
    final chu = chamNghin(so);
    // Giữ con trỏ sau đúng chữ số đó: đếm số chữ số bên phải con trỏ.
    final cuoi = moi.selection.end.clamp(0, moi.text.length);
    var phai = moi.text.substring(cuoi).replaceAll(khongSo, '').length;
    var viTri = chu.length;
    while (phai > 0 && viTri > 0) {
      viTri--;
      if (chu[viTri] != '.') phai--;
    }
    while (viTri > 0 && chu[viTri - 1] == '.') {
      viTri--;
    }
    return TextEditingValue(
      text: chu,
      selection: TextSelection.collapsed(offset: viTri),
    );
  }
}

/// Ô tiền: trống thì cho qua, có thì phải là số dương không quá 1.000 tỷ.
String? kiemTien(String? v) {
  if ((v ?? '').isEmpty) return null;
  final so = docTien(v!);
  return so == null || so <= 0 || so > 1000000000000
      ? 'Số tiền không hợp lệ'
      : null;
}

/// Giao diện chung: phông tròn Nunito, chữ to hơn 12% và đậm hơn mặc định.
ThemeData giaoDien(ColorScheme mau) {
  // Cỡ chữ lấy từ Typography, màu chữ lấy từ theme gốc theo [mau].
  final goc = ThemeData(colorScheme: mau, fontFamily: 'Nunito').textTheme;
  final t = Typography.material2021().englishLike
      .merge(goc)
      .apply(fontSizeFactor: 1.12);
  TextStyle? dam(TextStyle? s, FontWeight w) => s?.copyWith(fontWeight: w);
  return ThemeData(
    colorScheme: mau,
    fontFamily: 'Nunito',
    textTheme: t.copyWith(
      displayLarge: dam(t.displayLarge, FontWeight.w800),
      displayMedium: dam(t.displayMedium, FontWeight.w800),
      displaySmall: dam(t.displaySmall, FontWeight.w800),
      headlineLarge: dam(t.headlineLarge, FontWeight.w800),
      headlineMedium: dam(t.headlineMedium, FontWeight.w800),
      headlineSmall: dam(t.headlineSmall, FontWeight.w800),
      titleLarge: dam(t.titleLarge, FontWeight.w800),
      titleMedium: dam(t.titleMedium, FontWeight.w700),
      titleSmall: dam(t.titleSmall, FontWeight.w700),
      bodyLarge: dam(t.bodyLarge, FontWeight.w600),
      bodyMedium: dam(t.bodyMedium, FontWeight.w600),
      bodySmall: dam(t.bodySmall, FontWeight.w600),
      labelLarge: dam(t.labelLarge, FontWeight.w700),
      labelMedium: dam(t.labelMedium, FontWeight.w700),
      labelSmall: dam(t.labelSmall, FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// Tông màu Pinmo: xanh dương nhạt trên nền đen.
const xanhNhat = Color(0xFF8ECFF0);
const nenToi = Color(0xFF1A1F24);

/// Giao diện tối cho màn chụp và đăng nhập.
final giaoDienToi = () {
  final t = giaoDien(
    ColorScheme.fromSeed(
      seedColor: xanhNhat,
      brightness: Brightness.dark,
    ).copyWith(
      primary: xanhNhat,
      onPrimary: Colors.black,
      surface: Colors.black,
      surfaceContainerHigh: nenToi,
    ),
  );
  OutlineInputBorder vien([Color? c]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: c == null ? BorderSide.none : BorderSide(color: c, width: 2),
  );
  return t.copyWith(
    inputDecorationTheme: t.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: nenToi,
      border: vien(),
      enabledBorder: vien(),
      focusedBorder: vien(xanhNhat),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white24),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}();

/// Nút tròn nền tối, icon xanh nhạt (màn chụp).
class NutTron extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double co;
  const NutTron(
    this.icon, {
    super.key,
    required this.tooltip,
    this.onPressed,
    this.co = 48,
  });

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    iconSize: co * 0.5,
    style: IconButton.styleFrom(
      backgroundColor: nenToi,
      foregroundColor: xanhNhat,
      disabledBackgroundColor: nenToi,
      disabledForegroundColor: Colors.white24,
      fixedSize: Size.square(co),
    ),
    icon: Icon(icon),
  );
}
