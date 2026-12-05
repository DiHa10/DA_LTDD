import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'chi_tiet_chuyen.dart';
import 'chia_se.dart';
import 'co_so_du_lieu.dart';
import 'mo_hinh.dart';
import 'tien_ich.dart';

const _toiDaAnh = 10;

/// Ảnh trong form: [ten] là file đã nằm trong app, [nguon] là ảnh mới chưa chép.
typedef _Anh = ({String? ten, String? nguon});

/// Thêm bài ([cu] null), sửa bài [cu], hoặc viết từ ảnh chụp nhanh [tu].
class FormNhatKy extends StatefulWidget {
  final int chuyenId;
  final NhatKy? cu;
  final KhoanhKhac? tu;
  const FormNhatKy({super.key, required this.chuyenId, this.cu, this.tu});

  @override
  State<FormNhatKy> createState() => _FormNhatKyState();
}

class _FormNhatKyState extends State<FormNhatKy> {
  final _form = GlobalKey<FormState>();
  late final ChuyenDi _chuyen = csdl.timChuyen(widget.chuyenId)!;
  late final _tieuDe = TextEditingController(
    text: widget.cu?.tieuDe ?? widget.tu?.ghiChu,
  );
  late final _noiDung = TextEditingController(text: widget.cu?.noiDung);
  late final _diaDiem = TextEditingController(
    text: widget.cu?.diaDiem ?? widget.tu?.diaDiem ?? _chuyen.noiDen,
  );
  late DateTime _luc =
      widget.cu?.thoiGian ?? widget.tu?.thoiGian ?? _lucMacDinh();
  late String? _tamTrang = widget.cu?.tamTrang;
  late String? _thoiTiet = widget.cu?.thoiTiet;
  late final List<_Anh> _anh = [
    for (final t in widget.cu?.anh ?? const <String>[]) (ten: t, nguon: null),
    if (widget.tu != null) (ten: null, nguon: csdl.duongDanAnh(widget.tu!.anh)),
  ];
  bool _dangLuu = false;

  /// Bây giờ nếu đang trong chuyến, không thì ngày đầu chuyến.
  DateTime _lucMacDinh() {
    final now = DateTime.now();
    final ngay = chiNgay(now);
    return ngay.isBefore(_chuyen.ngayDi) || ngay.isAfter(_chuyen.ngayVe)
        ? _chuyen.ngayDi.add(Duration(hours: now.hour, minutes: now.minute))
        : now;
  }

  @override
  void dispose() {
    _tieuDe.dispose();
    _noiDung.dispose();
    _diaDiem.dispose();
    super.dispose();
  }

  Future<void> _chonNgay() async {
    final ngay = await showDatePicker(
      context: context,
      firstDate: _chuyen.ngayDi,
      lastDate: _chuyen.ngayVe,
      initialDate:
          chiNgay(_luc).isBefore(_chuyen.ngayDi) ||
              chiNgay(_luc).isAfter(_chuyen.ngayVe)
          ? _chuyen.ngayDi
          : chiNgay(_luc),
    );
    if (ngay != null) {
      setState(
        () => _luc = ngay.add(Duration(hours: _luc.hour, minutes: _luc.minute)),
      );
    }
  }

  Future<void> _themAnh() => thu(context, () async {
    final ds = await ImagePicker().pickMultiImage(
      maxWidth: 1600,
      imageQuality: 85,
      limit: _toiDaAnh - _anh.length,
    );
    setState(() {
      for (final f in ds.take(_toiDaAnh - _anh.length)) {
        _anh.add((ten: null, nguon: f.path));
      }
    });
  });

  Future<void> _luu() async {
    if (!_form.currentState!.validate() || _dangLuu) return;
    setState(() => _dangLuu = true);
    final daChep = <String>[];
    final ok = await thu(context, () async {
      final ten = <String>[];
      for (final a in _anh) {
        if (a.ten != null) {
          ten.add(a.ten!);
        } else {
          final moi = await csdl.luuAnh(a.nguon!);
          daChep.add(moi);
          ten.add(moi);
        }
      }
      await csdl.luuNhatKy(
        NhatKy(
          id: widget.cu?.id,
          chuyenId: widget.chuyenId,
          thoiGian: _luc,
          tieuDe: _tieuDe.text.trim(),
          noiDung: _noiDung.text.trim(),
          diaDiem: _diaDiem.text.trim(),
          tamTrang: _tamTrang,
          thoiTiet: _thoiTiet,
          anh: ten,
        ),
        tu: widget.tu,
      );
    });
    // Lưu hỏng: bỏ các file vừa chép để không để rác.
    if (!ok) {
      for (final a in daChep) {
        await csdl.xoaAnh(a);
      }
    }
    if (!mounted) return;
    setState(() => _dangLuu = false);
    if (ok) Navigator.pop(context);
  }

  Widget _chonEmoji(
    String nhan,
    List<String> ds,
    String? chon,
    void Function(String?) doi,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(nhan),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (final e in ds)
            ChoiceChip(
              label: Text(e, style: const TextStyle(fontSize: 20)),
              selected: chon == e,
              onSelected: (on) => setState(() => doi(on ? e : null)),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    String? batBuoc(String? v) =>
        (v ?? '').trim().isEmpty ? 'Không được để trống' : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cu == null ? 'Viết nhật ký' : 'Sửa nhật ký'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: 104,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (i, a) in _anh.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(a.nguon ?? csdl.duongDanAnh(a.ten!)),
                              width: 104,
                              height: 104,
                              fit: BoxFit.cover,
                              cacheWidth: 300,
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 104,
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton.filledTonal(
                              tooltip: 'Bỏ ảnh ${i + 1}',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => setState(() => _anh.removeAt(i)),
                              icon: const Icon(Icons.close, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_anh.length < _toiDaAnh)
                    InkWell(
                      onTap: _themAnh,
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        width: 104,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_photo_alternate_outlined),
                            Text(
                              'Thêm ảnh\n${_anh.length}/$_toiDaAnh',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(
                '${tieuDeNgay(_chuyen, _luc)} · ${dinhDangGio(_luc)}',
              ),
              // Bài viết từ ảnh giữ đúng giờ chụp.
              trailing: widget.tu == null ? const Icon(Icons.edit) : null,
              onTap: widget.tu == null ? _chonNgay : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tieuDe,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tiêu đề'),
              validator: batBuoc,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _diaDiem,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Địa điểm',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 16),
            _chonEmoji(
              'Tâm trạng',
              tamTrangDs,
              _tamTrang,
              (e) => _tamTrang = e,
            ),
            const SizedBox(height: 12),
            _chonEmoji(
              'Thời tiết',
              thoiTietDs,
              _thoiTiet,
              (e) => _thoiTiet = e,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noiDung,
              minLines: 6,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nội dung',
                hintText: 'Hôm nay thế nào?',
                alignLabelWithHint: true,
              ),
              validator: batBuoc,
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _dangLuu ? null : _luu,
              child: const Text('Lưu nhật ký'),
            ),
          ],
        ),
      ),
    );
  }
}

String _camXuc(NhatKy n) => [?n.tamTrang, ?n.thoiTiet].join(' ');

class XemNhatKy extends StatelessWidget {
  final int id;
  const XemNhatKy(this.id, {super.key});

  Future<void> _xoa(BuildContext context, NhatKy n) async {
    if (await hoi(
          context,
          'Xóa bài "${n.tieuDe}" cùng ảnh trong bài? Không hoàn tác được.',
          dongY: 'Xóa',
        ) &&
        context.mounted &&
        await thu(context, () => csdl.xoaNhatKy(n)) &&
        context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: csdl,
    builder: (context, _) {
      final n = csdl.timNhatKy(id);
      if (n == null) return const Scaffold();
      final chu = Theme.of(context).textTheme;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Nhật ký'),
          actions: [
            NutYeuThich('nhat_ky', n.id!, n.yeuThich),
            IconButton(
              tooltip: 'Chia sẻ',
              onPressed: () => chiaSeNhatKy(context, n),
              icon: const Icon(Icons.share_outlined),
            ),
            IconButton(
              tooltip: 'Sửa bài',
              onPressed: () =>
                  moTrang(context, FormNhatKy(chuyenId: n.chuyenId, cu: n)),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Xóa bài',
              onPressed: () => _xoa(context, n),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (n.anh.isNotEmpty)
              SizedBox(
                height: 280,
                child: PageView(
                  controller: PageController(viewportFraction: 0.92),
                  children: [
                    for (final (i, a) in n.anh.indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => moTrang(context, XemAnh(n.anh, i)),
                          child: AnhVuong(a, bo: 20),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(n.tieuDe, style: chu.headlineSmall),
            const SizedBox(height: 4),
            Text(
              [
                '${dinhDangGio(n.thoiGian)} · ${dinhDangNgay(n.thoiGian)}',
                if (_camXuc(n).isNotEmpty) _camXuc(n),
              ].join(' · '),
              style: chu.bodySmall,
            ),
            if (n.diaDiem.isNotEmpty)
              DongDiaDiem(n.diaDiem, kieu: chu.bodySmall),
            const SizedBox(height: 16),
            Text(n.noiDung, style: chu.bodyLarge),
          ],
        ),
      );
    },
  );
}

/// Thẻ tóm tắt một bài nhật ký.
class TheNhatKy extends StatelessWidget {
  final NhatKy n;
  const TheNhatKy(this.n, {super.key});

  @override
  Widget build(BuildContext context) {
    final chu = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: InkWell(
        onTap: () => moTrang(context, XemNhatKy(n.id!)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (n.anh.isNotEmpty)
                SizedBox(width: 72, child: AnhVuong(n.anh.first, bo: 12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      n.tieuDe,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: chu.titleMedium,
                    ),
                    Text(
                      [
                        if (n.yeuThich) '⭐',
                        dinhDangGio(n.thoiGian),
                        if (_camXuc(n).isNotEmpty) _camXuc(n),
                        if (n.anh.length > 1) '${n.anh.length} ảnh',
                      ].join(' · '),
                      style: chu.bodySmall,
                    ),
                    Text(
                      n.noiDung,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
}

/// CN 8: nhật ký theo ngày.
class TabNhatKy extends StatelessWidget {
  final ChuyenDi c;
  const TabNhatKy(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final ds = csdl.nhatKyCua(c.id!);
    if (ds.isEmpty) {
      return trongRong('Chưa có bài nhật ký.\nBấm "Viết nhật ký" để bắt đầu.');
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final MapEntry(key: ngay, value: bai) in theoNgay(
          ds,
          (n) => n.thoiGian,
        ).entries) ...[
          tieuDeMuc(context, tieuDeNgay(c, ngay)),
          for (final n in bai) TheNhatKy(n),
        ],
      ],
    );
  }
}

/// CN 12: dòng thời gian gộp ảnh chụp nhanh và bài nhật ký, cũ nhất trước.
class TabTimeline extends StatelessWidget {
  final ChuyenDi c;
  const TabTimeline(this.c, {super.key});

  static List<(DateTime, Object)> dong(int chuyenId) => [
    for (final k in csdl.khoanhKhacCua(chuyenId)) (k.thoiGian, k),
    for (final n in csdl.nhatKyCua(chuyenId)) (n.thoiGian, n),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  @override
  Widget build(BuildContext context) {
    final ds = dong(c.id!);
    if (ds.isEmpty) return trongRong('Chưa có gì trên dòng thời gian.');
    final mau = Theme.of(context).colorScheme;
    final chu = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 16, 32),
      children: [
        for (final MapEntry(key: ngay, value: muc) in theoNgay(
          ds,
          (x) => x.$1,
        ).entries) ...[
          tieuDeMuc(context, tieuDeNgay(c, ngay)),
          for (final (luc, x) in muc)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 64,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        dinhDangGio(luc),
                        textAlign: TextAlign.center,
                        style: chu.labelMedium,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 20,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        VerticalDivider(color: mau.outlineVariant, width: 2),
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: CircleAvatar(
                            radius: 6,
                            backgroundColor: x is NhatKy
                                ? mau.primary
                                : mau.tertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 10),
                      child: x is NhatKy
                          ? Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: const Icon(Icons.menu_book),
                                title: Text(x.tieuDe),
                                subtitle: _camXuc(x).isEmpty
                                    ? null
                                    : Text(_camXuc(x)),
                                onTap: () => moTrang(context, XemNhatKy(x.id!)),
                              ),
                            )
                          : _DongAnh(x as KhoanhKhac),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _DongAnh extends StatelessWidget {
  final KhoanhKhac k;
  const _DongAnh(this.k);

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => moTrang(context, XemKhoanhKhac(k.id!)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(width: 56, child: AnhVuong(k.anh, bo: 10)),
            Expanded(
              child: Text(
                k.ghiChu.isEmpty ? 'Ảnh chụp nhanh' : k.ghiChu,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// CN 13: toàn bộ ảnh của chuyến (chụp nhanh và trong nhật ký).
class TabAlbum extends StatelessWidget {
  final ChuyenDi c;
  const TabAlbum(this.c, {super.key});

  static List<String> anhCua(int chuyenId) => [
    for (final (_, x) in TabTimeline.dong(chuyenId))
      if (x is KhoanhKhac) x.anh else ...(x as NhatKy).anh,
  ];

  @override
  Widget build(BuildContext context) {
    final ds = anhCua(c.id!);
    if (ds.isEmpty) return trongRong('Chưa có ảnh trong chuyến này.');
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 3,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: [
        for (final (i, a) in ds.indexed)
          GestureDetector(
            onTap: () => moTrang(context, XemAnh(ds, i)),
            child: Semantics(
              button: true,
              label: 'Ảnh ${i + 1}',
              child: AnhVuong(a, bo: 6),
            ),
          ),
      ],
    );
  }
}

/// Xem ảnh toàn màn hình: vuốt ngang để chuyển, chụm để phóng to.
class XemAnh extends StatefulWidget {
  final List<String> ds;
  final int batDau;
  const XemAnh(this.ds, this.batDau, {super.key});

  @override
  State<XemAnh> createState() => _XemAnhState();
}

class _XemAnhState extends State<XemAnh> {
  late int _i = widget.batDau;
  late final _pc = PageController(initialPage: widget.batDau);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text('${_i + 1}/${widget.ds.length}'),
    ),
    body: PageView(
      controller: _pc,
      onPageChanged: (i) => setState(() => _i = i),
      children: [
        for (final a in widget.ds)
          InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: Image.file(
                File(csdl.duongDanAnh(a)),
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
