import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/kho_nhat_ky.dart';
import 'package:pinmo/models/muc_nhat_ky.dart';
import 'package:pinmo/screens/man_nhat_ky.dart';
import 'package:pinmo/screens/man_xem_anh.dart';
import 'package:pinmo/utils/giao_dien.dart';
import 'package:pinmo/utils/ngay_gio.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/xu_ly_anh.dart';

/// Màn đầu tiên của app: chụp ảnh, viết ghi chú rồi lưu vào nhật ký.
///
/// Màn này có hai trạng thái:
/// - chưa chụp ([_anhVuaChup] là null): hiện khung ngắm và nút chụp,
/// - vừa chụp xong: hiện ảnh, ô ghi chú, nút "Chụp lại" và "Lưu".
class ManChupAnh extends StatefulWidget {
  const ManChupAnh({super.key});

  @override
  State<ManChupAnh> createState() => _ManChupAnhState();
}

class _ManChupAnhState extends State<ManChupAnh> with WidgetsBindingObserver {
  // ---- Camera ----

  /// Các camera có trên máy và vị trí của camera đang chọn.
  List<CameraDescription> _cacCamera = const [];
  int _viTriCamera = 0;

  /// Bộ điều khiển camera đang mở. Là null khi camera đang tắt.
  CameraController? _camera;

  /// Lời báo khi không mở được camera.
  String? _loiCamera;

  /// Đang mở camera dở dang, dùng để không mở hai lần cùng lúc.
  bool _dangMoCamera = false;

  /// Đang có màn khác đè lên, lúc đó phải để camera tắt.
  bool _biManKhacChe = false;

  /// Việc tắt camera gần nhất. Muốn mở camera mới phải chờ nó xong.
  Future<void>? _viecTatCamera;

  // ---- Zoom ----

  static const _cacMucZoom = [1.0, 1.5, 2.0, 3.0];
  double _mucZoom = 1;

  /// Mức zoom lớn nhất mà camera đang mở cho phép.
  double _mucZoomToiDa = 1;

  // ---- Ảnh vừa chụp ----

  /// File ảnh tạm vừa chụp, chưa lưu vào nhật ký.
  File? _anhVuaChup;
  DateTime _lucChup = DateTime.now();
  final _oGhiChu = TextEditingController();
  bool _dangChup = false;
  bool _dangLuu = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _moCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _oGhiChu.dispose();
    super.dispose();
  }

  /// Người dùng rời app thì tắt camera, quay lại thì mở lên.
  @override
  void didChangeAppLifecycleState(AppLifecycleState trangThai) {
    if (trangThai == AppLifecycleState.inactive) {
      _tatCamera();
    } else if (trangThai == AppLifecycleState.resumed && _camera == null) {
      _moCamera();
    }
  }

  // ==================== CÁC VIỆC VỚI CAMERA ====================

  bool get _dangDungCameraTruoc =>
      _cacCamera[_viTriCamera].lensDirection == CameraLensDirection.front;

  /// Mở camera đang chọn.
  Future<void> _moCamera() async {
    if (_dangMoCamera || _biManKhacChe) return;
    _dangMoCamera = true;
    try {
      if (_cacCamera.isEmpty) _cacCamera = await availableCameras();
      // Phải tắt hẳn camera cũ trước, nếu không camera mới cũng bị tắt theo.
      await _tatCamera();
      if (_cacCamera.isEmpty) {
        _baoLoiCamera(dich('Máy không có camera.'));
        return;
      }

      final camera = CameraController(
        _cacCamera[_viTriCamera],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await camera.initialize();
      // Máy nào không cho chỉnh flash hay zoom thì bỏ qua, vẫn chụp được.
      await camera.setFlashMode(FlashMode.off).catchError((_) {});
      final zoomToiDa = await camera.getMaxZoomLevel().catchError((_) => 1.0);

      // Trong lúc chờ, người dùng có thể đã sang màn khác.
      if (!mounted || _biManKhacChe) {
        await camera.dispose();
        return;
      }
      setState(() {
        _camera = camera;
        _mucZoom = 1;
        _mucZoomToiDa = zoomToiDa;
        _loiCamera = null;
      });
    } on CameraException catch (loi) {
      final chuaCapQuyen =
          loi.code.contains('AccessDenied') || loi.code.contains('ermission');
      _baoLoiCamera(
        chuaCapQuyen
            ? dich(
                'Pinmo chưa được dùng camera.\nVào Cài đặt > Ứng dụng > Pinmo > Quyền để cho phép.',
              )
            : dich('Không mở được camera.'),
      );
    } catch (_) {
      _baoLoiCamera(dich('Không mở được camera.'));
    } finally {
      _dangMoCamera = false;
    }
  }

  void _baoLoiCamera(String noiDung) {
    if (mounted) setState(() => _loiCamera = noiDung);
  }

  /// Tắt camera và chờ tắt xong hẳn.
  Future<void> _tatCamera() async {
    final camera = _camera;
    if (camera != null) {
      setState(() => _camera = null);
      _viecTatCamera = camera.dispose();
    }
    await _viecTatCamera;
  }

  /// Tìm camera quay hướng ngược lại (sau <-> trước). Trả về -1 nếu không có.
  int get _viTriCameraKia => _cacCamera.isEmpty
      ? -1
      : _cacCamera.indexWhere(
          (c) => c.lensDirection != _cacCamera[_viTriCamera].lensDirection,
        );

  /// Đổi giữa camera sau và camera trước.
  Future<void> _doiCamera() async {
    if (_dangMoCamera || _dangChup) return;
    _viTriCamera = _viTriCameraKia;
    await _moCamera();
  }

  Future<void> _doiMucZoom(double mucMoi) async {
    final camera = _camera;
    if (camera == null) return;
    final xong = await lamVaBaoLoi(context, () => camera.setZoomLevel(mucMoi));
    if (xong && mounted) setState(() => _mucZoom = mucMoi);
  }

  // ==================== CHỤP VÀ LƯU ====================

  /// Bấm nút chụp.
  Future<void> _chup() async {
    final camera = _camera;
    if (camera == null || _dangChup) return;
    _dangChup = true;
    final laCameraTruoc = _dangDungCameraTruoc;

    await lamVaBaoLoi(context, () async {
      var anh = File((await camera.takePicture()).path);

      // Khung ngắm camera trước hiện như soi gương nhưng file ảnh thì không,
      // nên phải lật file để ảnh lưu ra giống hệt lúc ngắm.
      if (laCameraTruoc) {
        final duongDanDaLat = '${anh.path}.png';
        await latAnhNhuGuong(anh.path, duongDanDaLat);
        _xoaFileTam(anh);
        anh = File(duongDanDaLat);
      }

      if (!mounted) return _xoaFileTam(anh);
      _oGhiChu.clear();
      setState(() {
        _anhVuaChup = anh;
        _lucChup = DateTime.now();
      });
    });
    _dangChup = false;
  }

  /// Bỏ ảnh vừa chụp, quay về khung ngắm.
  void _chupLai() {
    _xoaFileTam(_anhVuaChup!);
    setState(() => _anhVuaChup = null);
  }

  /// Lưu ảnh cùng ghi chú vào nhật ký.
  Future<void> _luu() async {
    final anh = _anhVuaChup;
    if (anh == null || _dangLuu) return;
    setState(() => _dangLuu = true);

    final xong = await lamVaBaoLoi(
      context,
      () => khoNhatKy.them(
        duongDanAnhTam: anh.path,
        ghiChu: _oGhiChu.text.trim(),
        thoiGian: _lucChup,
      ),
    );

    // Lưu lỗi thì giữ nguyên ảnh và ghi chú để người dùng bấm Lưu lại.
    if (xong) _xoaFileTam(anh);
    if (!mounted) return;
    setState(() {
      _dangLuu = false;
      if (xong) _anhVuaChup = null;
    });
    if (xong) thongBao(context, dich('Đã lưu vào nhật ký'));
  }

  /// Xóa file tạm. Không xóa được cũng không sao, hệ thống sẽ tự dọn.
  void _xoaFileTam(File file) => file.delete().ignore();

  /// Mở màn khác. Tắt camera trong lúc đó để đỡ tốn pin.
  Future<void> _sangMan(Widget man) async {
    _biManKhacChe = true;
    _tatCamera();
    await moMan(context, man);
    _biManKhacChe = false;
    if (mounted) await _moCamera();
  }

  // ==================== GIAO DIỆN ====================

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // Nền sáng nên chữ trên thanh trạng thái phải màu tối.
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      body: SafeArea(
        child: _anhVuaChup == null ? _giaoDienNgam() : _giaoDienVietGhiChu(),
      ),
    ),
  );

  /// Lúc chưa chụp: khung ngắm, hàng nút và vài ảnh gần đây.
  Widget _giaoDienNgam() => LayoutBuilder(
    // Chia đều khoảng trống; màn hình thấp quá thì cuộn được.
    builder: (context, khungMan) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: khungMan.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _khungVuong(_noiDungKhungNgam()),
            _hangNutChup(),
            ListenableBuilder(
              listenable: khoNhatKy,
              builder: (context, _) => _anhGanDay(khoNhatKy.danhSach),
            ),
          ],
        ),
      ),
    ),
  );

  /// Lúc vừa chụp xong: xem lại ảnh và viết ghi chú.
  /// Dùng ListView để bàn phím bật lên vẫn cuộn được.
  Widget _giaoDienVietGhiChu() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _khungVuong(
        Image.file(
          _anhVuaChup!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        '${chuGio(_lucChup)} · ${chuNgay(_lucChup)}',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _oGhiChu,
        minLines: 3,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: dich('Ghi chú'),
          hintText: dich('Hôm nay có gì vui?'),
        ),
      ),
      const SizedBox(height: 16),
      Row(
        spacing: 12,
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _dangLuu ? null : _chupLai,
              child: Text(dich('Chụp lại')),
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: _dangLuu ? null : _luu,
              child: Text(dich('Lưu')),
            ),
          ),
        ],
      ),
    ],
  );

  /// Khung vuông bo góc, viền xanh nhạt.
  Widget _khungVuong(Widget noiDung) => AspectRatio(
    aspectRatio: 1,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: mauXanhNhat, width: 3),
        borderRadius: BorderRadius.circular(40),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: ColoredBox(color: mauNenO, child: noiDung),
      ),
    ),
  );

  /// Bên trong khung: lời báo lỗi, vòng xoay chờ, hoặc hình từ camera.
  Widget _noiDungKhungNgam() {
    final camera = _camera;
    if (_loiCamera != null) return ChuGiuaMan(_loiCamera!);
    if (camera == null) return const Center(child: CircularProgressIndicator());
    return Stack(
      fit: StackFit.expand,
      children: [
        // Hình camera là hình chữ nhật đứng, phóng lên cho phủ kín khung vuông.
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 100,
            height: 100 * camera.value.aspectRatio,
            child: CameraPreview(camera),
          ),
        ),
        Align(alignment: const Alignment(0, 0.92), child: _hangNutZoom()),
      ],
    );
  }

  /// Hàng nút tròn nhỏ 1x, 1.5x, 2x, 3x ở đáy khung ngắm.
  Widget _hangNutZoom() {
    // Chỉ hiện những mức mà camera này zoom tới được.
    final cacMuc = _cacMucZoom.where((muc) => muc <= _mucZoomToiDa).toList();
    if (cacMuc.length < 2) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [for (final muc in cacMuc) _nutZoom(muc)],
    );
  }

  Widget _nutZoom(double muc) {
    final dangChon = muc == _mucZoom;
    // Bỏ phần ".0" cho gọn: 2.0 -> "2x", 1.5 -> "1.5x".
    final chu = '${muc.toString().replaceFirst('.0', '')}x';
    return Semantics(
      button: true,
      selected: dangChon,
      label: dich('Zoom {}', chu),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _doiMucZoom(muc),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: dangChon ? Colors.white : Colors.black54,
          child: Text(
            chu,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: dangChon ? Colors.black : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  /// Nút chụp ở giữa, nút đổi camera bên phải.
  Widget _hangNutChup() => Row(
    children: [
      // Ô trống bên trái để nút chụp nằm đúng giữa.
      const Spacer(),
      Semantics(
        button: true,
        label: dich('Chụp'),
        child: GestureDetector(
          onTap: _chup,
          child: Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: mauXanhNhat, width: 5),
            ),
            child: const CircleAvatar(backgroundColor: mauXanhDam),
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: IconButton.filledTonal(
            tooltip: dich('Đổi camera'),
            iconSize: 28,
            padding: const EdgeInsets.all(14),
            onPressed: _viTriCameraKia < 0 ? null : _doiCamera,
            icon: const Icon(Icons.cameraswitch_rounded),
          ),
        ),
      ),
    ],
  );

  /// Nút "Nhật ký" và 4 ảnh mới nhất.
  Widget _anhGanDay(List<MucNhatKy> danhSach) {
    final cacMucCoAnh = danhSach.where((muc) => muc.coAnh).take(4).toList();
    return Column(
      children: [
        TextButton.icon(
          onPressed: () => _sangMan(const ManNhatKy()),
          icon: const Icon(Icons.menu_book_rounded),
          label: Text(dich('Nhật ký'), style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(height: 8),
        if (cacMucCoAnh.isEmpty)
          Text(dich('Bấm nút tròn để chụp tấm đầu tiên.'))
        else
          Row(
            spacing: 8,
            children: [
              // Luôn chia 4 ô bằng nhau, ô chưa có ảnh thì để trống.
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: i < cacMucCoAnh.length
                      ? Semantics(
                          button: true,
                          label: cacMucCoAnh[i].ghiChu,
                          child: GestureDetector(
                            onTap: () => _sangMan(ManXemAnh(cacMucCoAnh[i].id)),
                            child: AnhVuong(cacMucCoAnh[i].tenFileAnh),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}
