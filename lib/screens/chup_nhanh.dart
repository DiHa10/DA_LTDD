import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/screens/chi_tiet_chuyen.dart';
import 'package:pinmo/screens/form_chuyen_di.dart';
import 'package:pinmo/screens/trang_chuyen_di.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

/// Chụp nhanh kiểu Locket: khung vuông, ghi chú ngắn, tự gắn giờ và địa điểm.
/// [trangDau]: là màn hình mở đầu, có chọn chuyến, tài khoản, lịch sử.
/// Ngược lại chụp vào chuyến [chuyenId] rồi quay về.
class ChupNhanh extends StatefulWidget {
  final int? chuyenId;
  final bool trangDau;
  const ChupNhanh({super.key, this.chuyenId, this.trangDau = false});

  @override
  State<ChupNhanh> createState() => _ChupNhanhState();
}

class _ChupNhanhState extends State<ChupNhanh> with WidgetsBindingObserver {
  List<CameraDescription> _ds = const [];
  int _chon = 0;
  CameraController? _cam;
  String? _loi;
  XFile? _anh;
  DateTime? _luc;
  bool _dangLuu = false;

  /// Hộp hỏi quyền cũng làm app inactive; cờ này chặn mở camera hai lần.
  bool _dangMo = false;

  /// Đang mở trang khác đè lên: tắt camera, không tự mở lại.
  bool _biChe = false;
  FlashMode _flash = FlashMode.off;
  late int? _chuyenId = widget.chuyenId;
  final _ghiChu = TextEditingController();
  final _diaDiem = TextEditingController();

  /// Chuyến đang chọn; chuyến đã bị xóa thì quay về chuyến mặc định.
  ChuyenDi? get _chuyen =>
      (_chuyenId == null ? null : csdl.timChuyen(_chuyenId!)) ??
      (widget.trangDau ? chuyenMacDinh(csdl.chuyenDi, homNay()) : null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _moCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cam?.dispose();
    _ghiChu.dispose();
    _diaDiem.dispose();
    super.dispose();
  }

  // Trả camera cho hệ thống khi app ra nền, mở lại khi quay vào.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.inactive) {
      _tatCamera();
    } else if (s == AppLifecycleState.resumed &&
        _cam == null &&
        !_dangMo &&
        !_biChe) {
      _moCamera();
    }
  }

  /// Lần tắt camera gần nhất; mở camera mới phải chờ nó xong.
  Future<void>? _dangTat;

  Future<void> _tatCamera() async {
    final c = _cam;
    _cam = null;
    if (mounted) setState(() {});
    if (c != null) _dangTat = c.dispose();
    await _dangTat;
  }

  bool get _camTruoc =>
      _ds.isNotEmpty && _ds[_chon].lensDirection == CameraLensDirection.front;

  /// Mở trang khác: tắt camera trong lúc đó để không giữ camera chạy nền.
  Future<void> _sang(Widget trang) async {
    _biChe = true;
    _tatCamera();
    await moTrang(context, trang);
    _biChe = false;
    if (mounted && _cam == null) await _moCamera();
  }

  Future<void> _moCamera() async {
    if (_dangMo) return;
    _dangMo = true;
    try {
      if (_ds.isEmpty) _ds = await availableCameras();
      // CameraX: dispose() gỡ mọi use case, kể cả của camera mới, nên phải tắt cái cũ trước.
      await _tatCamera();
      if (_ds.isEmpty) {
        setState(() => _loi = tr('Máy không có camera.'));
        return;
      }
      final c = CameraController(
        _ds[_chon],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await c.initialize();
      if (!mounted || _biChe) return await c.dispose();
      // Camera trước không có đèn flash.
      await c
          .setFlashMode(_camTruoc ? FlashMode.off : _flash)
          .catchError((_) {});
      setState(() {
        _cam = c;
        _loi = null;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(
        () => _loi =
            e.code.contains('AccessDenied') || e.code.contains('ermission')
            ? tr(
                'Pinmo chưa được dùng camera.\nVào Cài đặt > Ứng dụng > Pinmo > Quyền để cho phép.',
              )
            : tr('Không mở được camera: {}', [e.description ?? e.code]),
      );
    } catch (e) {
      if (mounted) setState(() => _loi = tr('Không mở được camera.'));
    } finally {
      _dangMo = false;
    }
  }

  /// Camera đầu tiên quay hướng kia (sau <-> trước); máy nhiều ống kính không bị xoay vòng qua hết.
  int get _camKia => _ds.isEmpty
      ? -1
      : _ds.indexWhere((d) => d.lensDirection != _ds[_chon].lensDirection);

  Future<void> _doiCamera() async {
    final i = _camKia;
    if (i < 0 || _dangMo) return;
    _chon = i;
    await _moCamera();
  }

  /// Bật hoặc tắt flash khi chụp (không dùng chế độ tự động: phòng sáng thì máy không nháy).
  Future<void> _doiFlash() async {
    final moi = _flash == FlashMode.off ? FlashMode.always : FlashMode.off;
    final c = _cam;
    if (c != null && !await thu(context, () => c.setFlashMode(moi))) return;
    setState(() => _flash = moi);
  }

  Future<void> _chup() async {
    final c = _cam;
    final chuyen = _chuyen;
    if (c == null || c.value.isTakingPicture || chuyen == null) return;
    await thu(context, () async {
      final f = await c.takePicture();
      _ghiChu.clear();
      _diaDiem.text = chuyen.noiDen;
      setState(() {
        _anh = f;
        _luc = DateTime.now();
      });
    });
  }

  Future<void> _chonChuyen() async {
    final hom = homNay();
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final m = Theme.of(context).colorScheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Text(
                    tr('Chụp vào chuyến'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                for (final c in csdl.chuyenDi.reversed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      selected: c.id == _chuyen?.id,
                      selectedTileColor: m.primaryContainer,
                      selectedColor: m.onPrimaryContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      contentPadding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox.square(
                          dimension: 52,
                          child: AnhBiaChuyen(c),
                        ),
                      ),
                      title: Text(
                        c.ten,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text('${c.noiDen} · ${nhanTrangThai(c, hom)}'),
                      trailing: c.id == _chuyen?.id
                          ? const Icon(Icons.check_circle_rounded)
                          : null,
                      onTap: () => Navigator.pop(context, c.id),
                    ),
                  ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  contentPadding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                  leading: SizedBox.square(
                    dimension: 52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: m.outline),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.add_rounded),
                    ),
                  ),
                  title: Text(
                    tr('Tạo chuyến mới'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => Navigator.pop(context, -1),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (id == -1) {
      await _sang(const FormChuyenDi());
      return;
    }
    if (id != null) setState(() => _chuyenId = id);
  }

  void _chupLai() {
    final f = _anh;
    setState(() => _anh = null);
    if (f != null) File(f.path).delete().ignore();
  }

  Future<void> _luu() async {
    final f = _anh;
    if (f == null || _dangLuu) return;
    setState(() => _dangLuu = true);
    String? daChep;
    final chuyen = _chuyen;
    if (chuyen == null) return;
    final ok = await thu(context, () async {
      daChep = await csdl.luuAnh(f.path);
      await csdl.themKhoanhKhac(
        KhoanhKhac(
          chuyenId: chuyen.id!,
          anh: daChep!,
          ghiChu: _ghiChu.text.trim(),
          thoiGian: _luc!,
          diaDiem: _diaDiem.text.trim(),
        ),
      );
    });
    if (!ok) await csdl.xoaAnh(daChep);
    File(f.path).delete().ignore();
    if (!mounted) return;
    setState(() {
      _dangLuu = false;
      if (ok) _anh = null;
    });
    if (ok && !widget.trangDau) {
      Navigator.pop(context);
    } else if (ok) {
      baoLoi(context, tr('Đã lưu vào {}', [chuyen.ten]));
    }
  }

  Widget _khung() {
    final c = _cam;
    final Widget ben;
    if (_chuyen == null) {
      ben = Center(
        child: FilledButton.icon(
          onPressed: () => _sang(const FormChuyenDi()),
          icon: const Icon(Icons.add),
          label: Text(tr('Tạo chuyến đi đầu tiên')),
        ),
      );
    } else if (_anh != null) {
      ben = Image.file(File(_anh!.path), fit: BoxFit.cover);
    } else if (_loi != null) {
      ben = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _loi!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } else if (c == null || !c.value.isInitialized) {
      ben = const Center(child: CircularProgressIndicator());
    } else {
      // Preview dọc có tỉ lệ 1 / aspectRatio; phủ kín khung vuông.
      ben = FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: 100,
          height: 100 * c.value.aspectRatio,
          child: CameraPreview(c),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 3),
          borderRadius: BorderRadius.circular(40),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(40),
          child: ColoredBox(color: Colors.white10, child: ben),
        ),
      ),
    );
  }

  Widget _nutChup(ColorScheme mau) => Semantics(
    button: true,
    label: tr('Chụp'),
    child: GestureDetector(
      onTap: _chup,
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8ECFF0), width: 5),
        ),
        padding: const EdgeInsets.all(5),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );

  Widget _hangNut(ColorScheme mau) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      NutTron(
        _flash == FlashMode.off || _camTruoc
            ? Icons.flash_off_rounded
            : Icons.flash_on_rounded,
        tooltip: tr('Đèn flash'),
        co: 56,
        onPressed: _cam == null || _camTruoc ? null : _doiFlash,
      ),
      _nutChup(mau),
      NutTron(
        Icons.cameraswitch_rounded,
        tooltip: tr('Đổi camera'),
        co: 56,
        onPressed: _camKia < 0 ? null : _doiCamera,
      ),
    ],
  );

  List<Widget> _sauKhiChup() => [
    TextField(
      controller: _ghiChu,
      maxLength: 60,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: tr('Ghi chú'),
        hintText: tr('Đang nghĩ gì?'),
      ),
    ),
    const SizedBox(height: 8),
    TextField(
      controller: _diaDiem,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: tr('Ở đâu?'),
        prefixIcon: Icon(Icons.place_outlined),
      ),
    ),
    const SizedBox(height: 8),
    Text(
      '${dinhDangGio(_luc!)} · ${dinhDangNgay(_luc!)}',
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 16),
    Row(
      spacing: 12,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _dangLuu ? null : _chupLai,
            child: Text(tr('Chụp lại')),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: _dangLuu ? null : _luu,
            child: Text(tr('Lưu')),
          ),
        ),
      ],
    ),
  ];

  /// Thanh trên của màn hình mở đầu: chuyến đi, chọn chuyến, tài khoản.
  Widget _thanhTren(ChuyenDi? chuyen) => Padding(
    padding: const EdgeInsets.all(8),
    child: Row(
      children: [
        NutTron(
          Icons.luggage_rounded,
          tooltip: tr('Chuyến đi'),
          onPressed: () => _sang(const TrangChuyenDi()),
        ),
        Expanded(
          child: Center(
            child: chuyen == null
                ? const SizedBox()
                : Semantics(
                    button: true,
                    label: '${chuyen.ten} ▾',
                    excludeSemantics: true,
                    child: Material(
                      color: nenToi,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _anh == null ? _chonChuyen : null,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: [
                              const Icon(
                                Icons.place_rounded,
                                size: 20,
                                color: xanhNhat,
                              ),
                              Flexible(
                                child: Text(
                                  chuyen.ten,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.expand_more_rounded,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const MenuTaiKhoan(),
      ],
    ),
  );

  /// "Lịch sử": vài ảnh mới nhất; bấm hoặc vuốt lên để xem cả chuyến.
  Widget _lichSu(ChuyenDi chuyen) {
    void mo() => _sang(TrangChiTiet(chuyen.id!));
    final ds = csdl.khoanhKhacCua(chuyen.id!);
    const chu = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: mo,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -200) mo();
      },
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                const Icon(
                  Icons.photo_library_rounded,
                  color: xanhNhat,
                  size: 22,
                ),
                Text(
                  ds.isEmpty
                      ? tr('Lịch sử')
                      : tr('Lịch sử · {}', [dem(ds.length, 'ảnh')]),
                  style: chu,
                ),
                const Icon(
                  Icons.expand_more_rounded,
                  color: Colors.white70,
                  size: 26,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (ds.isEmpty)
              Text(
                tr(
                  'Chưa có ảnh nào trong chuyến này.\nBấm nút tròn để chụp tấm đầu tiên.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.white70),
              )
            else
              Row(
                spacing: 8,
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: i < ds.length
                          ? Semantics(
                              button: true,
                              label: ds[i].ghiChu.isEmpty
                                  ? tr('Ảnh lúc {}', [
                                      dinhDangGio(ds[i].thoiGian),
                                    ])
                                  : ds[i].ghiChu,
                              child: GestureDetector(
                                onTap: () => _sang(XemKhoanhKhac(ds[i].id!)),
                                child: AnhVuong(ds[i].anh, bo: 16),
                              ),
                            )
                          : const SizedBox(),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Màn chờ chụp: chia đều khoảng trống trên, giữa, dưới; màn thấp thì cuộn.
  Widget _canDeu(ChuyenDi? chuyen, ColorScheme mau) => LayoutBuilder(
    builder: (context, kt) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: kt.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (widget.trangDau) _thanhTren(chuyen),
                const Spacer(),
                _khung(),
                const SizedBox(height: 24),
                if (chuyen != null) _hangNut(mau),
                const Spacer(),
                if (chuyen != null && widget.trangDau) _lichSu(chuyen),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: giaoDienToi,
      child: ListenableBuilder(
        listenable: csdl,
        builder: (context, _) {
          final chuyen = _chuyen;
          final mauTo = Theme.of(context).colorScheme;
          // Nền đen: chữ thanh trạng thái phải màu sáng.
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: Colors.black,
              appBar: widget.trangDau
                  ? null
                  : AppBar(
                      backgroundColor: Colors.black,
                      title: Text(chuyen?.ten ?? ''),
                    ),
              body: SafeArea(
                // Đang gõ ghi chú: cuộn được để bàn phím không che.
                child: _anh != null
                    ? ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (widget.trangDau) _thanhTren(chuyen),
                          _khung(),
                          const SizedBox(height: 24),
                          ..._sauKhiChup(),
                        ],
                      )
                    : _canDeu(chuyen, mauTo),
              ),
            ),
          );
        },
      ),
    );
  }
}
