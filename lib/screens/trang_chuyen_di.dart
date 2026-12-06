import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/data/dong_bo.dart';
import 'package:pinmo/data/tai_khoan.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/chi_tiet_chuyen.dart';
import 'package:pinmo/screens/form_chuyen_di.dart';
import 'package:pinmo/screens/tim_kiem.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

Future<void> moForm(BuildContext context, [ChuyenDi? cu]) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => FormChuyenDi(cu: cu)),
);

String nhanTrangThai(ChuyenDi c, DateTime hom) => switch (c.trangThai(hom)) {
  TrangThai.sapToi => tr('Còn {} ngày', [c.conNgay(hom)]),
  TrangThai.dangDi => tr('Ngày {}/{}', [c.ngayThu(hom), c.tongNgay]),
  TrangThai.daXong => tr('Đã xong'),
};

/// Nút tài khoản: email, đăng xuất, xóa tài khoản.
class MenuTaiKhoan extends StatelessWidget {
  const MenuTaiKhoan({super.key});

  Future<void> _dangXuat(BuildContext context) async {
    if (await hoi(
          context,
          tr('Đăng xuất? Dữ liệu vẫn được giữ trên máy và trên mây.'),
          dongY: tr('Đăng xuất'),
        ) &&
        context.mounted) {
      await thu(context, () async {
        await dongBo?.dung();
        await taiKhoan.dichVu.dangXuat();
      });
    }
  }

  /// Hỏi lại và xin mật khẩu (tài khoản Google thì đăng nhập Google lại).
  /// Trả về null nếu hủy, '' nếu tài khoản Google.
  Future<String?> _hoiXoa(BuildContext context) {
    final google = taiKhoan.nguoiDung?.google ?? false;
    final o = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Xóa tài khoản?')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              tr(
                'Mọi chuyến đi, nhật ký và ảnh trên máy này và trên mây sẽ bị xóa. Không hoàn tác được.',
              ),
            ),
            if (google)
              Text(tr('Bạn sẽ cần chọn lại tài khoản Google để xác nhận.'))
            else
              TextField(
                controller: o,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: tr('Mật khẩu để xác nhận'),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Hủy')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, google ? '' : o.text),
            child: Text(tr('Xóa tài khoản')),
          ),
        ],
      ),
    );
  }

  Future<void> _xoaTaiKhoan(BuildContext context) async {
    final mk = await _hoiXoa(context);
    if (mk == null || !context.mounted) return;
    final dv = taiKhoan.dichVu;
    await thu(context, () async {
      // Xác nhận trước để không xóa dữ liệu rồi mới biết sai mật khẩu.
      await dv.xacNhan(mk.isEmpty ? null : mk);
      await dongBo?.xoaTrenMay();
      await csdl.xoaHet();
      await dv.xoa();
    });
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: tr('Tài khoản'),
    icon: CircleAvatar(
      radius: 20,
      backgroundColor: xanhNhat,
      foregroundColor: Colors.black,
      child: Text(
        taiKhoan.email.isEmpty ? '?' : taiKhoan.email[0].toUpperCase(),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    position: PopupMenuPosition.under,
    onSelected: (chon) => switch (chon) {
      0 => doiNgonNguKia(),
      1 => _dangXuat(context),
      _ => _xoaTaiKhoan(context),
    },
    itemBuilder: (context) {
      final m = Theme.of(context).colorScheme;
      final email = taiKhoan.email;
      return [
        PopupMenuItem(
          enabled: false,
          child: Row(
            spacing: 12,
            children: [
              CircleAvatar(
                backgroundColor: m.primaryContainer,
                foregroundColor: m.onPrimaryContainer,
                child: Text(
                  email.isEmpty ? '?' : email[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Tài khoản trên máy này'),
                      style: TextStyle(fontSize: 12, color: m.onSurfaceVariant),
                    ),
                    Text(
                      email,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: m.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 0,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate),
            title: Text(tenNgonNguKia),
          ),
        ),
        PopupMenuItem(
          value: 1,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout),
            title: Text(tr('Đăng xuất')),
          ),
        ),
        PopupMenuItem(
          value: 2,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            iconColor: m.error,
            textColor: m.error,
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(tr('Xóa tài khoản')),
          ),
        ),
      ];
    },
  );
}

/// Ảnh bìa chuyến: ảnh bìa đã chọn, không có thì ảnh chụp mới nhất, rồi nền màu.
class AnhBiaChuyen extends StatelessWidget {
  final ChuyenDi c;
  const AnhBiaChuyen(this.c, {super.key});

  static const _nen = DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFCFEEFB), Color(0xFF4FB3E0)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Icon(Icons.landscape_rounded, size: 40, color: Colors.white70),
  );

  @override
  Widget build(BuildContext context) {
    final ds = csdl.khoanhKhacCua(c.id!);
    final ten = c.anhBia ?? (ds.isEmpty ? null : ds.first.anh);
    if (ten == null) return _nen;
    return Image.file(
      File(csdl.duongDanAnh(ten)),
      fit: BoxFit.cover,
      cacheWidth: 800,
      errorBuilder: (_, _, _) => _nen,
    );
  }
}

class TrangChuyenDi extends StatelessWidget {
  const TrangChuyenDi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Chuyến đi')),
        actions: [
          IconButton(
            tooltip: tr('Yêu thích'),
            onPressed: () =>
                moTrang(context, const TrangTimKiem(chiYeuThich: true)),
            icon: const Icon(Icons.star_border),
          ),
          IconButton(
            tooltip: tr('Tìm kiếm'),
            onPressed: () => moTrang(context, const TrangTimKiem()),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => moForm(context),
        icon: const Icon(Icons.add),
        label: Text(tr('Thêm chuyến')),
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
            return Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  tr('Chưa có chuyến đi nào.\nBấm "Thêm chuyến" để bắt đầu.'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final tieuDe = {
            TrangThai.dangDi: tr('Đang đi'),
            TrangThai.sapToi: tr('Sắp tới'),
            TrangThai.daXong: tr('Đã xong'),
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
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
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
          tr('Xóa chuyến "{}"? Không hoàn tác được.', [c.ten]),
          dongY: tr('Xóa'),
        ) &&
        context.mounted) {
      await thu(context, () => csdl.xoaChuyen(c));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mau = Theme.of(context).colorScheme;
    final chu = Theme.of(context).textTheme;
    final soAnh = csdl.khoanhKhacCua(c.id!).length;
    final soBai = csdl.nhatKyCua(c.id!).length;
    final chi = csdl.chiTieuCua(c.id!).fold(0, (s, x) => s + x.soTien);
    const trang = TextStyle(color: Colors.white);
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: mau.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => moTrang(context, TrangChiTiet(c.id!)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 170,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnhBiaChuyen(c),
                  // Nền tối phía dưới để chữ trắng dễ đọc trên mọi ảnh.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                        stops: [0.45, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        nhanTrangThai(c, hom),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: mau.primary,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: PopupMenuButton<bool>(
                      tooltip: tr('Tùy chọn'),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black26,
                      ),
                      iconColor: Colors.white,
                      onSelected: (sua) =>
                          sua ? moForm(context, c) : _xoa(context),
                      itemBuilder: (_) => [
                        PopupMenuItem(value: true, child: Text(tr('Sửa'))),
                        PopupMenuItem(value: false, child: Text(tr('Xóa'))),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.ten,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: chu.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Row(
                          spacing: 4,
                          children: [
                            const Icon(
                              Icons.place_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            Expanded(
                              child: Text(
                                c.noiDen,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: trang,
                              ),
                            ),
                          ],
                        ),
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
                spacing: 8,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      Icon(Icons.event_rounded, size: 18, color: mau.primary),
                      Flexible(
                        child: Text(
                          '${dinhDangNgay(c.ngayDi)} – ${dinhDangNgay(c.ngayVe)}'
                          ' · ${dem(c.tongNgay, 'ngày')}',
                          style: chu.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      nhanSo(
                        context,
                        Icons.photo_camera_rounded,
                        dem(soAnh, 'ảnh'),
                      ),
                      nhanSo(
                        context,
                        Icons.menu_book_rounded,
                        dem(soBai, 'bài'),
                      ),
                      if (chi > 0)
                        nhanSo(
                          context,
                          Icons.payments_rounded,
                          dinhDangTien(chi),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Viên số liệu nhỏ: icon + chữ (số ảnh, số bài, tiền đã chi).
Widget nhanSo(BuildContext context, IconData icon, String chu) {
  final mau = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: mau.secondaryContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 16, color: mau.onSecondaryContainer),
        Text(
          chu,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: mau.onSecondaryContainer,
          ),
        ),
      ],
    ),
  );
}
