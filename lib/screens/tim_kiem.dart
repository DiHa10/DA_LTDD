import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/chi_tiet_chuyen.dart';
import 'package:pinmo/screens/nhat_ky.dart';
import 'package:pinmo/screens/trang_chuyen_di.dart';
import 'package:pinmo/utils/ngon_ngu.dart';

/// Tìm trong chuyến đi, bài nhật ký và ghi chú ảnh; lọc mục yêu thích.
class TrangTimKiem extends StatefulWidget {
  final bool chiYeuThich;
  const TrangTimKiem({super.key, this.chiYeuThich = false});

  @override
  State<TrangTimKiem> createState() => _TrangTimKiemState();
}

class _TrangTimKiemState extends State<TrangTimKiem> {
  final _o = TextEditingController();
  late var _yeuThich = widget.chiYeuThich;

  @override
  void dispose() {
    _o.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: TextField(
        controller: _o,
        autofocus: !widget.chiYeuThich,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: tr('Tìm chuyến đi, nhật ký, ảnh…'),
          border: InputBorder.none,
        ),
      ),
      actions: [
        if (_o.text.isNotEmpty)
          IconButton(
            tooltip: tr('Xóa chữ'),
            onPressed: () => setState(_o.clear),
            icon: const Icon(Icons.close),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              avatar: const Icon(Icons.star, color: Color(0xFFFFB300)),
              label: Text(tr('Chỉ yêu thích')),
              selected: _yeuThich,
              showCheckmark: false,
              onSelected: (v) => setState(() => _yeuThich = v),
            ),
          ),
        ),
      ),
    ),
    body: ListenableBuilder(
      listenable: csdl,
      builder: (context, _) => _ketQua(),
    ),
  );

  Widget _ketQua() {
    final q = _o.text.trim();
    if (q.isEmpty && !_yeuThich) {
      return trongRong(
        tr(
          'Gõ tên chuyến, nơi đến, tiêu đề hay ghi chú ảnh.\nTìm không cần gõ dấu.',
        ),
      );
    }
    final chuyen = _yeuThich
        ? const <ChuyenDi>[]
        : [
            for (final c in csdl.chuyenDi)
              if (khop(q, [c.ten, c.noiDen])) c,
          ];
    final bai = [
      for (final n in csdl.nhatKy.reversed)
        if ((!_yeuThich || n.yeuThich) &&
            khop(q, [n.tieuDe, n.noiDung, n.diaDiem]))
          n,
    ];
    final anh = [
      for (final k in csdl.khoanhKhac)
        if ((!_yeuThich || k.yeuThich) && khop(q, [k.ghiChu, k.diaDiem])) k,
    ];
    if (chuyen.isEmpty && bai.isEmpty && anh.isEmpty) {
      return trongRong(
        _yeuThich && q.isEmpty
            ? tr(
                'Chưa có mục yêu thích.\nBấm ☆ trên ảnh hoặc bài nhật ký để lưu vào đây.',
              )
            : tr('Không tìm thấy "{}".', [q]),
      );
    }
    final hom = homNay();
    return CustomScrollView(
      slivers: [
        if (chuyen.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: tieuDeMuc(context, tr('Chuyến đi ({})', [chuyen.length])),
          ),
          SliverList.list(
            children: [
              for (final c in chuyen)
                ListTile(
                  leading: const Icon(Icons.luggage_outlined),
                  title: Text(c.ten),
                  subtitle: Text('${c.noiDen} · ${nhanTrangThai(c, hom)}'),
                  onTap: () => moTrang(context, TrangChiTiet(c.id!)),
                ),
            ],
          ),
        ],
        if (bai.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: tieuDeMuc(context, tr('Nhật ký ({})', [bai.length])),
          ),
          SliverList.list(children: [for (final n in bai) TheNhatKy(n)]),
        ],
        if (anh.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: tieuDeMuc(context, tr('Ảnh ({})', [anh.length])),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.count(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final k in anh)
                  Semantics(
                    button: true,
                    label: k.ghiChu.isEmpty ? tr('Ảnh') : k.ghiChu,
                    child: GestureDetector(
                      onTap: () => moTrang(context, XemKhoanhKhac(k.id!)),
                      child: AnhVuong(k.anh, bo: 10),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}
