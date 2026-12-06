import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/chi_tiet_chuyen.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

/// Vuốt để xóa, có hỏi lại trước.
Widget vuotXoa({
  required Key key,
  required String cauHoi,
  required Future<void> Function() xoa,
  required Widget child,
}) => Builder(
  builder: (context) => Dismissible(
    key: key,
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      color: Theme.of(context).colorScheme.errorContainer,
      child: const Icon(Icons.delete_outline),
    ),
    confirmDismiss: (_) => hoi(context, cauHoi, dongY: tr('Xóa')),
    onDismissed: (_) => thu(context, xoa),
    child: child,
  ),
);

// ---------------- CN 14: lịch trình theo ngày ----------------

class TabLichTrinh extends StatelessWidget {
  final ChuyenDi c;
  const TabLichTrinh(this.c, {super.key});

  Future<void> _sua(
    BuildContext context,
    DateTime ngay, [
    LichTrinh? cu,
  ]) async {
    final viec = TextEditingController(text: cu?.viec);
    String? gio = cu?.gio;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, dat) => AlertDialog(
          title: Text(cu == null ? tr('Thêm việc') : tr('Sửa việc')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: viec,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: tr('Việc cần làm')),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(gio ?? tr('Cả ngày')),
                trailing: gio == null
                    ? null
                    : IconButton(
                        tooltip: tr('Bỏ giờ'),
                        onPressed: () => dat(() => gio = null),
                        icon: const Icon(Icons.close),
                      ),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 8, minute: 0),
                  );
                  if (t != null) {
                    dat(
                      () => gio = dinhDangGio(
                        DateTime(0, 1, 1, t.hour, t.minute),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Hủy')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Lưu')),
            ),
          ],
        ),
      ),
    );
    final chu = viec.text.trim();
    // Không dispose: dialog còn chạy hiệu ứng đóng và vẫn dùng controller.
    if (ok != true || chu.isEmpty || !context.mounted) return;
    await thu(
      context,
      () => csdl.luuDong(
        'lich_trinh',
        LichTrinh(
          id: cu?.id,
          chuyenId: c.id!,
          ngay: ngay,
          gio: gio,
          viec: chu,
          xong: cu?.xong ?? false,
        ).toMap(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = csdl.lichTrinhCua(c.id!);
    final chu = Theme.of(context).textTheme;
    // Ngày của chuyến, cộng ngày của việc cũ nằm ngoài (khi chuyến bị đổi ngày).
    final ngayDs = {
      for (var i = 0; i < c.tongNgay; i++)
        DateTime(c.ngayDi.year, c.ngayDi.month, c.ngayDi.day + i),
      for (final v in ds) v.ngay,
    }.toList()..sort();
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        for (final ngay in ngayDs) ...[
          () {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tieuDeNgay(c, ngay), style: chu.titleMedium),
                  ),
                  TextButton.icon(
                    onPressed: () => _sua(context, ngay),
                    icon: const Icon(Icons.add),
                    label: Text(tr('Thêm')),
                  ),
                ],
              ),
            );
          }(),
          for (final v in ds.where((v) => v.ngay == ngay))
            vuotXoa(
              key: ValueKey('lt${v.id}'),
              cauHoi: tr('Xóa việc "{}"?', [v.viec]),
              xoa: () => csdl.xoaDong('lich_trinh', v.id!),
              child: CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: v.xong,
                title: Text(
                  v.viec,
                  style: v.xong
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
                subtitle: Text(v.gio ?? tr('Cả ngày')),
                secondary: IconButton(
                  tooltip: tr('Sửa việc'),
                  onPressed: () => _sua(context, v.ngay, v),
                  icon: const Icon(Icons.edit_outlined),
                ),
                onChanged: (x) => thu(
                  context,
                  () => csdl.luuDong(
                    'lich_trinh',
                    (v.toMap()..['xong'] = x == true ? 1 : 0),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------- CN 15: checklist hành lý ----------------

class TabHanhLy extends StatelessWidget {
  final ChuyenDi c;
  const TabHanhLy(this.c, {super.key});

  static Future<void> them(BuildContext context, int chuyenId) async {
    final ten = TextEditingController();
    var nhom = nhomHanhLy.last;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, dat) => AlertDialog(
          title: Text(tr('Thêm đồ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ten,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: tr('Tên đồ')),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final n in nhomHanhLy)
                    ChoiceChip(
                      label: Text(tr(n)),
                      selected: nhom == n,
                      onSelected: (_) => dat(() => nhom = n),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Hủy')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Thêm')),
            ),
          ],
        ),
      ),
    );
    final chu = ten.text.trim();

    if (ok != true || chu.isEmpty || !context.mounted) return;
    await thu(
      context,
      () => csdl.luuDong(
        'hanh_ly',
        HanhLy(chuyenId: chuyenId, ten: chu, nhom: nhom).toMap(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = csdl.hanhLyCua(c.id!);
    if (ds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Text(tr('Chưa có đồ nào.'), textAlign: TextAlign.center),
              FilledButton.icon(
                onPressed: () => thu(
                  context,
                  () => csdl.themNhieuDong('hanh_ly', [
                    for (final MapEntry(key: n, value: ds)
                        in hanhLyGoiY.entries)
                      for (final t in ds)
                        HanhLy(chuyenId: c.id!, ten: t, nhom: n).toMap(),
                  ]),
                ),
                icon: const Icon(Icons.auto_awesome),
                label: Text(tr('Dùng danh sách gợi ý')),
              ),
            ],
          ),
        ),
      );
    }
    final daSoan = ds.where((h) => h.daSoan).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(tr('Đã soạn {}/{}', [daSoan, ds.length])),
              LinearProgressIndicator(
                value: daSoan / ds.length,
                semanticsLabel: tr('Tiến độ soạn đồ'),
              ),
            ],
          ),
        ),
        for (final n in nhomHanhLy)
          if (ds.any((h) => h.nhom == n)) ...[
            tieuDeMuc(context, tr(n)),
            for (final h in ds.where((h) => h.nhom == n))
              vuotXoa(
                key: ValueKey('hl${h.id}'),
                cauHoi: tr('Xóa "{}" khỏi danh sách?', [tr(h.ten)]),
                xoa: () => csdl.xoaDong('hanh_ly', h.id!),
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  value: h.daSoan,
                  title: Text(tr(h.ten)),
                  onChanged: (x) => thu(
                    context,
                    () => csdl.luuDong(
                      'hanh_ly',
                      h.toMap()..['da_soan'] = x == true ? 1 : 0,
                    ),
                  ),
                ),
              ),
          ],
      ],
    );
  }
}

// ---------------- CN 16, 17: chi tiêu và ngân sách ----------------

class TabChiTieu extends StatelessWidget {
  final ChuyenDi c;
  const TabChiTieu(this.c, {super.key});

  static Future<void> sua(BuildContext context, ChuyenDi c, [ChiTieu? cu]) =>
      moTrang(context, FormChiTieu(c, cu: cu));

  Future<void> _datNganSach(BuildContext context) async {
    final o = TextEditingController(
      text: chamNghin(c.nganSach?.toString() ?? ''),
    );
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Ngân sách chuyến đi')),
        content: Form(
          key: form,
          child: TextFormField(
            controller: o,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [NhapTien()],
            decoration: InputDecoration(
              suffixText: 'đ',
              helperText: tr('Để trống để bỏ ngân sách'),
            ),
            validator: kiemTien,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Hủy')),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, true);
            },
            child: Text(tr('Lưu')),
          ),
        ],
      ),
    );
    final so = docTien(o.text);

    if (ok != true || !context.mounted) return;
    await thu(
      context,
      () => csdl.suaChuyen(c.copyWith(nganSach: so, boNganSach: so == null)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = csdl.chiTieuCua(c.id!);
    final tong = ds.fold(0, (s, x) => s + x.soTien);
    final theoMuc = tongTheoDanhMuc(ds);
    final chu = Theme.of(context).textTheme;
    final mau = Theme.of(context).colorScheme;
    final ns = c.nganSach;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Đã chi')),
                          Text(dinhDangTien(tong), style: chu.headlineSmall),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _datNganSach(context),
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                      label: Text(
                        ns == null ? tr('Đặt ngân sách') : dinhDangTien(ns),
                      ),
                    ),
                  ],
                ),
                if (ns != null) ...[
                  LinearProgressIndicator(
                    value: min(1, tong / ns),
                    color: tong > ns ? mau.error : null,
                    semanticsLabel: tr('Đã dùng ngân sách'),
                  ),
                  Text(
                    tong > ns
                        ? tr('Vượt ngân sách {}', [dinhDangTien(tong - ns)])
                        : tr('Còn lại {} ({}% đã dùng)', [
                            dinhDangTien(ns - tong),
                            (tong * 100 / ns).round(),
                          ]),
                    style: TextStyle(color: tong > ns ? mau.error : null),
                  ),
                ],
                if (theoMuc.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    spacing: 16,
                    children: [
                      SizedBox.square(
                        dimension: 120,
                        child: BieuDoTron(theoMuc, nganSach: ns),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            for (final MapEntry(key: d, value: v)
                                in theoMuc.entries)
                              Row(
                                spacing: 6,
                                children: [
                                  CircleAvatar(
                                    radius: 6,
                                    backgroundColor: Color(danhMucChi[d]!.$2),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${danhMucChi[d]!.$1} ${tr(d)}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text('${(v * 100 / tong).round()}%'),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (ds.isEmpty)
          Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              tr('Chưa có khoản chi nào.\nBấm + rồi chọn "Thêm chi tiêu".'),
              textAlign: TextAlign.center,
            ),
          ),
        for (final MapEntry(key: ngay, value: muc) in theoNgay(
          ds,
          (x) => x.ngay,
        ).entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(tieuDeNgay(c, ngay), style: chu.titleMedium),
                ),
                Text(dinhDangTien(muc.fold(0, (s, x) => s + x.soTien))),
              ],
            ),
          ),
          for (final x in muc)
            vuotXoa(
              key: ValueKey('ct${x.id}'),
              cauHoi: tr('Xóa khoản {}?', [dinhDangTien(x.soTien)]),
              xoa: () => csdl.xoaDong('chi_tieu', x.id!),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(
                    danhMucChi[x.danhMuc]?.$2 ?? 0xFF9E9E9E,
                  ).withValues(alpha: 0.25),
                  child: Text(danhMucChi[x.danhMuc]?.$1 ?? '📦'),
                ),
                title: Text(x.ghiChu.isEmpty ? tr(x.danhMuc) : x.ghiChu),
                subtitle: x.ghiChu.isEmpty ? null : Text(tr(x.danhMuc)),
                trailing: Text(dinhDangTien(x.soTien)),
                onTap: () => sua(context, c, x),
              ),
            ),
        ],
      ],
    );
  }
}

/// Biểu đồ tròn chi tiêu theo danh mục; giữa ghi % ngân sách đã dùng.
class BieuDoTron extends StatelessWidget {
  final Map<String, int> theoMuc;
  final int? nganSach;
  const BieuDoTron(this.theoMuc, {super.key, this.nganSach});

  @override
  Widget build(BuildContext context) {
    final tong = theoMuc.values.fold(0, (s, v) => s + v);
    final giua = nganSach == null
        ? tr('{}\ndanh mục', [theoMuc.length])
        : tr('{}%\nngân sách', [(tong * 100 / nganSach!).round()]);
    return Semantics(
      label: tr('Biểu đồ chi tiêu: {}', [
        [
          for (final e in theoMuc.entries)
            '${tr(e.key)} ${(e.value * 100 / tong).round()}%',
        ].join(', '),
      ]),
      child: CustomPaint(
        painter: _VeTron([
          for (final e in theoMuc.entries)
            (e.value / tong, Color(danhMucChi[e.key]?.$2 ?? 0xFF9E9E9E)),
        ]),
        child: Center(
          child: Text(
            giua,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ),
    );
  }
}

class _VeTron extends CustomPainter {
  final List<(double, Color)> phan;
  _VeTron(this.phan);

  @override
  void paint(Canvas canvas, Size size) {
    const day = 18.0;
    final o = (Offset.zero & size).deflate(day / 2);
    var goc = -pi / 2;
    for (final (ti, mau) in phan) {
      final quet = ti * 2 * pi;
      canvas.drawArc(
        o,
        goc,
        quet,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = day
          ..color = mau,
      );
      goc += quet;
    }
  }

  @override
  bool shouldRepaint(_VeTron cu) => cu.phan != phan;
}

class FormChiTieu extends StatefulWidget {
  final ChuyenDi c;
  final ChiTieu? cu;
  const FormChiTieu(this.c, {super.key, this.cu});

  @override
  State<FormChiTieu> createState() => _FormChiTieuState();
}

class _FormChiTieuState extends State<FormChiTieu> {
  final _form = GlobalKey<FormState>();
  late final _soTien = TextEditingController(
    text: chamNghin(widget.cu?.soTien.toString() ?? ''),
  );
  late final _ghiChu = TextEditingController(text: widget.cu?.ghiChu);
  late String _danhMuc = widget.cu?.danhMuc ?? danhMucChi.keys.first;
  late DateTime _ngay = widget.cu?.ngay ?? _homNayTrongChuyen();
  bool _dangLuu = false;

  DateTime _homNayTrongChuyen() {
    final hom = homNay();
    final c = widget.c;
    return hom.isBefore(c.ngayDi)
        ? c.ngayDi
        : hom.isAfter(c.ngayVe)
        ? c.ngayVe
        : hom;
  }

  @override
  void dispose() {
    _soTien.dispose();
    _ghiChu.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (!_form.currentState!.validate() || _dangLuu) return;
    setState(() => _dangLuu = true);
    final ok = await thu(
      context,
      () => csdl.luuDong(
        'chi_tieu',
        ChiTieu(
          id: widget.cu?.id,
          chuyenId: widget.c.id!,
          soTien: docTien(_soTien.text)!,
          danhMuc: _danhMuc,
          ghiChu: _ghiChu.text.trim(),
          ngay: _ngay,
        ).toMap(),
      ),
    );
    if (!mounted) return;
    setState(() => _dangLuu = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.cu == null ? tr('Thêm chi tiêu') : tr('Sửa chi tiêu')),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _soTien,
            autofocus: widget.cu == null,
            keyboardType: TextInputType.number,
            inputFormatters: [NhapTien()],
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: tr('Số tiền'),
              suffixText: 'đ',
            ),
            validator: (v) =>
                (v ?? '').isEmpty ? tr('Nhập số tiền') : kiemTien(v),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: d, value: (e, _)) in danhMucChi.entries)
                ChoiceChip(
                  label: Text('$e ${tr(d)}'),
                  selected: _danhMuc == d,
                  onSelected: (_) => setState(() => _danhMuc = d),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ghiChu,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr('Ghi chú (không bắt buộc)'),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(tieuDeNgay(widget.c, _ngay)),
            trailing: const Icon(Icons.edit),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                firstDate: widget.c.ngayDi,
                lastDate: widget.c.ngayVe,
                initialDate:
                    _ngay.isBefore(widget.c.ngayDi) ||
                        _ngay.isAfter(widget.c.ngayVe)
                    ? _homNayTrongChuyen()
                    : _ngay,
              );
              if (d != null) setState(() => _ngay = d);
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _dangLuu ? null : _luu,
            child: Text(tr('Lưu')),
          ),
        ],
      ),
    ),
  );
}
