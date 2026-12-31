import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/models/muc_nhat_ky.dart';
import 'package:pinmo/utils/giao_dien.dart';
import 'package:pinmo/utils/ngay_gio.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

/// Màn xem một mục nhật ký: ảnh to, ghi chú đầy đủ,
/// cùng các nút sửa ghi chú, lưu ảnh về máy và xóa.
class ManXemAnh extends StatelessWidget {
  final int idMuc;
  const ManXemAnh(this.idMuc, {super.key});

  /// Chép ảnh vào Thư viện ảnh của điện thoại, trong album "Pinmo".
  Future<void> _luuVeMay(BuildContext context, MucNhatKy muc) async {
    String ketQua;
    try {
      await Gal.putImage(khoNhatKy.duongDanAnh(muc.tenFileAnh), album: 'Pinmo');
      ketQua = dich('Đã lưu vào máy');
    } catch (loi) {
      debugPrint('Lưu ảnh về máy lỗi: $loi');
      ketQua = dich('Không lưu được ảnh');
    }
    if (context.mounted) thongBao(context, ketQua);
  }

  /// Hiện hộp thoại để sửa lời ghi chú.
  Future<void> _suaGhiChu(BuildContext context, MucNhatKy muc) async {
    var ghiChuMoi = muc.ghiChu;
    final dongY = await _hienHopThoai(
      context,
      tieuDe: dich('Sửa ghi chú'),
      noiDung: TextFormField(
        initialValue: muc.ghiChu,
        onChanged: (chu) => ghiChuMoi = chu,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        textCapitalization: TextCapitalization.sentences,
      ),
      chuNutDongY: dich('Lưu'),
    );
    if (!dongY || !context.mounted) return;
    await lamVaBaoLoi(
      context,
      () => khoNhatKy.suaGhiChu(muc.id, ghiChuMoi.trim()),
    );
  }

  /// Hỏi lại rồi mới xóa.
  Future<void> _xoa(BuildContext context, MucNhatKy muc) async {
    final dongY = await _hienHopThoai(
      context,
      noiDung: Text(dich('Xóa mục này? Không hoàn tác được.')),
      chuNutDongY: dich('Xóa'),
    );
    if (!dongY || !context.mounted) return;
    final xong = await lamVaBaoLoi(context, () => khoNhatKy.xoa(muc));
    // Xóa xong thì quay về màn trước.
    if (xong && context.mounted) Navigator.pop(context);
  }

  /// Hộp thoại có nút "Hủy" và nút đồng ý. Trả về true khi người dùng đồng ý.
  Future<bool> _hienHopThoai(
    BuildContext context, {
    String? tieuDe,
    required Widget noiDung,
    required String chuNutDongY,
  }) async {
    final traLoi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: tieuDe == null ? null : Text(tieuDe),
        content: SingleChildScrollView(child: noiDung),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(dich('Hủy')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(chuNutDongY),
          ),
        ],
      ),
    );
    return traLoi ?? false;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: khoNhatKy,
    builder: (context, _) {
      final muc = khoNhatKy.tim(idMuc);
      // Mục vừa bị xóa: để trang trống trong lúc màn hình đóng lại.
      if (muc == null) return const Scaffold();
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: dich('Sửa ghi chú'),
              onPressed: () => _suaGhiChu(context, muc),
              icon: const Icon(Icons.edit_outlined),
            ),
            if (muc.coAnh)
              IconButton(
                tooltip: dich('Lưu về máy'),
                onPressed: () => _luuVeMay(context, muc),
                icon: const Icon(Icons.download_rounded),
              ),
            IconButton(
              tooltip: dich('Xóa'),
              onPressed: () => _xoa(context, muc),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (muc.coAnh) AnhVuong(muc.tenFileAnh, boGoc: 28),
            const SizedBox(height: 16),
            Text(
              '${chuGio(muc.thoiGian)} · ${chuNgay(muc.thoiGian)}',
              style: const TextStyle(color: mauChuPhu),
            ),
            // Địa điểm chỉ có ở các mục lấy từ bản cũ.
            if (muc.diaDiem.isNotEmpty)
              Text(
                '📍 ${muc.diaDiem}',
                style: const TextStyle(color: mauChuPhu),
              ),
            const SizedBox(height: 12),
            Text(
              muc.ghiChu.isEmpty ? dich('Chưa có ghi chú') : muc.ghiChu,
              style: const TextStyle(fontSize: 18),
            ),
          ],
        ),
      );
    },
  );
}
