import 'package:material_ui/material_ui.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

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
    if (context.mounted) baoLoi(context, tr('Có lỗi: {}', [e]));
    return false;
  }
}

Future<bool> hoi(BuildContext context, String cauHoi, {String? dongY}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(cauHoi),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Hủy')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(dongY ?? tr('Đồng ý')),
          ),
        ],
      ),
    ) ??
    false;

/// 📍 Địa điểm.
class DongDiaDiem extends StatelessWidget {
  final String diaDiem;
  final TextStyle? kieu;
  const DongDiaDiem(this.diaDiem, {super.key, this.kieu});

  @override
  Widget build(BuildContext context) => Padding(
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
        Flexible(child: Text(diaDiem, style: kieu)),
      ],
    ),
  );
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
