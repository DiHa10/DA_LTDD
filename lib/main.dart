import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/data/dong_bo.dart';
import 'package:pinmo/data/tai_khoan.dart';
import 'package:pinmo/firebase_options.dart';
import 'package:pinmo/screens/chup_nhanh.dart';
import 'package:pinmo/screens/dang_nhap.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await docNgonNgu();
  runApp(
    PinmoApp(
      dichVu: DichVuFirebase(),
      moCsdl: (uid) => CoSoDuLieu.mo(uid: uid),
      dongBo: DongBo.batDau,
    ),
  );
}

class PinmoApp extends StatefulWidget {
  final DichVuTaiKhoan dichVu;

  /// Mở dữ liệu riêng của tài khoản. Test thay bằng cơ sở dữ liệu tạm.
  final Future<CoSoDuLieu> Function(String uid) moCsdl;

  /// Bắt đầu đồng bộ lên mây; null trong test.
  final Future<void> Function(String uid, CoSoDuLieu db)? dongBo;

  const PinmoApp({
    super.key,
    required this.dichVu,
    required this.moCsdl,
    this.dongBo,
  });

  @override
  State<PinmoApp> createState() => _PinmoAppState();
}

class _PinmoAppState extends State<PinmoApp> {
  late final _tk = taiKhoan = TaiKhoan(widget.dichVu);

  @override
  void dispose() {
    _tk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mau = ColorScheme.fromSeed(seedColor: const Color(0xFF2E9BD6));
    return MaterialApp(
      title: 'Pinmo',
      debugShowCheckedModeBanner: false,
      // doiNgonNgu() dựng lại cả cây nên chỉ cần đọc giá trị hiện tại.
      locale: Locale(ngonNgu.value),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: giaoDien(mau),
      home: ListenableBuilder(
        listenable: _tk,
        builder: (context, _) {
          final nd = _tk.nguoiDung;
          return nd == null
              ? const DangNhap()
              : _DuLieuNguoiDung(
                  key: ValueKey(nd.uid),
                  uid: nd.uid,
                  mo: widget.moCsdl,
                  dongBo: widget.dongBo,
                );
        },
      ),
    );
  }
}

/// Mở dữ liệu của tài khoản vừa đăng nhập rồi vào màn chụp.
class _DuLieuNguoiDung extends StatefulWidget {
  final String uid;
  final Future<CoSoDuLieu> Function(String uid) mo;
  final Future<void> Function(String uid, CoSoDuLieu db)? dongBo;
  const _DuLieuNguoiDung({
    super.key,
    required this.uid,
    required this.mo,
    this.dongBo,
  });

  @override
  State<_DuLieuNguoiDung> createState() => _DuLieuNguoiDungState();
}

class _DuLieuNguoiDungState extends State<_DuLieuNguoiDung> {
  late final Future<void> _tai = () async {
    final db = await widget.mo(widget.uid);
    await widget.dongBo?.call(widget.uid, db);
  }();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _tai,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snap.hasError) {
        return Scaffold(
          body: Center(
            child: Text(tr('Không mở được dữ liệu: {}', [snap.error])),
          ),
        );
      }
      return const ChupNhanh(trangDau: true);
    },
  );
}
