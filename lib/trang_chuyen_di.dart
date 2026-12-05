import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'chi_tiet_chuyen.dart';
import 'co_so_du_lieu.dart';
import 'form_chuyen_di.dart';
import 'mo_hinh.dart';
import 'tai_khoan.dart';
import 'tien_ich.dart';
import 'tim_kiem.dart';

Future<void> moForm(BuildContext context, [ChuyenDi? cu]) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => FormChuyenDi(cu: cu)),
);

String nhanTrangThai(ChuyenDi c, DateTime hom) => switch (c.trangThai(hom)) {
  TrangThai.sapToi => 'Còn ${c.conNgay(hom)} ngày',
  TrangThai.dangDi => 'Ngày ${c.ngayThu(hom)}/${c.tongNgay}',
  TrangThai.daXong => 'Đã xong',
};

/// Nút tài khoản: email, đăng xuất, xóa tài khoản.
class MenuTaiKhoan extends StatelessWidget {
  final Color? mau;
  const MenuTaiKhoan({super.key, this.mau});

  Future<void> _dangXuat(BuildContext context) async {
    if (await hoi(
          context,
          'Đăng xuất? Dữ liệu vẫn được giữ trên máy.',
          dongY: 'Đăng xuất',
        ) &&
        context.mounted) {
      await thu(context, taiKhoan.ra);
    }
  }

  Future<void> _xoaTaiKhoan(BuildContext context) async {
    if (await hoi(
          context,
          'Xóa tài khoản cùng toàn bộ chuyến đi và ảnh trên máy này? '
          'Không hoàn tác được.',
          dongY: 'Xóa tài khoản',
        ) &&
        context.mounted) {
      await thu(context, () async {
        await csdl.xoaHet();
        await taiKhoan.xoa();
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    tooltip: 'Tài khoản',
    iconColor: mau,
    icon: const Icon(Icons.account_circle_outlined),
    onSelected: (xoa) => xoa ? _xoaTaiKhoan(context) : _dangXuat(context),
    itemBuilder: (_) => [
      PopupMenuItem(enabled: false, child: Text(taiKhoan.email)),
      const PopupMenuItem(value: false, child: Text('Đăng xuất')),
      const PopupMenuItem(value: true, child: Text('Xóa tài khoản')),
    ],
  );
}

class TrangChuyenDi extends StatelessWidget {
  const TrangChuyenDi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyến đi'),
        actions: [
          IconButton(
            tooltip: 'Yêu thích',
            onPressed: () =>
                moTrang(context, const TrangTimKiem(chiYeuThich: true)),
            icon: const Icon(Icons.star_border),
          ),
          IconButton(
            tooltip: 'Tìm kiếm',
            onPressed: () => moTrang(context, const TrangTimKiem()),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => moForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm chuyến'),
      ),
      body: ListenableBuilder(
        listenable: csdl,
        builder: (context, _) {
          final hom = homNay();
          final nhom = {for (final t in TrangThai.values) t: <ChuyenDi>[]};
          for (final c in csdl.chuyenDi) {
            nhom[c.trangThai(hom)]!.add(c);
          }
          // Chuyến đã xong: mới nhất lên đầu.
          nhom[TrangThai.daXong]!.sort((a, b) => b.ngayVe.compareTo(a.ngayVe));
          if (csdl.chuyenDi.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Chưa có chuyến đi nào.\nBấm "Thêm chuyến" để bắt đầu.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          const tieuDe = {
            TrangThai.dangDi: 'Đang đi',
            TrangThai.sapToi: 'Sắp tới',
            TrangThai.daXong: 'Đã xong',
          };
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              for (final MapEntry(key: t, value: ten) in tieuDe.entries)
                if (nhom[t]!.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                    child: Text(
                      '$ten (${nhom[t]!.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final c in nhom[t]!) TheChuyenDi(c, hom),
                ],
            ],
          );
        },
      ),
    );
  }
}

class TheChuyenDi extends StatelessWidget {
  final ChuyenDi c;
  final DateTime hom;
  const TheChuyenDi(this.c, this.hom, {super.key});

  Future<void> _xoa(BuildContext context) async {
    if (await hoi(
          context,
          'Xóa chuyến "${c.ten}"? Không hoàn tác được.',
          dongY: 'Xóa',
        ) &&
        context.mounted) {
      await thu(context, () => csdl.xoaChuyen(c));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mau = Theme.of(context).colorScheme;
    final chu = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => moTrang(context, TrangChiTiet(c.id!)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 120,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (c.anhBia != null)
                    Image.file(
                      File(csdl.duongDanAnh(c.anhBia!)),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _nenTrong(mau),
                    )
                  else
                    _nenTrong(mau),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Chip(
                      label: Text(nhanTrangThai(c, hom)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: PopupMenuButton<bool>(
                      tooltip: 'Tùy chọn',
                      iconColor: Colors.white,
                      onSelected: (sua) =>
                          sua ? moForm(context, c) : _xoa(context),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: true, child: Text('Sửa')),
                        PopupMenuItem(value: false, child: Text('Xóa')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    c.ten,
                    style: chu.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    spacing: 4,
                    children: [
                      Icon(Icons.place_outlined, size: 16, color: mau.primary),
                      Expanded(child: Text(c.noiDen)),
                    ],
                  ),
                  Text(
                    '${dinhDangNgay(c.ngayDi)} – ${dinhDangNgay(c.ngayVe)}'
                    ' · ${c.tongNgay} ngày',
                    style: chu.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nenTrong(ColorScheme mau) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [mau.primary, mau.tertiary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Icon(
      Icons.landscape_outlined,
      size: 48,
      color: mau.onPrimary.withValues(alpha: 0.6),
    ),
  );
}
