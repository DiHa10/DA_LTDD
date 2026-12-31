import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pinmo/data/gop_du_lieu_cu.dart';
import 'package:pinmo/models/muc_nhat_ky.dart';
import 'package:sqflite/sqflite.dart';

/// Kho đang dùng của cả app. Có giá trị sau khi gọi [KhoNhatKy.mo].
late KhoNhatKy khoNhatKy;

/// Nơi cất toàn bộ nhật ký trên máy:
/// - chữ nằm trong cơ sở dữ liệu SQLite,
/// - ảnh là các file trong thư mục riêng của app.
///
/// Mỗi khi dữ liệu đổi, kho gọi [notifyListeners] để các màn hình tự vẽ lại.
class KhoNhatKy extends ChangeNotifier {
  final Database _coSoDuLieu;

  /// Thư mục chứa các file ảnh.
  final String thuMucAnh;

  List<MucNhatKy> _danhSach = const [];

  KhoNhatKy._(this._coSoDuLieu, this.thuMucAnh);

  /// Mọi mục nhật ký, mới nhất đứng trước.
  List<MucNhatKy> get danhSach => _danhSach;

  /// Mở kho trên điện thoại, đồng thời lấy lại dữ liệu của bản Pinmo cũ.
  static Future<KhoNhatKy> mo() async {
    final thuMucDuLieu = await getDatabasesPath();
    final thuMucCuaApp = (await getApplicationDocumentsDirectory()).path;
    final kho = await moTai(
      boMay: databaseFactory,
      duongDan: p.join(thuMucDuLieu, 'nhat_ky.db'),
      thuMucAnh: p.join(thuMucCuaApp, 'anh'),
    );
    await gopDuLieuCu(databaseFactory, thuMucDuLieu, kho._coSoDuLieu);
    await kho._docLai();
    return kho;
  }

  /// Mở kho ở đúng nơi được chỉ định. Test dùng hàm này để không đụng dữ liệu thật.
  static Future<KhoNhatKy> moTai({
    required DatabaseFactory boMay,
    required String duongDan,
    required String thuMucAnh,
  }) async {
    await Directory(thuMucAnh).create(recursive: true);
    final coSoDuLieu = await boMay.openDatabase(
      duongDan,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => _taoBang(db),
      ),
    );
    final kho = KhoNhatKy._(coSoDuLieu, thuMucAnh);
    await kho._docLai();
    return khoNhatKy = kho;
  }

  /// Tạo bảng khi mở app lần đầu.
  static Future<void> _taoBang(Database db) async {
    // Mỗi dòng là một tấm ảnh kèm ghi chú.
    await db.execute('''
      CREATE TABLE muc_nhat_ky(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        anh TEXT NOT NULL,
        ghi_chu TEXT NOT NULL,
        thoi_gian TEXT NOT NULL,
        dia_diem TEXT NOT NULL DEFAULT ''
      )''');
    // Nhớ tên các file dữ liệu cũ đã gộp, để lần sau không gộp trùng.
    await db.execute('CREATE TABLE file_da_gop(ten TEXT PRIMARY KEY)');
  }

  /// Đọc lại cả danh sách rồi báo cho màn hình vẽ lại.
  Future<void> _docLai() async {
    final cacDong = await _coSoDuLieu.query(
      'muc_nhat_ky',
      orderBy: 'thoi_gian DESC, id DESC',
    );
    _danhSach = List.unmodifiable(cacDong.map(MucNhatKy.tuDong));
    notifyListeners();
  }

  /// Tìm mục theo [id]. Trả về null nếu mục đã bị xóa.
  MucNhatKy? tim(int id) {
    for (final muc in _danhSach) {
      if (muc.id == id) return muc;
    }
    return null;
  }

  /// Đường dẫn đầy đủ tới file ảnh.
  String duongDanAnh(String tenFileAnh) => p.join(thuMucAnh, tenFileAnh);

  /// Thêm một mục mới từ ảnh vừa chụp (file tạm ở [duongDanAnhTam]).
  Future<void> them({
    required String duongDanAnhTam,
    required String ghiChu,
    required DateTime thoiGian,
  }) async {
    // Đặt tên file theo thời gian để không trùng nhau.
    final tenFileAnh =
        'anh_${DateTime.now().microsecondsSinceEpoch}'
        '${p.extension(duongDanAnhTam)}';
    await File(duongDanAnhTam).copy(duongDanAnh(tenFileAnh));
    try {
      await _coSoDuLieu.insert('muc_nhat_ky', {
        'anh': tenFileAnh,
        'ghi_chu': ghiChu,
        'thoi_gian': thoiGian.toIso8601String(),
      });
    } catch (_) {
      // Không ghi được vào cơ sở dữ liệu thì bỏ luôn file ảnh vừa chép.
      await _xoaFileAnh(tenFileAnh);
      rethrow;
    }
    await _docLai();
  }

  /// Đổi lời ghi chú của một mục.
  Future<void> suaGhiChu(int id, String ghiChuMoi) async {
    await _coSoDuLieu.update(
      'muc_nhat_ky',
      {'ghi_chu': ghiChuMoi},
      where: 'id = ?',
      whereArgs: [id],
    );
    await _docLai();
  }

  /// Xóa một mục cùng file ảnh của nó.
  Future<void> xoa(MucNhatKy muc) async {
    await _coSoDuLieu.delete(
      'muc_nhat_ky',
      where: 'id = ?',
      whereArgs: [muc.id],
    );
    // Cập nhật danh sách trước, để màn hình đúng kể cả khi xóa file bị lỗi.
    await _docLai();
    if (muc.coAnh) await _xoaFileAnh(muc.tenFileAnh);
  }

  /// Xóa file ảnh. Lỗi chỉ ghi lại chứ không báo, vì mục đã được xóa rồi.
  Future<void> _xoaFileAnh(String tenFileAnh) async {
    try {
      await File(duongDanAnh(tenFileAnh)).delete();
    } on FileSystemException catch (loi) {
      debugPrint('Không xóa được file ảnh $tenFileAnh: $loi');
    }
  }

  /// Đóng cơ sở dữ liệu (chỉ test cần gọi).
  Future<void> dong() => _coSoDuLieu.close();

  /// Gộp dữ liệu cũ nằm trong [thuMucDuLieu] rồi đọc lại (chỉ test cần gọi).
  @visibleForTesting
  Future<void> gopTu(DatabaseFactory boMay, String thuMucDuLieu) async {
    await gopDuLieuCu(boMay, thuMucDuLieu, _coSoDuLieu);
    await _docLai();
  }
}
