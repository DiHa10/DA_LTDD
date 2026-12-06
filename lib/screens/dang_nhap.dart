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

enum _CheDo { dangNhap, dangKy, quen }

class _DangNhapState extends State<DangNhap> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _matKhau = TextEditingController();
  final _nhapLai = TextEditingController();
  var _cheDo = _CheDo.dangNhap;
  bool _an = true, _dangLam = false;

  @override
  void dispose() {
    _email.dispose();
    _matKhau.dispose();
    _nhapLai.dispose();
    super.dispose();
  }

  Future<void> _lam(Future<void> Function() viec) async {
    if (_dangLam) return;
    setState(() => _dangLam = true);
    await thu(context, viec);
    if (mounted) setState(() => _dangLam = false);
  }

  Future<void> _gui() async {
    if (!_form.currentState!.validate()) return;
    final dv = taiKhoan.dichVu;
    await _lam(() async {
      switch (_cheDo) {
        case _CheDo.dangNhap:
          await dv.dangNhap(_email.text, _matKhau.text);
        case _CheDo.dangKy:
          await dv.dangKy(_email.text, _matKhau.text);
        case _CheDo.quen:
          await dv.guiDatLai(_email.text);
          if (!mounted) return;
          baoLoi(
            context,
            tr('Đã gửi email đặt lại mật khẩu tới {}. Xem cả thư mục Spam.', [
              _email.text.trim(),
            ]),
          );
          _doi(_CheDo.dangNhap);
      }
    });
  }

  void _doi(_CheDo moi) {
    _form.currentState?.reset();
    _matKhau.clear();
    _nhapLai.clear();
    setState(() => _cheDo = moi);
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
    final ten = switch (_cheDo) {
      _CheDo.dangNhap => tr('Đăng nhập'),
      _CheDo.dangKy => tr('Đăng ký'),
      _CheDo.quen => tr('Quên mật khẩu'),
    };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: [
          TextButton.icon(
            onPressed: doiNgonNguKia,
            icon: const Icon(Icons.translate),
            label: Text(tenNgonNguKia),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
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
                    ten,
                    style: chu.titleLarge?.copyWith(color: xanhNhat),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  if (_cheDo == _CheDo.quen)
                    Text(
                      tr(
                        'Nhập email đã đăng ký, Pinmo sẽ gửi đường dẫn để bạn đặt mật khẩu mới.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (v) =>
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch((v ?? '').trim())
                        ? null
                        : tr('Email không hợp lệ'),
                  ),
                  if (_cheDo != _CheDo.quen)
                    TextFormField(
                      controller: _matKhau,
                      obscureText: _an,
                      decoration: InputDecoration(
                        labelText: tr('Mật khẩu'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _an
                              ? tr('Hiện mật khẩu')
                              : tr('Ẩn mật khẩu'),
                          onPressed: () => setState(() => _an = !_an),
                          icon: Icon(
                            _an ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          (v ?? '').length >= 6 ? null : tr('Ít nhất 6 ký tự'),
                    ),
                  if (_cheDo == _CheDo.dangKy)
                    TextFormField(
                      controller: _nhapLai,
                      obscureText: _an,
                      decoration: InputDecoration(
                        labelText: tr('Nhập lại mật khẩu'),
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) =>
                          v == _matKhau.text ? null : tr('Mật khẩu không khớp'),
                    ),
                  if (_cheDo == _CheDo.dangNhap)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _dangLam ? null : () => _doi(_CheDo.quen),
                        child: Text(tr('Quên mật khẩu?')),
                      ),
                    ),
                  FilledButton(
                    onPressed: _dangLam ? null : _gui,
                    child: _dangLam
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : Text(switch (_cheDo) {
                            _CheDo.dangNhap => tr('Đăng nhập'),
                            _CheDo.dangKy => tr('Tạo tài khoản'),
                            _CheDo.quen => tr('Gửi email đặt lại'),
                          }),
                  ),
                  if (_cheDo != _CheDo.quen) ...[
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(child: Divider()),
                        Text(tr('hoặc')),
                        Expanded(child: Divider()),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: _dangLam
                          ? null
                          : () => _lam(taiKhoan.dichVu.dangNhapGoogle),
                      icon: const Text(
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
                  TextButton(
                    onPressed: _dangLam
                        ? null
                        : () => _doi(
                            _cheDo == _CheDo.dangNhap
                                ? _CheDo.dangKy
                                : _CheDo.dangNhap,
                          ),
                    child: Text(switch (_cheDo) {
                      _CheDo.dangNhap => tr('Chưa có tài khoản? Đăng ký'),
                      _CheDo.dangKy => tr('Đã có tài khoản? Đăng nhập'),
                      _CheDo.quen => tr('Quay lại đăng nhập'),
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
