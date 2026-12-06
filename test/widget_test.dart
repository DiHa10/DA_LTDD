import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/data/tai_khoan.dart';
import 'package:pinmo/main.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/ke_hoach.dart';
import 'package:pinmo/utils/chia_se.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late Directory tam;

/// Cơ sở dữ liệu tạm, chạy cùng luồng để widget test không bị treo.
Future<CoSoDuLieu> moTam() => CoSoDuLieu.mo(
  factory: databaseFactoryFfiNoIsolate,
  duongDan: inMemoryDatabasePath,
  thuMucAnh: tam.path,
);

ChuyenDi chuyen(String ten, DateTime di, DateTime ve, {String? anh}) =>
    ChuyenDi(ten: ten, noiDen: 'Việt Nam', ngayDi: di, ngayVe: ve, anhBia: anh);

void main() {
  sqfliteFfiInit();

  setUp(() {
    tam = Directory.systemTemp.createTempSync('pinmo_test');
    SharedPreferences.setMockInitialValues({
      'tai_khoan': jsonEncode({'email': 'an@test.vn', 'dangNhap': true}),
    });
  });
  tearDown(() => tam.deleteSync(recursive: true));

  testWidgets('đổi ngôn ngữ dịch chữ và dựng lại màn hình đang mở', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(home: Builder(builder: (_) => Text(tr('Lưu')))),
    );
    expect(find.text('Lưu'), findsOneWidget);
    expect(dem(3, 'ảnh'), '3 ảnh');

    await t.runAsync(() => doiNgonNgu('en'));
    await t.pump();
    expect(find.text('Save'), findsOneWidget);
    expect(tr('Còn {} ngày', [5]), '5 days to go');
    expect(tr('Ăn uống'), 'Food & drink');
    expect(dem(1, 'ảnh'), '1 photo');
    expect(dem(3, 'bài'), '3 entries');
    expect((await SharedPreferences.getInstance()).getString('ngon_ngu'), 'en');

    await t.runAsync(() => doiNgonNgu('vi'));
    await t.pump();
    expect(find.text('Lưu'), findsOneWidget);
  });

  test('ô nhập tiền tự thêm dấu chấm ngăn nghìn', () {
    TextEditingValue go(String chu, [int? conTro]) =>
        NhapTien().formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: chu,
            selection: TextSelection.collapsed(offset: conTro ?? chu.length),
          ),
        );
    expect(go('1500000').text, '1.500.000');
    expect(go('1500000').selection.baseOffset, 9);
    expect(go('999').text, '999');
    expect(go('0050000').text, '50.000');
    expect(go('').text, '');
    // Gõ thêm số 0 vào giữa "1.500" (sau số 1): con trỏ vẫn nằm sau số vừa gõ.
    final v = go('10.500', 2);
    expect(v.text, '10.500');
    expect(v.selection.baseOffset, 2);
    expect(docTien('1.500.000'), 1500000);
    expect(kiemTien('0'), isNotNull);
    expect(kiemTien('25.000'), isNull);
  });

  test('trạng thái chuyến đi theo ngày', () {
    final c = chuyen('A', DateTime(2026, 12, 10), DateTime(2026, 12, 12));
    expect(c.trangThai(DateTime(2026, 12, 9)), TrangThai.sapToi);
    expect(c.conNgay(DateTime(2026, 12, 3)), 7);
    expect(c.trangThai(DateTime(2026, 12, 10)), TrangThai.dangDi);
    expect(c.trangThai(DateTime(2026, 12, 12)), TrangThai.dangDi);
    expect(c.ngayThu(DateTime(2026, 12, 11)), 2);
    expect(c.tongNgay, 3);
    expect(c.trangThai(DateTime(2026, 12, 13)), TrangThai.daXong);
    expect(
      () => chuyen('B', DateTime(2026, 12, 5), DateTime(2026, 12, 4)),
      throwsArgumentError,
    );
    // Qua năm mới và năm nhuận.
    expect(soNgay(DateTime(2027, 12, 31), DateTime(2028, 3, 1)), 61);
  });

  test('thêm, sửa, xóa chuyến đi và ảnh bìa', () async {
    final db = await moTam();
    File('${tam.path}/bia.jpg').writeAsStringSync('x');
    await db.themChuyen(
      chuyen(
        'Đà Lạt',
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 22),
        anh: 'bia.jpg',
      ),
    );
    await db.themChuyen(
      chuyen('Huế', DateTime(2026, 12, 1), DateTime(2026, 12, 2)),
    );
    expect(db.chuyenDi.map((c) => c.ten), ['Huế', 'Đà Lạt']);

    final dl = db.chuyenDi.last;
    File('${tam.path}/moi.jpg').writeAsStringSync('y');
    await db.suaChuyen(dl.copyWith(ten: 'Đà Lạt mộng mơ', anhBia: 'moi.jpg'));
    expect(db.chuyenDi.last.ten, 'Đà Lạt mộng mơ');
    expect(db.chuyenDi.last.ngayVe, DateTime(2026, 12, 22));
    expect(File('${tam.path}/bia.jpg').existsSync(), isFalse);

    await db.xoaChuyen(db.chuyenDi.last);
    expect(db.chuyenDi.map((c) => c.ten), ['Huế']);
    expect(File('${tam.path}/moi.jpg').existsSync(), isFalse);
    await db.dong();
  });

  KhoanhKhac anhChup(
    int chuyenId,
    String anh,
    DateTime luc, [
    String ghi = '',
  ]) {
    File('${tam.path}/$anh').writeAsStringSync('x');
    return KhoanhKhac(
      chuyenId: chuyenId,
      anh: anh,
      ghiChu: ghi,
      thoiGian: luc,
      diaDiem: 'Hồ Xuân Hương',
    );
  }

  test('chụp nhanh, viết nhật ký, xóa chuyến xóa hết ảnh', () async {
    final db = await moTam();
    await db.themChuyen(
      chuyen('Đà Lạt', DateTime(2026, 12, 12), DateTime(2026, 12, 13)),
    );
    await db.themChuyen(
      chuyen('Huế', DateTime(2026, 12, 20), DateTime(2026, 12, 21)),
    );
    final [dl, hue] = db.chuyenDi;
    await db.themKhoanhKhac(
      anhChup(dl.id!, 'k1.jpg', DateTime(2026, 12, 12, 8), 'Sáng'),
    );
    await db.themKhoanhKhac(
      anhChup(dl.id!, 'k2.jpg', DateTime(2026, 12, 13, 9), 'Chiều'),
    );
    await db.themKhoanhKhac(anhChup(hue.id!, 'k3.jpg', DateTime(2026, 12, 20)));
    // Mới nhất trước, chỉ của chuyến đó.
    expect(db.khoanhKhacCua(dl.id!).map((k) => k.ghiChu), ['Chiều', 'Sáng']);

    final sang = db.khoanhKhacCua(dl.id!).last;
    await db.luuNhatKy(
      NhatKy(
        chuyenId: dl.id!,
        thoiGian: sang.thoiGian,
        tieuDe: 'Sáng Đà Lạt',
        noiDung: 'Sương mù',
        anh: [await db.luuAnh(db.duongDanAnh(sang.anh))],
      ),
      tu: sang,
    );
    final daViet = db.timKhoanhKhac(sang.id!)!;
    final nk = db.timNhatKy(daViet.nhatKyId!)!;
    expect(nk.tieuDe, 'Sáng Đà Lạt');
    expect(nk.thoiGian, DateTime(2026, 12, 12, 8));
    expect(nk.anh, hasLength(1));
    expect(nk.anh.single, isNot('k1.jpg')); // bài có bản sao ảnh riêng

    // Xóa ảnh gốc: bài nhật ký vẫn còn ảnh.
    await db.xoaKhoanhKhac(daViet);
    expect(File('${tam.path}/k1.jpg').existsSync(), isFalse);
    expect(File(db.duongDanAnh(nk.anh.single)).existsSync(), isTrue);

    // Xóa chuyến: mất ảnh và nhật ký của chuyến đó, chuyến khác còn nguyên.
    await db.xoaChuyen(dl);
    expect(db.khoanhKhacCua(dl.id!), isEmpty);
    expect(db.timNhatKy(nk.id!), isNull);
    expect(File('${tam.path}/k2.jpg').existsSync(), isFalse);
    expect(File(db.duongDanAnh(nk.anh.single)).existsSync(), isFalse);
    expect(db.khoanhKhacCua(hue.id!), hasLength(1));
    await db.dong();
  });

  test('sửa, xóa nhật ký nhiều ảnh; chọn chuyến mặc định', () async {
    final db = await moTam();
    await db.themChuyen(
      chuyen('Huế', DateTime(2026, 12, 1), DateTime(2026, 12, 3)),
    );
    final id = db.chuyenDi.single.id!;
    for (final a in ['n1.jpg', 'n2.jpg', 'n3.jpg', 'k.jpg']) {
      File('${tam.path}/$a').writeAsStringSync('x');
    }
    await db.themKhoanhKhac(anhChup(id, 'k.jpg', DateTime(2026, 12, 2, 7)));
    final k = db.khoanhKhacCua(id).single;
    await db.luuNhatKy(
      NhatKy(
        chuyenId: id,
        thoiGian: DateTime(2026, 12, 2, 20),
        tieuDe: 'Đại Nội',
        tamTrang: '😄',
        thoiTiet: '🌧️',
        anh: ['n1.jpg', 'n2.jpg', 'n3.jpg'],
      ),
      tu: k,
    );
    var n = db.nhatKyCua(id).single;
    expect(n.anh, ['n1.jpg', 'n2.jpg', 'n3.jpg']);
    expect((n.tamTrang, n.thoiTiet), ('😄', '🌧️'));
    expect(db.timKhoanhKhac(k.id!)!.nhatKyId, n.id);

    // Sửa: bỏ ảnh giữa, đổi thứ tự, bỏ tâm trạng. File ảnh bị bỏ phải mất.
    await db.luuNhatKy(
      NhatKy(
        id: n.id,
        chuyenId: id,
        thoiGian: n.thoiGian,
        tieuDe: 'Đại Nội Huế',
        thoiTiet: n.thoiTiet,
        anh: ['n3.jpg', 'n1.jpg'],
      ),
    );
    n = db.nhatKyCua(id).single;
    expect(n.tieuDe, 'Đại Nội Huế');
    expect(n.anh, ['n3.jpg', 'n1.jpg']);
    expect(n.tamTrang, isNull);
    expect(File('${tam.path}/n2.jpg').existsSync(), isFalse);

    // Xóa bài: ảnh của bài mất, ảnh chụp nhanh gốc còn và mở lại được.
    await db.xoaNhatKy(n);
    expect(db.nhatKyCua(id), isEmpty);
    expect(File('${tam.path}/n1.jpg').existsSync(), isFalse);
    expect(File('${tam.path}/k.jpg').existsSync(), isTrue);
    expect(db.timKhoanhKhac(k.id!)!.nhatKyId, isNull);
    await db.dong();

    final hom = DateTime(2026, 12, 10);
    final xong1 = chuyen('A', DateTime(2026, 11, 1), DateTime(2026, 11, 2));
    final xong2 = chuyen('B', DateTime(2026, 11, 5), DateTime(2026, 11, 6));
    final sap1 = chuyen('C', DateTime(2026, 12, 20), DateTime(2026, 12, 21));
    final sap2 = chuyen('D', DateTime(2026, 12, 25), DateTime(2026, 12, 26));
    final dang = chuyen('E', DateTime(2026, 12, 9), DateTime(2026, 12, 11));
    expect(chuyenMacDinh([xong1, xong2, sap1, sap2], hom)?.ten, 'C');
    expect(chuyenMacDinh([xong1, dang, sap1], hom)?.ten, 'E');
    expect(chuyenMacDinh([xong1, xong2], hom)?.ten, 'B');
    expect(chuyenMacDinh([], hom), isNull);
  });

  test('nâng cấp từ bản 1 không mất chuyến đi', () async {
    final duong = '${tam.path}/cu.db';
    final cu = await databaseFactoryFfiNoIsolate.openDatabase(
      duong,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE chuyen_di(id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'ten TEXT NOT NULL, noi_den TEXT NOT NULL, ngay_di TEXT NOT NULL, '
          'ngay_ve TEXT NOT NULL, anh_bia TEXT)',
        ),
      ),
    );
    await cu.insert('chuyen_di', {
      'ten': 'Cũ',
      'noi_den': 'Huế',
      'ngay_di': '2026-01-01',
      'ngay_ve': '2026-01-02',
    });
    await cu.close();

    final db = await CoSoDuLieu.mo(
      factory: databaseFactoryFfiNoIsolate,
      duongDan: duong,
      thuMucAnh: tam.path,
    );
    expect(db.chuyenDi.single.ten, 'Cũ');
    await db.themKhoanhKhac(
      anhChup(db.chuyenDi.single.id!, 'm.jpg', DateTime(2026, 1, 1)),
    );
    expect(db.khoanhKhacCua(db.chuyenDi.single.id!), hasLength(1));
    // Cột của bản 3 đã có.
    await db.luuNhatKy(
      NhatKy(
        chuyenId: db.chuyenDi.single.id!,
        thoiGian: DateTime(2026, 1, 1),
        tieuDe: 'x',
        tamTrang: '😊',
      ),
    );
    expect(db.nhatKyCua(db.chuyenDi.single.id!).single.tamTrang, '😊');
    // Cột ngân sách của bản 4 đã có.
    await db.suaChuyen(db.chuyenDi.single.copyWith(nganSach: 500000));
    expect(db.chuyenDi.single.nganSach, 500000);
    await db.dong();
  });

  test('tìm không dấu, yêu thích giữ khi sửa bài', () async {
    expect(boDau('Phú Quốc ĐẸP'), 'phu quoc dep');
    expect(khop('phu quoc', ['Đảo Phú Quốc']), isTrue);
    expect(khop('quoc dao', ['Đảo Phú Quốc']), isTrue);
    expect(khop('hue', ['Đảo Phú Quốc']), isFalse);
    expect(khop('', ['x']), isTrue);

    final db = await moTam();
    addTearDown(db.dong);
    await db.themChuyen(
      chuyen('A', DateTime(2026, 5, 1), DateTime(2026, 5, 3)),
    );
    final id = db.chuyenDi.single.id!;
    await db.themKhoanhKhac(anhChup(id, 'a.jpg', DateTime(2026, 5, 1), 'Biển'));
    await db.luuNhatKy(
      NhatKy(chuyenId: id, thoiGian: DateTime(2026, 5, 1), tieuDe: 'Bài'),
    );
    final k = db.khoanhKhac.single;
    final n = db.nhatKy.single;
    expect(k.yeuThich || n.yeuThich, isFalse);
    await db.datYeuThich('khoanh_khac', k.id!, true);
    await db.datYeuThich('nhat_ky', n.id!, true);
    expect(db.khoanhKhac.single.yeuThich, isTrue);
    // Sửa bài không làm mất dấu yêu thích.
    await db.luuNhatKy(
      NhatKy(id: n.id, chuyenId: id, thoiGian: n.thoiGian, tieuDe: 'Bài sửa'),
    );
    expect(db.nhatKy.single.yeuThich, isTrue);
    await db.datYeuThich('nhat_ky', n.id!, false);
    expect(db.nhatKy.single.yeuThich, isFalse);
  });

  testWidgets('cắt ảnh vuông để chia sẻ', (tester) async {
    await tester.runAsync(() async {
      final ghi = ui.PictureRecorder();
      Canvas(ghi).drawRect(const Rect.fromLTWH(0, 0, 300, 200), Paint());
      final anh = await ghi.endRecording().toImage(300, 200);
      final png = await anh.toByteData(format: ui.ImageByteFormat.png);
      final nguon = '${tam.path}/n.png', dich = '${tam.path}/v.png';
      File(nguon).writeAsBytesSync(png!.buffer.asUint8List());
      await catVuong(nguon, dich, canh: 100);
      final d = await ui.ImageDescriptor.encoded(
        await ui.ImmutableBuffer.fromUint8List(File(dich).readAsBytesSync()),
      );
      expect((d.width, d.height), (100, 100));
    });
  });

  test('lịch trình, hành lý, chi tiêu; xóa chuyến xóa theo', () async {
    expect(dinhDangTien(1250000), '1.250.000 đ');
    expect(dinhDangTien(500), '500 đ');
    expect(
      () => ChiTieu(
        chuyenId: 1,
        soTien: 0,
        danhMuc: 'Khác',
        ngay: DateTime(2026),
      ),
      throwsArgumentError,
    );

    final db = await moTam();
    addTearDown(db.dong);
    await db.themChuyen(
      chuyen('A', DateTime(2026, 5, 1), DateTime(2026, 5, 3)),
    );
    await db.themChuyen(
      chuyen('B', DateTime(2026, 6, 1), DateTime(2026, 6, 2)),
    );
    final a = db.chuyenDi.firstWhere((c) => c.ten == 'A').id!;
    final b = db.chuyenDi.firstWhere((c) => c.ten == 'B').id!;

    await db.luuDong(
      'lich_trinh',
      LichTrinh(
        chuyenId: a,
        ngay: DateTime(2026, 5, 1),
        gio: '08:00',
        viec: 'Ăn sáng',
      ).toMap(),
    );
    final v = db.lichTrinhCua(a).single;
    await db.luuDong(
      'lich_trinh',
      LichTrinh(
        id: v.id,
        chuyenId: a,
        ngay: v.ngay,
        gio: v.gio,
        viec: v.viec,
        xong: true,
      ).toMap(),
    );
    expect(db.lichTrinhCua(a).single.xong, isTrue);

    await db.themNhieuDong('hanh_ly', [
      for (final MapEntry(key: n, value: ds) in hanhLyGoiY.entries)
        for (final t in ds) HanhLy(chuyenId: a, ten: t, nhom: n).toMap(),
    ]);
    await db.luuDong('hanh_ly', HanhLy(chuyenId: b, ten: 'Mũ').toMap());
    expect(
      db.hanhLyCua(a),
      hasLength(hanhLyGoiY.values.expand((x) => x).length),
    );
    await db.xoaDong('hanh_ly', db.hanhLyCua(a).first.id!);
    expect(
      db.hanhLyCua(a),
      hasLength(hanhLyGoiY.values.expand((x) => x).length - 1),
    );

    for (final (so, muc) in [
      (300000, 'Ăn uống'),
      (100000, 'Ăn uống'),
      (600000, 'Lưu trú'),
    ]) {
      await db.luuDong(
        'chi_tieu',
        ChiTieu(
          chuyenId: a,
          soTien: so,
          danhMuc: muc,
          ngay: DateTime(2026, 5, 2),
        ).toMap(),
      );
    }
    expect(tongTheoDanhMuc(db.chiTieuCua(a)), {
      'Ăn uống': 400000,
      'Lưu trú': 600000,
    });

    await db.xoaChuyen(db.timChuyen(a)!);
    expect(db.lichTrinhCua(a), isEmpty);
    expect(db.hanhLyCua(a), isEmpty);
    expect(db.chiTieuCua(a), isEmpty);
    expect(db.hanhLyCua(b), hasLength(1));
  });

  test('xuất chuyến rồi nhập sang máy khác giữ đủ dữ liệu', () async {
    final a = await moTam();
    final id = await () async {
      await a.themChuyen(
        chuyen('A', DateTime(2026, 5, 1), DateTime(2026, 5, 2)),
      );
      return a.chuyenDi.single.id!;
    }();
    await a.themKhoanhKhac(anhChup(id, 'k.jpg', DateTime(2026, 5, 1), 'Biển'));
    await a.luuNhatKy(
      NhatKy(
        chuyenId: id,
        thoiGian: DateTime(2026, 5, 1),
        tieuDe: 'Bài',
        anh: ['n.jpg'],
      ),
      tu: a.khoanhKhac.single,
    );
    await a.luuDong(
      'chi_tieu',
      ChiTieu(
        chuyenId: id,
        soTien: 5000,
        danhMuc: 'Khác',
        ngay: DateTime(2026, 5, 1),
      ).toMap(),
    );
    final ma = (await a.maChuyen()).keys.single;
    // Qua JSON như khi lên Firestore rồi về.
    final duLieu =
        jsonDecode(jsonEncode(await a.xuatChuyen(id))) as Map<String, Object?>;
    await a.dong();

    final b = await CoSoDuLieu.mo(
      factory: databaseFactoryFfiNoIsolate,
      duongDan: '${tam.path}/b.db',
      thuMucAnh: tam.path,
    );
    addTearDown(b.dong);
    await b.themChuyen(
      chuyen('Có sẵn', DateTime(2026, 1, 1), DateTime(2026, 1, 1)),
    );
    await b.nhapChuyen(duLieu);
    expect((await b.maChuyen()).keys, contains(ma));
    final c = b.chuyenDi.firstWhere((c) => c.ten == 'A');
    final k = b.khoanhKhacCua(c.id!).single;
    final n = b.nhatKyCua(c.id!).single;
    expect(k.ghiChu, 'Biển');
    expect(k.nhatKyId, n.id);
    expect(n.anh, ['n.jpg']);
    expect(b.chiTieuCua(c.id!).single.soTien, 5000);
  });

  // Thao tác cơ sở dữ liệu chạy bằng thời gian thật, nên phải chờ ngoài fake async.
  Future<void> xong(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> moApp(
    WidgetTester tester, [
    CoSoDuLieu? db,
    DichVuGia? dichVu,
  ]) async {
    final dv = dichVu ?? DichVuGia(dangNhapSan: true);
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final d = db ?? (await tester.runAsync(moTam))!;
    // sqflite dùng lại DB trong bộ nhớ chưa đóng, nên đóng để test sau có DB mới.
    addTearDown(d.dong);
    await tester.pumpWidget(PinmoApp(dichVu: dv, moCsdl: (_) async => d));
    await xong(tester);
  }

  /// Màn mở đầu là camera; nút góc trái mở danh sách chuyến.
  Future<void> dsChuyen(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Chuyến đi'));
    await xong(tester);
  }

  testWidgets('đăng ký, đăng xuất, đăng nhập lại, xóa tài khoản', (
    tester,
  ) async {
    final dv = DichVuGia();
    await moApp(tester, null, dv);
    Future<void> nhap(List<String> ds) async {
      for (var i = 0; i < ds.length; i++) {
        await tester.enterText(find.byType(TextFormField).at(i), ds[i]);
      }
      await tester.tap(find.byType(FilledButton));
      await xong(tester);
    }

    await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
    await tester.pumpAndSettle();
    await nhap(['sai', '123', '456']);
    expect(find.text('Email không hợp lệ'), findsOneWidget);
    await nhap(['an@test.vn', 'matkhau1', 'matkhau1']);
    expect(find.text('Tạo chuyến đi đầu tiên'), findsOneWidget);

    Future<void> menu(String muc) async {
      await tester.tap(find.byTooltip('Tài khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(muc));
      await tester.pumpAndSettle();
    }

    await menu('Đăng xuất');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
    await xong(tester);
    await nhap(['an@test.vn', 'matkhau2']);
    expect(find.text('Sai email hoặc mật khẩu'), findsOneWidget);
    await nhap(['an@test.vn', 'matkhau1']);
    expect(find.text('Tạo chuyến đi đầu tiên'), findsOneWidget);

    // Quên mật khẩu: gửi email đặt lại.
    await menu('Đăng xuất');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
    await xong(tester);
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    await nhap(['an@test.vn']);
    expect(dv.daGuiDatLai, ['an@test.vn']);
    await nhap(['an@test.vn', 'matkhau1']);

    // Xóa tài khoản: sai mật khẩu thì không xóa gì.
    await menu('Xóa tài khoản');
    await tester.enterText(find.byType(TextField).last, 'sai');
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa tài khoản'));
    await xong(tester);
    expect(dv.hienTai, isNotNull);
    await menu('Xóa tài khoản');
    await tester.enterText(find.byType(TextField).last, 'matkhau1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa tài khoản'));
    await xong(tester);
    expect(dv.hienTai, isNull);
    expect(find.text('Chưa có tài khoản? Đăng ký'), findsOneWidget);
    await nhap(['an@test.vn', 'matkhau1']);
    expect(find.text('Sai email hoặc mật khẩu'), findsOneWidget);
  });

  testWidgets('thêm thiếu thông tin, sửa, xóa chuyến đi', (tester) async {
    final hom = homNay();
    final db = (await tester.runAsync(() async {
      final db = await moTam();
      await db.themChuyen(
        chuyen(
          'Đà Lạt',
          hom.add(const Duration(days: 5)),
          hom.add(const Duration(days: 7)),
        ),
      );
      await db.themChuyen(
        chuyen('Vũng Tàu', hom, hom.add(const Duration(days: 1))),
      );
      return db;
    }))!;
    await moApp(tester, db);
    // Màn mở đầu chọn sẵn chuyến đang đi.
    expect(find.bySemanticsLabel('Vũng Tàu ▾'), findsOneWidget);
    await dsChuyen(tester);
    expect(find.text('Sắp tới (1)'), findsOneWidget);
    expect(find.text('Đang đi (1)'), findsOneWidget);
    expect(find.text('Còn 5 ngày'), findsOneWidget);
    expect(find.text('Ngày 1/2'), findsOneWidget);

    // Thêm mà bỏ trống: báo lỗi, không lưu.
    await tester.tap(find.text('Thêm chuyến'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu chuyến đi'));
    await tester.pumpAndSettle();
    expect(find.text('Không được để trống'), findsNWidgets(2));
    expect(find.text('Hãy chọn ngày đi và ngày về'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    // Sửa tên từ trang chi tiết.
    await tester.tap(find.text('Đà Lạt').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa có kỷ niệm nào'), findsOneWidget);
    await tester.tap(find.byTooltip('Sửa chuyến'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Đà Lạt mộng mơ');
    await tester.tap(find.text('Lưu chuyến đi'));
    await xong(tester);
    // Tiêu đề trang chi tiết: tên lớn trên ảnh bìa và tên nhỏ khi thu gọn.
    expect(find.text('Đà Lạt mộng mơ'), findsNWidgets(2));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.text('Đà Lạt mộng mơ'), findsOneWidget);

    // Xóa: hủy lần đầu, đồng ý lần sau.
    Future<void> xoa(String nut) async {
      await tester.tap(find.byTooltip('Tùy chọn').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(AlertDialog), matching: find.text(nut)),
      );
      await xong(tester);
    }

    await xoa('Hủy');
    expect(db.chuyenDi, hasLength(2));
    await xoa('Xóa');
    expect(db.chuyenDi.map((c) => c.ten), ['Đà Lạt mộng mơ']);
    expect(find.text('Vũng Tàu'), findsNothing);
  });

  testWidgets('feed theo ngày, viết nhật ký từ ảnh', (tester) async {
    final hom = homNay();
    final db = (await tester.runAsync(() async {
      final db = await moTam();
      await db.themChuyen(
        chuyen('Phú Quốc', hom.subtract(const Duration(days: 1)), hom),
      );
      final id = db.chuyenDi.single.id!;
      await db.themKhoanhKhac(
        anhChup(
          id,
          'a.jpg',
          hom.subtract(const Duration(hours: 14)),
          'Bãi Sao',
        ),
      );
      await db.themKhoanhKhac(
        anhChup(id, 'b.jpg', hom.add(const Duration(hours: 9)), 'Lặn biển'),
      );
      return db;
    }))!;
    await moApp(tester, db);
    await dsChuyen(tester);
    await tester.tap(find.text('Phú Quốc'));
    await xong(tester);
    expect(find.text('Ngày 2 · ${dinhDangNgay(hom)}'), findsOneWidget);
    final homQua = hom.subtract(const Duration(days: 1));
    expect(find.text('Ngày 1 · ${dinhDangNgay(homQua)}'), findsOneWidget);
    expect(find.text('Bãi Sao'), findsOneWidget);

    await tester.tap(find.text('Bãi Sao'));
    await xong(tester);
    await tester.tap(find.text('Viết nhật ký'));
    await xong(tester);
    // Tiêu đề lấy sẵn từ ghi chú; nội dung bắt buộc.
    expect(find.widgetWithText(TextFormField, 'Bãi Sao'), findsOneWidget);
    await tester.tap(find.text('Lưu nhật ký'));
    await tester.pumpAndSettle();
    expect(find.text('Không được để trống'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Nước trong veo');
    await tester.tap(find.text('Lưu nhật ký'));
    await xong(tester);
    expect(find.text('Đã viết nhật ký · Xem'), findsOneWidget);

    await tester.tap(find.text('Đã viết nhật ký · Xem'));
    await xong(tester);
    expect(find.text('Nước trong veo'), findsOneWidget);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await xong(tester);
    nav.pop();
    await xong(tester);

    // Tab Nhật ký: viết bài mới có tâm trạng.
    await tester.tap(find.text('Nhật ký'));
    await xong(tester);
    expect(find.text('Bãi Sao'), findsOneWidget); // bài viết từ ảnh
    await tester.tap(find.byTooltip('Thêm'));
    await xong(tester);
    await tester.tap(find.text('Viết nhật ký'));
    await xong(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Chợ đêm');
    await tester.enterText(find.byType(TextFormField).last, 'Ăn hải sản');
    await tester.tap(find.text('😄'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Lưu nhật ký'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Lưu nhật ký'));
    await xong(tester);
    expect(find.text('Chợ đêm'), findsOneWidget);
    expect(find.textContaining('😄'), findsOneWidget);

    // Timeline: đủ 2 ảnh và 2 bài, cũ nhất trước.
    await tester.tap(find.text('Tất cả'));
    await xong(tester);
    final y = [
      for (final t in ['Bãi Sao', 'Lặn biển'])
        tester.getTopLeft(find.text(t).first).dy,
    ];
    expect(y[0], lessThan(y[1]));
  });

  testWidgets('hành lý gợi ý, chi tiêu và ngân sách', (tester) async {
    final hom = homNay();
    final db = (await tester.runAsync(() async {
      final db = await moTam();
      await db.themChuyen(
        chuyen('Sa Pa', hom, hom.add(const Duration(days: 2))),
      );
      return db;
    }))!;
    await moApp(tester, db);
    await dsChuyen(tester);
    await tester.tap(find.text('Sa Pa'));
    await xong(tester);
    final id = db.chuyenDi.single.id!;

    // Hành lý: dùng gợi ý, đánh dấu một món.
    await tester.tap(find.text('Kế hoạch'));
    await xong(tester);
    await tester.tap(find.text('Hành lý'));
    await xong(tester);
    await tester.tap(find.text('Dùng danh sách gợi ý'));
    await xong(tester);
    final tongDo = hanhLyGoiY.values.expand((x) => x).length;
    expect(find.text('Đã soạn 0/$tongDo'), findsOneWidget);
    await tester.tap(find.text('CCCD / hộ chiếu'));
    await xong(tester);
    expect(find.text('Đã soạn 1/$tongDo'), findsOneWidget);

    // Chi tiêu: đặt ngân sách, thêm 2 khoản, thấy biểu đồ.
    await tester.tap(find.text('Chi tiêu'));
    await xong(tester);
    await tester.tap(find.text('Đặt ngân sách'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '1000000',
    );
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('Lưu')),
    );
    await xong(tester);
    expect(db.chuyenDi.single.nganSach, 1000000);

    Future<void> them(String tien, String muc) async {
      await tester.tap(find.byTooltip('Thêm'));
      await xong(tester);
      await tester.tap(find.text('Thêm chi tiêu'));
      await xong(tester);
      await tester.enterText(find.byType(TextFormField).first, tien);
      await tester.tap(find.textContaining(muc));
      await tester.pump();
      await tester.tap(find.text('Lưu'));
      await xong(tester);
    }

    await them('300000', 'Ăn uống');
    await them('900000', 'Lưu trú');
    expect(db.chiTieuCua(id), hasLength(2));
    expect(find.text('1.200.000 đ'), findsWidgets);
    expect(find.text('Vượt ngân sách 200.000 đ'), findsOneWidget);
    expect(find.byType(BieuDoTron), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
  });

  testWidgets('tìm kiếm và lọc yêu thích', (tester) async {
    final hom = homNay();
    final db = (await tester.runAsync(() async {
      final db = await moTam();
      await db.themChuyen(chuyen('Phú Quốc', hom, hom));
      await db.themChuyen(chuyen('Huế', hom, hom));
      final id = db.chuyenDi.first.id!;
      await db.themKhoanhKhac(anhChup(id, 'a.jpg', hom, 'Bãi Sao'));
      await db.themKhoanhKhac(anhChup(id, 'b.jpg', hom, 'Chợ đêm'));
      return db;
    }))!;
    await moApp(tester, db);
    await dsChuyen(tester);
    await tester.tap(find.byTooltip('Tìm kiếm'));
    await xong(tester);
    await tester.enterText(find.byType(TextField), 'phu quoc');
    await tester.pump();
    expect(find.text('Chuyến đi (1)'), findsOneWidget);
    expect(find.text('Phú Quốc'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bai sao');
    await tester.pump();
    expect(find.text('Ảnh (1)'), findsOneWidget);

    // Đánh dấu yêu thích từ trang xem ảnh.
    await tester.tap(find.bySemanticsLabel('Bãi Sao'));
    await xong(tester);
    await tester.tap(find.byTooltip('Yêu thích'));
    await xong(tester);
    expect(find.byTooltip('Bỏ yêu thích'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await xong(tester);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Chỉ yêu thích'));
    await tester.pump();
    expect(find.text('Ảnh (1)'), findsOneWidget);
    expect(find.text('Chuyến đi (1)'), findsNothing);
  });
}

/// Tài khoản giả thay Firebase trong test.
class DichVuGia implements DichVuTaiKhoan {
  final _matKhau = <String, String>{};
  final _s = StreamController<NguoiDung?>.broadcast();
  final daGuiDatLai = <String>[];
  NguoiDung? _nd;

  DichVuGia({bool dangNhapSan = false}) {
    if (dangNhapSan) {
      _matKhau['an@test.vn'] = 'matkhau1';
      _nd = const NguoiDung('u1', 'an@test.vn');
    }
  }

  void _dat(NguoiDung? nd) {
    _nd = nd;
    _s.add(nd);
  }

  @override
  NguoiDung? get hienTai => _nd;

  @override
  Stream<NguoiDung?> get thayDoi => _s.stream;

  @override
  Future<void> dangKy(String email, String matKhau) async {
    final e = email.trim();
    if (_matKhau.containsKey(e)) throw const LoiNguoiDung('Email đã có');
    _matKhau[e] = matKhau;
    _dat(NguoiDung('u_$e', e));
  }

  @override
  Future<void> dangNhap(String email, String matKhau) async {
    final e = email.trim();
    if (_matKhau[e] != matKhau) {
      throw const LoiNguoiDung('Sai email hoặc mật khẩu');
    }
    _dat(NguoiDung('u_$e', e));
  }

  @override
  Future<void> dangNhapGoogle() async =>
      _dat(const NguoiDung('g', 'g@gmail.com', google: true));

  @override
  Future<void> guiDatLai(String email) async => daGuiDatLai.add(email.trim());

  @override
  Future<void> dangXuat() async => _dat(null);

  @override
  Future<void> xacNhan(String? matKhau) async {
    if (matKhau != null && _matKhau[_nd!.email] != matKhau) {
      throw const LoiNguoiDung('Sai email hoặc mật khẩu');
    }
  }

  @override
  Future<void> xoa() async {
    _matKhau.remove(_nd!.email);
    _dat(null);
  }
}
