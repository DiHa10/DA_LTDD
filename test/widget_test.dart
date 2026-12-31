import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/main.dart';
import 'package:pinmo/utils/ngay_gio.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/xu_ly_anh.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'camera_gia.dart';

/// Thư mục tạm của mỗi test, xóa khi test xong.
late Directory thuMucTam;

const mauDo =
    0xFF0000FF; // Màu ghi theo thứ tự đỏ, xanh lá, xanh dương, độ đục.
const mauXanh = 0x0000FFFF;

/// Mở kho nhật ký tạm, không đụng dữ liệu thật.
Future<KhoNhatKy> moKhoTam([String tenFile = 'thu.db']) => KhoNhatKy.moTai(
  boMay: databaseFactoryFfiNoIsolate,
  duongDan: '${thuMucTam.path}/$tenFile',
  thuMucAnh: '${thuMucTam.path}/anh',
);

/// Tạo file ảnh 40x30: nửa trái màu đỏ, nửa phải màu xanh.
Future<String> taoAnhHaiMau() async {
  final banGhi = ui.PictureRecorder();
  Canvas(banGhi)
    ..drawRect(
      const Rect.fromLTWH(0, 0, 20, 30),
      Paint()..color = const Color(0xFFFF0000),
    )
    ..drawRect(
      const Rect.fromLTWH(20, 0, 20, 30),
      Paint()..color = const Color(0xFF0000FF),
    );
  final anh = await banGhi.endRecording().toImage(40, 30);
  final png = await anh.toByteData(format: ui.ImageByteFormat.png);
  final duongDan = '${thuMucTam.path}/mau.png';
  File(duongDan).writeAsBytesSync(png!.buffer.asUint8List());
  return duongDan;
}

/// Đọc màu của điểm ngoài cùng bên trái và bên phải trong ảnh.
Future<(int, int)> mauHaiMep(String duongDan) async {
  final boGiaiMa = await ui.instantiateImageCodec(
    File(duongDan).readAsBytesSync(),
  );
  final anh = (await boGiaiMa.getNextFrame()).image;
  final diemAnh = (await anh.toByteData())!;
  return (diemAnh.getUint32(0), diemAnh.getUint32((anh.width - 1) * 4));
}

void main() {
  sqfliteFfiInit();

  setUp(() {
    ngonNgu = 'vi';
    thuMucTam = Directory.systemTemp.createTempSync('pinmo_test');
  });
  tearDown(() => thuMucTam.deleteSync(recursive: true));

  test('dịch chữ sang tiếng Anh', () {
    expect(dich('Lưu'), 'Lưu');
    ngonNgu = 'en';
    expect(dich('Lưu'), 'Save');
    expect(dich('Zoom {}', '2x'), 'Zoom 2x');
  });

  test('câu nào trên màn hình cũng có bản tiếng Anh', () {
    // Tìm mọi câu nằm trong dich('...') rồi thử dịch từng câu.
    final mauCau = RegExp(r"dich\(\s*'((?:[^'\\]|\\.)*)'");
    ngonNgu = 'en';
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || file.path.endsWith('ngon_ngu.dart')) continue;
      for (final khop in mauCau.allMatches(file.readAsStringSync())) {
        final cau = khop.group(1)!.replaceAll(r'\n', '\n');
        if (cau == 'Zoom {}') continue; // Hai ngôn ngữ viết giống nhau.
        expect(dich(cau, 'x'), isNot(cau.replaceFirst('{}', 'x')), reason: cau);
      }
    }
  });

  test('thêm, sửa ghi chú, xóa; mở lại vẫn còn', () async {
    final anhMau = await taoAnhHaiMau();
    var kho = await moKhoTam();
    await kho.them(
      duongDanAnhTam: anhMau,
      ghiChu: 'Cũ hơn',
      thoiGian: DateTime(2026, 12, 1, 8),
    );
    await kho.them(
      duongDanAnhTam: anhMau,
      ghiChu: 'Mới hơn',
      thoiGian: DateTime(2026, 12, 2, 9),
    );
    // Mới nhất đứng trước.
    expect(kho.danhSach.map((m) => m.ghiChu), ['Mới hơn', 'Cũ hơn']);

    await kho.suaGhiChu(kho.danhSach.last.id, 'Đã sửa');
    final mucBiXoa = kho.danhSach.first;
    final fileBiXoa = File(kho.duongDanAnh(mucBiXoa.tenFileAnh));
    expect(fileBiXoa.existsSync(), isTrue);
    await kho.xoa(mucBiXoa);
    expect(fileBiXoa.existsSync(), isFalse);
    await kho.dong();

    kho = await moKhoTam();
    addTearDown(kho.dong);
    final conLai = kho.danhSach.single;
    expect(conLai.ghiChu, 'Đã sửa');
    expect(conLai.thoiGian, DateTime(2026, 12, 1, 8));
    expect(File(kho.duongDanAnh(conLai.tenFileAnh)).existsSync(), isTrue);
  });

  test('lấy lại đủ dữ liệu của bản cũ, không lấy trùng', () async {
    // Dựng file dữ liệu giống hệt bản 1.0.0 đang có trên máy người dùng.
    final khoCu = await databaseFactoryFfiNoIsolate.openDatabase(
      '${thuMucTam.path}/pinmo_u1.db',
    );
    for (final lenh in [
      'CREATE TABLE khoanh_khac(id INTEGER PRIMARY KEY, chuyen_id INTEGER, '
          'anh TEXT, ghi_chu TEXT, thoi_gian TEXT, dia_diem TEXT, '
          'nhat_ky_id INTEGER, yeu_thich INTEGER)',
      'CREATE TABLE nhat_ky(id INTEGER PRIMARY KEY, chuyen_id INTEGER, '
          'thoi_gian TEXT, tieu_de TEXT, noi_dung TEXT, dia_diem TEXT, '
          'tam_trang TEXT, thoi_tiet TEXT, yeu_thich INTEGER)',
      'CREATE TABLE nhat_ky_anh(id INTEGER PRIMARY KEY, nhat_ky_id INTEGER, '
          'anh TEXT, thu_tu INTEGER)',
      "INSERT INTO khoanh_khac VALUES(1, 1, 'a.jpg', 'Bãi Sao', "
          "'2026-12-01T08:00:00.000', 'Phú Quốc', NULL, 0)",
      "INSERT INTO nhat_ky VALUES(1, 1, '2026-12-02T09:00:00.000', "
          "'Chợ đêm', 'Ăn hải sản', '', '😄', NULL, 0)",
      "INSERT INTO nhat_ky VALUES(2, 1, '2026-12-03T10:00:00.000', "
          "'Chỉ có chữ', '', '', NULL, NULL, 0)",
      "INSERT INTO nhat_ky_anh VALUES(1, 1, 'b.jpg', 0)",
      "INSERT INTO nhat_ky_anh VALUES(2, 1, 'c.jpg', 1)",
    ]) {
      await khoCu.execute(lenh);
    }
    await khoCu.close();
    // Thêm một file hỏng: app vẫn phải mở được.
    File('${thuMucTam.path}/pinmo_hong.db').writeAsStringSync('không phải db');

    final kho = await moKhoTam();
    addTearDown(kho.dong);
    await kho.gopTu(databaseFactoryFfiNoIsolate, thuMucTam.path);
    expect(kho.danhSach.map((m) => (m.tenFileAnh, m.ghiChu)), [
      ('', 'Chỉ có chữ'),
      ('u1/b.jpg', '😄\nChợ đêm\nĂn hải sản'),
      ('u1/c.jpg', ''),
      ('u1/a.jpg', 'Bãi Sao'),
    ]);
    expect(kho.danhSach.last.diaDiem, 'Phú Quốc');

    // Mục đã xóa không được quay lại ở lần mở app sau.
    await kho.xoa(kho.danhSach.last);
    await kho.gopTu(databaseFactoryFfiNoIsolate, thuMucTam.path);
    expect(kho.danhSach, hasLength(3));
    // File cũ vẫn còn nguyên.
    expect(File('${thuMucTam.path}/pinmo_u1.db').existsSync(), isTrue);
  });

  testWidgets('lật ảnh như soi gương', (tester) async {
    await tester.runAsync(() async {
      final anhMau = await taoAnhHaiMau();
      expect(await mauHaiMep(anhMau), (mauDo, mauXanh));
      final daLat = '${thuMucTam.path}/lat.png';
      await latAnhNhuGuong(anhMau, daLat);
      expect(await mauHaiMep(daLat), (mauXanh, mauDo));
    });
  });

  testWidgets('chụp, ghi chú, xem, sửa, xóa', (tester) async {
    final anhMau = (await tester.runAsync(taoAnhHaiMau))!;
    final cameraGia = CameraGia(anhMau);
    CameraPlatform.instance = cameraGia;
    final kho = (await tester.runAsync(moKhoTam))!;
    addTearDown(kho.dong);
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Đọc ghi file chạy bằng thời gian thật, nên phải chờ tới khi [dung] đúng.
    Future<void> choToiKhi(bool Function() dung) async {
      for (var lan = 0; lan < 100 && !dung(); lan++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(dung(), isTrue);
      await tester.pumpAndSettle();
    }

    bool thay(Finder tim) => tim.evaluate().isNotEmpty;
    final nutChup = find.bySemanticsLabel('Chụp');

    await tester.pumpWidget(PinmoApp(moKho: () async => kho));
    await choToiKhi(() => thay(find.text('2x')));
    // Vào thẳng màn chụp, không có đăng nhập.
    expect(nutChup, findsOneWidget);
    await tester.tap(find.text('2x'));
    await tester.pumpAndSettle();
    expect(cameraGia.cacMucZoomDaChon, [2.0]);

    // Camera sau: ảnh lưu ra giữ nguyên, không lật.
    await tester.tap(nutChup);
    await choToiKhi(() => thay(find.text('Chụp lại')));
    await tester.enterText(find.byType(TextField), 'Ảnh camera sau');
    await tester.tap(find.text('Lưu'));
    await choToiKhi(() => kho.danhSach.length == 1 && thay(nutChup));
    final anhSau = kho.duongDanAnh(kho.danhSach.first.tenFileAnh);
    expect(await tester.runAsync(() => mauHaiMep(anhSau)), (mauDo, mauXanh));

    // Chụp lại: bỏ ảnh, không lưu thêm gì.
    await tester.tap(nutChup);
    await choToiKhi(() => thay(find.text('Chụp lại')));
    await tester.tap(find.text('Chụp lại'));
    await choToiKhi(() => thay(nutChup));
    expect(kho.danhSach, hasLength(1));

    // Camera trước: ảnh lưu ra phải lật cho giống khung ngắm.
    await tester.tap(find.byTooltip('Đổi camera'));
    await choToiKhi(() => thay(find.text('2x')));
    await tester.tap(nutChup);
    await choToiKhi(() => thay(find.text('Chụp lại')));
    await tester.enterText(find.byType(TextField), 'Ảnh camera trước');
    await tester.tap(find.text('Lưu'));
    await choToiKhi(() => kho.danhSach.length == 2 && thay(nutChup));
    final anhTruoc = kho.duongDanAnh(kho.danhSach.first.tenFileAnh);
    expect(await tester.runAsync(() => mauHaiMep(anhTruoc)), (mauXanh, mauDo));

    // Mở nhật ký, sửa ghi chú.
    await tester.tap(find.text('Nhật ký'));
    await choToiKhi(() => thay(find.text('Hôm nay')));
    await tester.tap(find.text('Ảnh camera trước'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sửa ghi chú'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Đã sửa ghi chú');
    await tester.tap(find.text('Lưu'));
    await choToiKhi(() => thay(find.text('Đã sửa ghi chú')));

    // Xóa: bấm Hủy thì còn, bấm Xóa thì mất.
    Future<void> bamXoa(String chuNut) async {
      await tester.tap(find.byTooltip('Xóa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(chuNut));
      await tester.pumpAndSettle();
    }

    await bamXoa('Hủy');
    expect(kho.danhSach, hasLength(2));
    await bamXoa('Xóa');
    // Xóa xong thì tự quay về màn nhật ký.
    await choToiKhi(() => thay(find.text('Ảnh camera sau')));
    expect(kho.danhSach, hasLength(1));
    expect(find.text('Đã sửa ghi chú'), findsNothing);
  });

  test('tiêu đề ngày', () {
    expect(tieuDeNgay(DateTime.now()), 'Hôm nay');
    expect(tieuDeNgay(DateTime(2026, 1, 7)), '07/01/2026');
    expect(chuGio(DateTime(2026, 1, 7, 8, 5)), '08:05');
  });
}
