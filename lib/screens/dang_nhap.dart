import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinmo/data/tai_khoan.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

class DangNhap extends StatefulWidget {
  const DangNhap({super.key});

  @override
  State<DangNhap> createState() => _DangNhapState();
}

class _DangNhapState extends State<DangNhap> {
  bool _dangLam = false;

  Future<void> _vao() async {
    setState(() => _dangLam = true);
    await thu(context, taiKhoan.dichVu.dangNhapGoogle);
    if (mounted) setState(() => _dangLam = false);
  }

  @override
  Widget build(BuildContext context) {
    // Tông đen + xanh nhạt giống màn chụp; nền đen nên chữ thanh trạng thái màu sáng.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: giaoDienToi,
        child: Builder(builder: _trang),
      ),
    );
  }

  Widget _trang(BuildContext context) {
    final chu = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Image.asset(
                      'assets/logo/pinmo_play_512.png',
                      width: 112,
                      height: 112,
                      semanticLabel: 'Logo Pinmo',
                    ),
                  ),
                ),
                Text(
                  'Pinmo',
                  style: chu.displaySmall,
                  textAlign: TextAlign.center,
                ),
                Text(
                  tr('Nhật ký du lịch'),
                  style: chu.titleLarge?.copyWith(color: xanhNhat),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _dangLam ? null : _vao,
                  icon: _dangLam
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : const Text(
                          'G',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: xanhNhat,
                          ),
                        ),
                  label: Text(tr('Tiếp tục với Google')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
