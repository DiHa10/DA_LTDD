import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'chia_se.dart';
import 'chup_nhanh.dart';
import 'co_so_du_lieu.dart';
import 'ke_hoach.dart';
import 'mo_hinh.dart';
import 'nhat_ky.dart';
import 'tien_ich.dart';
import 'trang_chuyen_di.dart';

Future<void> moTrang(BuildContext context, Widget trang) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => trang));

/// Ảnh vuông kiểu Locket.
// shortcut: file gốc giữ nguyên tỉ lệ, chỉ cắt vuông khi hiển thị; cắt hẳn file nếu cần chia sẻ ảnh vuông.
class AnhVuong extends StatelessWidget {
  final String ten;
  final double bo;
  const AnhVuong(this.ten, {super.key, this.bo = 12});

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(bo),
      child: Image.file(
        File(csdl.duongDanAnh(ten)),
        fit: BoxFit.cover,
        cacheWidth: 600,
        errorBuilder: (_, _, _) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    ),
  );
}

/// "Ngày N · dd/MM/yyyy" nếu [ngay] nằm trong chuyến, không thì chỉ ngày.
String tieuDeNgay(ChuyenDi c, DateTime ngay) {
  final thu = soNgay(c.ngayDi, ngay) + 1;
  return thu >= 1 && thu <= c.tongNgay
      ? 'Ngày $thu · ${dinhDangNgay(ngay)}'
      : dinhDangNgay(ngay);
}

/// Nhóm theo ngày, giữ thứ tự của [ds].
Map<DateTime, List<T>> theoNgay<T>(List<T> ds, DateTime Function(T) luc) {
  final kq = <DateTime, List<T>>{};
  for (final x in ds) {
    (kq[chiNgay(luc(x))] ??= []).add(x);
  }
  return kq;
}

Widget trongRong(String chu) => Center(
  child: Padding(
    padding: const EdgeInsets.all(32),
    child: Text(chu, textAlign: TextAlign.center),
  ),
);

Widget tieuDeMuc(BuildContext context, String chu) => Padding(
  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
  child: Text(chu, style: Theme.of(context).textTheme.titleMedium),
);

class TrangChiTiet extends StatefulWidget {
  final int chuyenId;
  const TrangChiTiet(this.chuyenId, {super.key});

  @override
  State<TrangChiTiet> createState() => _TrangChiTietState();
}

class _TrangChiTietState extends State<TrangChiTiet>
    with SingleTickerProviderStateMixin {
  static const _tab = [
    'Ảnh',
    'Nhật ký',
    'Timeline',
    'Album',
    'Lịch trình',
    'Hành lý',
    'Chi tiêu',
  ];
  late final _tc = TabController(length: _tab.length, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  Widget? _nut(ChuyenDi c) => switch (_tc.index) {
    0 => FloatingActionButton.extended(
      onPressed: () => moTrang(context, ChupNhanh(chuyenId: c.id)),
      icon: const Icon(Icons.photo_camera),
      label: const Text('Chụp nhanh'),
    ),
    1 => FloatingActionButton.extended(
      onPressed: () => moTrang(context, FormNhatKy(chuyenId: c.id!)),
      icon: const Icon(Icons.edit_note),
      label: const Text('Viết nhật ký'),
    ),
    5 => FloatingActionButton.extended(
      onPressed: () => TabHanhLy.them(context, c.id!),
      icon: const Icon(Icons.add),
      label: const Text('Thêm đồ'),
    ),
    6 => FloatingActionButton.extended(
      onPressed: () => TabChiTieu.sua(context, c),
      icon: const Icon(Icons.add),
      label: const Text('Thêm chi tiêu'),
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: csdl,
    builder: (context, _) {
      final c = csdl.timChuyen(widget.chuyenId);
      // Chuyến vừa bị xóa: trang sẽ được đóng ngay sau đó.
      if (c == null) return const Scaffold();
      return Scaffold(
        appBar: AppBar(
          title: Text(c.ten),
          actions: [
            IconButton(
              tooltip: 'Sửa chuyến',
              onPressed: () => moForm(context, c),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(76),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${c.noiDen} · ${dinhDangNgay(c.ngayDi)} – '
                    '${dinhDangNgay(c.ngayVe)} · ${nhanTrangThai(c, homNay())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TabBar(
                  controller: _tc,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final t in _tab) Tab(text: t)],
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: _nut(c),
        body: TabBarView(
          controller: _tc,
          children: [
            _TabAnh(c),
            TabNhatKy(c),
            TabTimeline(c),
            TabAlbum(c),
            TabLichTrinh(c),
            TabHanhLy(c),
            TabChiTieu(c),
          ],
        ),
      );
    },
  );
}

class _TabAnh extends StatelessWidget {
  final ChuyenDi c;
  const _TabAnh(this.c);

  @override
  Widget build(BuildContext context) {
    final ds = csdl.khoanhKhacCua(c.id!);
    if (ds.isEmpty) {
      return trongRong(
        'Chưa có ảnh nào.\nBấm "Chụp nhanh" để lưu khoảnh khắc.',
      );
    }
    return CustomScrollView(
      slivers: [
        for (final MapEntry(key: ngay, value: anh) in theoNgay(
          ds,
          (k) => k.thoiGian,
        ).entries) ...[
          SliverToBoxAdapter(child: tieuDeMuc(context, tieuDeNgay(c, ngay))),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.count(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [for (final k in anh) _OAnh(k)],
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

class _OAnh extends StatelessWidget {
  final KhoanhKhac k;
  const _OAnh(this.k);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: k.ghiChu.isEmpty ? 'Ảnh lúc ${dinhDangGio(k.thoiGian)}' : k.ghiChu,
    child: GestureDetector(
      onTap: () => moTrang(context, XemKhoanhKhac(k.id!)),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.antiAlias,
        children: [
          AnhVuong(k.anh, bo: 10),
          if (k.ghiChu.isNotEmpty)
            Positioned(
              left: 6,
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  k.ghiChu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          if (k.nhatKyId != null)
            const Positioned(
              right: 4,
              top: 4,
              child: Icon(Icons.menu_book, color: Colors.white, size: 18),
            ),
          if (k.yeuThich)
            const Positioned(
              left: 4,
              top: 4,
              child: Icon(Icons.star, color: Color(0xFFFFB300), size: 18),
            ),
        ],
      ),
    ),
  );
}

class XemKhoanhKhac extends StatelessWidget {
  final int id;
  const XemKhoanhKhac(this.id, {super.key});

  Future<void> _xoa(BuildContext context, KhoanhKhac k) async {
    if (await hoi(context, 'Xóa ảnh này? Không hoàn tác được.', dongY: 'Xóa') &&
        context.mounted &&
        await thu(context, () => csdl.xoaKhoanhKhac(k)) &&
        context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: csdl,
    builder: (context, _) {
      final k = csdl.timKhoanhKhac(id);
      if (k == null) return const Scaffold();
      final nk = k.nhatKyId == null ? null : csdl.timNhatKy(k.nhatKyId!);
      final chu = Theme.of(context).textTheme;
      return Scaffold(
        appBar: AppBar(
          actions: [
            NutYeuThich('khoanh_khac', k.id!, k.yeuThich),
            IconButton(
              tooltip: 'Chia sẻ',
              onPressed: () => chiaSeKhoanhKhac(context, k),
              icon: const Icon(Icons.share_outlined),
            ),
            IconButton(
              tooltip: 'Xóa ảnh',
              onPressed: () => _xoa(context, k),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AnhVuong(k.anh, bo: 28),
            const SizedBox(height: 16),
            if (k.ghiChu.isNotEmpty)
              Text(
                k.ghiChu,
                textAlign: TextAlign.center,
                style: chu.titleLarge,
              ),
            const SizedBox(height: 8),
            Text(
              '${dinhDangGio(k.thoiGian)} · ${dinhDangNgay(k.thoiGian)}',
              textAlign: TextAlign.center,
            ),
            if (k.diaDiem.isNotEmpty) Center(child: DongDiaDiem(k.diaDiem)),
            const SizedBox(height: 24),
            if (nk == null)
              FilledButton.icon(
                onPressed: () =>
                    moTrang(context, FormNhatKy(chuyenId: k.chuyenId, tu: k)),
                icon: const Icon(Icons.edit_note),
                label: const Text('Viết nhật ký'),
              )
            else
              OutlinedButton.icon(
                onPressed: () => moTrang(context, XemNhatKy(nk.id!)),
                icon: const Icon(Icons.menu_book),
                label: const Text('Đã viết nhật ký · Xem'),
              ),
          ],
        ),
      );
    },
  );
}
