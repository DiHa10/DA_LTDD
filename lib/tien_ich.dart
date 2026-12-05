import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

void baoLoi(BuildContext context, String noiDung) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(noiDung)));
}

/// Chạy [viec]; nếu lỗi thì báo cho người dùng thay vì làm app treo.
Future<bool> thu(BuildContext context, Future<void> Function() viec) async {
  try {
    await viec();
    return true;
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

/// Ô tiền: trống thì cho qua, có thì phải là số dương không quá 1.000 tỷ.
String? kiemTien(String? v) {
  if ((v ?? '').isEmpty) return null;
  final so = int.tryParse(v!);
  return so == null || so <= 0 || so > 1000000000000
      ? 'Số tiền không hợp lệ'
      : null;
}
