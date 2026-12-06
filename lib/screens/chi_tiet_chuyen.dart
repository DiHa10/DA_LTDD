import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/chup_nhanh.dart';
import 'package:pinmo/screens/ke_hoach.dart';
import 'package:pinmo/screens/nhat_ky.dart';
import 'package:pinmo/screens/trang_chuyen_di.dart';
import 'package:pinmo/utils/chia_se.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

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
      ? tr('Ngày {} · {}', [thu, dinhDangNgay(ngay)])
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

/// Chi tiết chuyến: ảnh bìa thu gọn khi cuộn, 3 mục ở thanh dưới, một nút "+" để thêm.
class TrangChiTiet extends StatefulWidget {
  final int chuyenId;
  const TrangChiTiet(this.chuyenId, {super.key});

  @override
  State<TrangChiTiet> createState() => _TrangChiTietState();
}

class _TrangChiTietState extends State<TrangChiTiet> {
  /// 0 Kỷ niệm, 1 Kế hoạch, 2 Chi tiêu.
  int _muc = 0;

  /// Kỷ niệm: 0 tất cả (dòng thời gian), 1 ảnh, 2 nhật ký.
  int _loc = 0;

  /// Kế hoạch: 0 lịch trình, 1 hành lý.
  int _ke = 0;

  Future<void> _them(ChuyenDi c) async {
    final viec = await showModalBottomSheet<VoidCallback>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        Widget dong(IconData icon, String chu, VoidCallback lam) => ListTile(
          leading: Icon(icon),
          title: Text(chu),
          onTap: () => Navigator.pop(context, lam),
        );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              dong(
                Icons.photo_camera_rounded,
                tr('Chụp nhanh'),
                () => moTrang(this.context, ChupNhanh(chuyenId: c.id)),
              ),
              dong(
                Icons.edit_note_rounded,
                tr('Viết nhật ký'),
                () => moTrang(this.context, FormNhatKy(chuyenId: c.id!)),
              ),
              dong(
                Icons.luggage_rounded,
                tr('Thêm đồ'),
                () => TabHanhLy.them(this.context, c.id!),
              ),
              dong(
                Icons.payments_rounded,
                tr('Thêm chi tiêu'),
                () => TabChiTieu.sua(this.context, c),
              ),
            ],
          ),
        );
      },
    );
    viec?.call();
  }

  Widget _chon(List<String> nhan, int dang, ValueChanged<int> doi) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Wrap(
      spacing: 8,
      children: [
        for (final (i, t) in nhan.indexed)
          ChoiceChip(
            label: Text(t),
            selected: dang == i,
            showCheckmark: false,
            onSelected: (_) => setState(() => doi(i)),
          ),
      ],
    ),
  );

  Widget _noiDung(ChuyenDi c) => switch (_muc) {
    0 => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chon([tr('Tất cả'), tr('Ảnh'), tr('Nhật ký')], _loc, (i) => _loc = i),
        Expanded(
          child: switch (_loc) {
            1 => _TabAnh(c),
            2 => TabNhatKy(c),
            _ => TabTimeline(c),
          },
        ),
      ],
    ),
    1 => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chon([tr('Lịch trình'), tr('Hành lý')], _ke, (i) => _ke = i),
        Expanded(child: _ke == 0 ? TabLichTrinh(c) : TabHanhLy(c)),
      ],
    ),
    _ => TabChiTieu(c),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: csdl,
    builder: (context, _) {
      final c = csdl.timChuyen(widget.chuyenId);
      // Chuyến vừa bị xóa: trang sẽ được đóng ngay sau đó.
      if (c == null) return const Scaffold();
      final mau = Theme.of(context).colorScheme;
      return Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverAppBar(
                pinned: true,
                expandedHeight: 260,
                backgroundColor: mau.primary,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    tooltip: tr('Sửa chuyến'),
                    onPressed: () => moForm(context, c),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
                flexibleSpace: _BiaChiTiet(c),
              ),
            ),
          ],
          // SliverOverlapAbsorber bớt đúng phần thanh tiêu đề đã ghim; chừa lại chỗ đó
          // để nội dung không bị che khi cuộn.
          body: Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight,
            ),
            child: _noiDung(c),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: tr('Thêm'),
          onPressed: () => _them(c),
          child: const Icon(Icons.add_rounded),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _muc,
          onDestinationSelected: (i) => setState(() => _muc = i),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.photo_library_outlined),
              selectedIcon: Icon(Icons.photo_library_rounded),
              label: tr('Kỷ niệm'),
            ),
            NavigationDestination(
              icon: Icon(Icons.checklist_rounded),
              label: tr('Kế hoạch'),
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: tr('Chi tiêu'),
            ),
          ],
        ),
      );
    },
  );
}

/// Ảnh bìa của trang chi tiết. Mở rộng: tên, nơi đến, ngày, số liệu trên ảnh.
/// Thu gọn: chỉ còn tên nhỏ trên thanh tiêu đề.
class _BiaChiTiet extends StatelessWidget {
  final ChuyenDi c;
  const _BiaChiTiet(this.c);

  @override
  Widget build(BuildContext context) {
    final s = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>()!;
    final mo = ((s.currentExtent - s.minExtent) / (s.maxExtent - s.minExtent))
        .clamp(0.0, 1.0);
    final chu = Theme.of(context).textTheme;
    final soAnh = csdl.khoanhKhacCua(c.id!).length;
    final soBai = csdl.nhatKyCua(c.id!).length;
    final chi = csdl.chiTieuCua(c.id!).fold(0, (s, x) => s + x.soTien);
    const trang = TextStyle(color: Colors.white);
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: mo,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnhBiaChuyen(c),
              // Nền tối trên và dưới để chữ, nút trắng dễ đọc trên mọi ảnh.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black38,
                      Colors.transparent,
                      Colors.black87,
                    ],
                    stops: [0, 0.3, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      c.ten,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: chu.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${c.noiDen} · ${dinhDangNgay(c.ngayDi)} – '
                      '${dinhDangNgay(c.ngayVe)} · ${nhanTrangThai(c, homNay())}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: trang,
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
        Positioned(
          left: 72,
          right: 72,
          bottom: 0,
          height: kToolbarHeight,
          child: Opacity(
            opacity: 1 - mo,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                c.ten,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: chu.titleLarge?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabAnh extends StatelessWidget {
  final ChuyenDi c;
  const _TabAnh(this.c);

  @override
  Widget build(BuildContext context) {
    final ds = csdl.khoanhKhacCua(c.id!);
    if (ds.isEmpty) {
      return trongRong(tr('Chưa có ảnh nào.\nBấm + rồi chọn "Chụp nhanh".'));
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
    label: k.ghiChu.isEmpty
        ? tr('Ảnh lúc {}', [dinhDangGio(k.thoiGian)])
        : k.ghiChu,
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
    if (await hoi(
          context,
          tr('Xóa ảnh này? Không hoàn tác được.'),
          dongY: tr('Xóa'),
        ) &&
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
              tooltip: tr('Chia sẻ'),
              onPressed: () => chiaSeKhoanhKhac(context, k),
              icon: const Icon(Icons.share_outlined),
            ),
            IconButton(
              tooltip: tr('Xóa ảnh'),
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
                label: Text(tr('Viết nhật ký')),
              )
            else
              OutlinedButton.icon(
                onPressed: () => moTrang(context, XemNhatKy(nk.id!)),
                icon: const Icon(Icons.menu_book),
                label: Text(tr('Đã viết nhật ký · Xem')),
              ),
          ],
        ),
      );
    },
  );
}
