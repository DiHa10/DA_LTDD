import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

/// Thêm chuyến đi khi [cu] là null, ngược lại là sửa.
class FormChuyenDi extends StatefulWidget {
  final ChuyenDi? cu;
  const FormChuyenDi({super.key, this.cu});

  @override
  State<FormChuyenDi> createState() => _FormChuyenDiState();
}

class _FormChuyenDiState extends State<FormChuyenDi> {
  final _form = GlobalKey<FormState>();
  late final _ten = TextEditingController(text: widget.cu?.ten);
  late final _noiDen = TextEditingController(text: widget.cu?.noiDen);
  late final _nganSach = TextEditingController(
    text: chamNghin(widget.cu?.nganSach?.toString() ?? ''),
  );
  late DateTimeRange? _ngay = widget.cu == null
      ? null
      : DateTimeRange(start: widget.cu!.ngayDi, end: widget.cu!.ngayVe);

  /// Ảnh bìa đang dùng (đã nằm trong thư mục app).
  late String? _anhBia = widget.cu?.anhBia;

  /// Ảnh mới vừa chọn, chưa chép vào app.
  String? _anhMoi;
  bool _thieuNgay = false, _dangLuu = false;

  @override
  void dispose() {
    _ten.dispose();
    _noiDen.dispose();
    _nganSach.dispose();
    super.dispose();
  }

  Future<void> _chonNgay() async {
    final hom = homNay();
    final kq = await showDateRangePicker(
      context: context,
      firstDate: DateTime(hom.year - 10),
      lastDate: DateTime(hom.year + 10),
      initialDateRange: _ngay,
      helpText: tr('Chọn ngày đi và ngày về'),
    );
    if (kq != null) {
      setState(() {
        _ngay = kq;
        _thieuNgay = false;
      });
    }
  }

  Future<void> _chonAnh() => thu(context, () async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (f != null) setState(() => _anhMoi = f.path);
  });

  void _boAnh() => setState(() {
    _anhMoi = null;
    _anhBia = null;
  });

  Future<void> _luu() async {
    final hopLe = _form.currentState!.validate();
    setState(() => _thieuNgay = _ngay == null);
    if (!hopLe || _ngay == null || _dangLuu) return;
    setState(() => _dangLuu = true);
    String? daChep;
    final ok = await thu(context, () async {
      if (_anhMoi != null) daChep = await csdl.luuAnh(_anhMoi!);
      final moi = ChuyenDi(
        id: widget.cu?.id,
        ten: _ten.text.trim(),
        noiDen: _noiDen.text.trim(),
        ngayDi: _ngay!.start,
        ngayVe: _ngay!.end,
        anhBia: daChep ?? _anhBia,
        nganSach: docTien(_nganSach.text),
      );
      await (widget.cu == null ? csdl.themChuyen(moi) : csdl.suaChuyen(moi));
    });
    // Lưu hỏng thì bỏ file ảnh vừa chép để không để rác.
    if (!ok) await csdl.xoaAnh(daChep);
    if (!mounted) return;
    setState(() => _dangLuu = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mau = Theme.of(context).colorScheme;
    final anh =
        _anhMoi ?? (_anhBia == null ? null : csdl.duongDanAnh(_anhBia!));
    String? batBuoc(String? v) =>
        (v ?? '').trim().isEmpty ? tr('Không được để trống') : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.cu == null ? tr('Thêm chuyến đi') : tr('Sửa chuyến đi'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InkWell(
              onTap: _chonAnh,
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                height: 180,
                decoration: BoxDecoration(
                  color: mau.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                  image: anh == null
                      ? null
                      : DecorationImage(
                          image: FileImage(File(anh)),
                          fit: BoxFit.cover,
                        ),
                ),
                child: anh != null
                    ? null
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, size: 40),
                          Text(tr('Chọn ảnh bìa')),
                        ],
                      ),
              ),
            ),
            if (anh != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _boAnh,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(tr('Bỏ ảnh bìa')),
                ),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ten,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Tên chuyến đi'),
                hintText: tr('Ví dụ: Đà Lạt cuối năm'),
              ),
              validator: batBuoc,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noiDen,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr('Nơi đến'),
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: batBuoc,
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: _thieuNgay ? mau.error : mau.outline),
              ),
              leading: const Icon(Icons.date_range),
              title: Text(
                _ngay == null
                    ? tr('Chọn ngày đi và ngày về')
                    : '${dinhDangNgay(_ngay!.start)} – ${dinhDangNgay(_ngay!.end)}',
              ),
              subtitle: _thieuNgay
                  ? Text(
                      tr('Hãy chọn ngày đi và ngày về'),
                      style: TextStyle(color: mau.error),
                    )
                  : _ngay == null
                  ? null
                  : Text(dem(soNgay(_ngay!.start, _ngay!.end) + 1, 'ngày')),
              onTap: _chonNgay,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nganSach,
              keyboardType: TextInputType.number,
              inputFormatters: [NhapTien()],
              decoration: InputDecoration(
                labelText: tr('Ngân sách (không bắt buộc)'),
                suffixText: 'đ',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),
              validator: kiemTien,
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _dangLuu ? null : _luu,
              child: Text(tr('Lưu chuyến đi')),
            ),
          ],
        ),
      ),
    );
  }
}
