import 'package:material_ui/material_ui.dart';

import 'co_so_du_lieu.dart';
import 'dang_nhap.dart';
import 'tai_khoan.dart';
import 'chup_nhanh.dart';

void main() {
  runApp(const PinmoApp());
}

class PinmoApp extends StatefulWidget {
  /// Test thay hàm này để dùng cơ sở dữ liệu tạm.
  final Future<CoSoDuLieu> Function() moCsdl;
  const PinmoApp({super.key, this.moCsdl = CoSoDuLieu.mo});

  @override
  State<PinmoApp> createState() => _PinmoAppState();
}

class _PinmoAppState extends State<PinmoApp> {
  late final Future<void> _tai = Future.wait([widget.moCsdl(), TaiKhoan.tai()]);

  @override
  Widget build(BuildContext context) {
    final mau = ColorScheme.fromSeed(seedColor: const Color(0xFFFF7043));
    return MaterialApp(
      title: 'Pinmo',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: mau,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: FutureBuilder(
        future: _tai,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snap.hasError) {
            return Scaffold(
              body: Center(child: Text('Không mở được dữ liệu: ${snap.error}')),
            );
          }
          return ListenableBuilder(
            listenable: taiKhoan,
            builder: (context, _) => taiKhoan.dangNhap
                ? const ChupNhanh(trangDau: true)
                : const DangNhap(),
          );
        },
      ),
    );
  }
}
