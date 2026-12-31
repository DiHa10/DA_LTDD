import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Lấy lại ảnh và nhật ký của bản Pinmo cũ (bản còn đăng nhập).
///
/// Bản cũ lưu mỗi tài khoản một file `pinmo_<mã tài khoản>.db`,
/// ảnh nằm trong thư mục con `anh/<mã tài khoản>/`.
/// Hàm này chỉ ĐỌC file cũ rồi chép chữ sang kho mới [khoMoi].
/// File cũ và ảnh cũ vẫn nằm yên chỗ cũ, không bị xóa hay di chuyển.
Future<void> gopDuLieuCu(
  DatabaseFactory boMay,
  String thuMucDuLieu,
  Database khoMoi,
) async {
  final mauTenFileCu = RegExp(r'^pinmo(?:_(.+))?\.db$');

  await for (final file in Directory(thuMucDuLieu).list()) {
    final tenFile = p.basename(file.path);
    final khop = mauTenFileCu.firstMatch(tenFile);
    if (khop == null) continue;

    // File này đã gộp ở lần mở app trước thì bỏ qua.
    final daGop = await khoMoi.query(
      'file_da_gop',
      where: 'ten = ?',
      whereArgs: [tenFile],
    );
    if (daGop.isNotEmpty) continue;

    try {
      final maTaiKhoan = khop.group(1) ?? '';
      await _gopMotFile(boMay, file.path, tenFile, maTaiKhoan, khoMoi);
    } catch (loi) {
      // Một file hỏng không được làm app không mở được. Lần sau mở app sẽ thử lại.
      debugPrint('Không gộp được $tenFile: $loi');
    }
  }
}

Future<void> _gopMotFile(
  DatabaseFactory boMay,
  String duongDan,
  String tenFile,
  String maTaiKhoan,
  Database khoMoi,
) async {
  final khoCu = await boMay.openDatabase(duongDan);
  try {
    final cacAnh = await khoCu.query('khoanh_khac', orderBy: 'id');
    final cacBai = await khoCu.query('nhat_ky', orderBy: 'id');
    final anhCuaBai = await khoCu.query('nhat_ky_anh', orderBy: 'thu_tu');

    // Ảnh cũ nằm trong thư mục con của tài khoản, nên thêm tên thư mục vào trước.
    String tenAnhMoi(Object? tenCu) => p.posix.join(maTaiKhoan, '$tenCu');

    // Gộp cả file trong một giao dịch: hoặc xong hết, hoặc không ghi gì.
    await khoMoi.transaction((giaoDich) async {
      // 1. Ảnh chụp nhanh: mỗi ảnh thành một mục.
      for (final anh in cacAnh) {
        await giaoDich.insert('muc_nhat_ky', {
          'anh': tenAnhMoi(anh['anh']),
          'ghi_chu': anh['ghi_chu'],
          'thoi_gian': anh['thoi_gian'],
          'dia_diem': anh['dia_diem'],
        });
      }

      // 2. Bài nhật ký: bài có nhiều ảnh thì tách mỗi ảnh một mục.
      for (final bai in cacBai) {
        final tenCacAnh = [
          for (final dong in anhCuaBai)
            if (dong['nhat_ky_id'] == bai['id']) tenAnhMoi(dong['anh']),
        ];
        // Bài không có ảnh vẫn được giữ lại thành một mục chỉ có chữ.
        if (tenCacAnh.isEmpty) tenCacAnh.add('');

        // Chèn ngược để ảnh đầu tiên (ảnh mang lời ghi) đứng trên cùng.
        for (var i = tenCacAnh.length - 1; i >= 0; i--) {
          await giaoDich.insert('muc_nhat_ky', {
            'anh': tenCacAnh[i],
            'ghi_chu': i == 0 ? _ghepLoiGhi(bai) : '',
            'thoi_gian': bai['thoi_gian'],
            'dia_diem': bai['dia_diem'],
          });
        }
      }

      // 3. Đánh dấu đã gộp file này.
      await giaoDich.insert('file_da_gop', {'ten': tenFile});
    });
  } finally {
    await khoCu.close();
  }
}

/// Ghép tâm trạng, thời tiết, tiêu đề và nội dung của bài cũ thành một lời ghi chú.
String _ghepLoiGhi(Map<String, Object?> bai) {
  final bieuTuong = [
    bai['tam_trang'],
    bai['thoi_tiet'],
  ].whereType<String>().join(' ');
  return [
    bieuTuong,
    bai['tieu_de'] as String,
    bai['noi_dung'] as String,
  ].where((doan) => doan.isNotEmpty).join('\n');
}
