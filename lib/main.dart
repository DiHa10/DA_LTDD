import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/screens/man_chup_anh.dart';
import 'package:pinmo/utils/giao_dien.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

/// Nơi app bắt đầu chạy.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  chonNgonNguTheoMay();
  runApp(const PinmoApp(moKho: KhoNhatKy.mo));
}

/// Khung của cả app: mở kho dữ liệu xong thì vào thẳng màn chụp ảnh.
class PinmoApp extends StatefulWidget {
  /// Hàm mở kho dữ liệu. Khi chạy test thì truyền kho tạm vào đây.
  final Future<KhoNhatKy> Function() moKho;

  const PinmoApp({super.key, required this.moKho});

  @override
  State<PinmoApp> createState() => _PinmoAppState();
}

class _PinmoAppState extends State<PinmoApp> {
  // Chỉ mở kho một lần, không mở lại mỗi khi giao diện vẽ lại.
  late final Future<KhoNhatKy> _dangMoKho = widget.moKho();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pinmo',
    debugShowCheckedModeBanner: false,
    theme: giaoDienPinmo,
    locale: Locale(ngonNgu),
    supportedLocales: const [Locale('vi'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: FutureBuilder(
      future: _dangMoKho,
      builder: (context, ketQua) {
        if (ketQua.hasError) {
          return Scaffold(
            body: ChuGiuaMan(dich('Không mở được dữ liệu: {}', ketQua.error)),
          );
        }
        // Chưa mở xong: hiện vòng xoay chờ.
        if (!ketQua.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return const ManChupAnh();
      },
    ),
  );
}
