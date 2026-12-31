import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/models/muc_nhat_ky.dart';
import 'package:pinmo/screens/man_xem_anh.dart';
import 'package:pinmo/utils/giao_dien.dart';
import 'package:pinmo/utils/ngay_gio.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

/// Màn nhật ký: mọi ảnh và ghi chú, xếp theo ngày, mới nhất ở trên.
class ManNhatKy extends StatelessWidget {
  const ManNhatKy({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dich('Nhật ký'))),
    // Kho đổi dữ liệu thì danh sách tự vẽ lại.
    body: ListenableBuilder(
      listenable: khoNhatKy,
      builder: (context, _) {
        final danhSach = khoNhatKy.danhSach;
        if (danhSach.isEmpty) {
          return ChuGiuaMan(
            dich('Nhật ký còn trống.\nHãy chụp tấm ảnh đầu tiên.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          itemCount: danhSach.length,
          itemBuilder: (context, i) {
            final muc = danhSach[i];
            // Mục đầu tiên của mỗi ngày thì hiện thêm tiêu đề ngày ở trên.
            final sangNgayMoi =
                i == 0 || !cungNgay(muc.thoiGian, danhSach[i - 1].thoiGian);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sangNgayMoi)
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 8),
                    child: Text(
                      tieuDeNgay(muc.thoiGian),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                _TheNhatKy(muc),
              ],
            );
          },
        );
      },
    ),
  );
}

/// Một thẻ trong danh sách: ảnh nhỏ bên trái, ghi chú và giờ bên phải.
class _TheNhatKy extends StatelessWidget {
  final MucNhatKy muc;
  const _TheNhatKy(this.muc);

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => moMan(context, ManXemAnh(muc.id)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          spacing: 14,
          children: [
            if (muc.coAnh) SizedBox(width: 88, child: AnhVuong(muc.tenFileAnh)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    muc.ghiChu.isEmpty ? dich('Chưa có ghi chú') : muc.ghiChu,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      color: muc.ghiChu.isEmpty ? mauChuPhu : null,
                    ),
                  ),
                  Text(
                    chuGio(muc.thoiGian),
                    style: const TextStyle(color: mauChuPhu),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
