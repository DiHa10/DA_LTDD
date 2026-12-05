import 'package:material_ui/material_ui.dart';

import 'tai_khoan.dart';
import 'tien_ich.dart';

class DangNhap extends StatefulWidget {
  const DangNhap({super.key});

  @override
  State<DangNhap> createState() => _DangNhapState();
}

class _DangNhapState extends State<DangNhap> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _matKhau = TextEditingController();
  final _nhapLai = TextEditingController();
  final bool _dangKy = !taiKhoan.daCo;
  bool _quen = false, _an = true, _dangLam = false;

  @override
  void dispose() {
    _email.dispose();
    _matKhau.dispose();
    _nhapLai.dispose();
    super.dispose();
  }

  Future<void> _gui() async {
    if (_dangLam || !_form.currentState!.validate()) return;
    setState(() => _dangLam = true);
    await thu(context, () async {
      if (_dangKy) {
        await taiKhoan.dangKy(_email.text, _matKhau.text);
        return;
      }
      final ok = _quen
          ? await taiKhoan.datLai(_email.text, _matKhau.text)
          : await taiKhoan.vao(_email.text, _matKhau.text);
      if (!ok && mounted) {
        baoLoi(context, _quen ? 'Email không đúng' : 'Sai email hoặc mật khẩu');
      }
    });
    if (mounted) setState(() => _dangLam = false);
  }

  void _doiQuen() {
    _form.currentState!.reset();
    _matKhau.clear();
    _nhapLai.clear();
    setState(() => _quen = !_quen);
  }

  @override
  Widget build(BuildContext context) {
    final chu = Theme.of(context).textTheme;
    final mau = Theme.of(context).colorScheme;
    final datMoi = _dangKy || _quen;
    final ten = _dangKy
        ? 'Đăng ký'
        : _quen
        ? 'Đặt lại mật khẩu'
        : 'Đăng nhập';
    return Scaffold(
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
                  Icon(Icons.push_pin, size: 64, color: mau.primary),
                  Text(
                    'Pinmo',
                    style: chu.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    ten,
                    style: chu.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (_quen)
                    Text(
                      'Pinmo không gửi email. Nhập đúng email '
                      '${taiKhoan.emailChe} để đặt mật khẩu mới.',
                      textAlign: TextAlign.center,
                    ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (v) =>
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch((v ?? '').trim())
                        ? null
                        : 'Email không hợp lệ',
                  ),
                  TextFormField(
                    controller: _matKhau,
                    obscureText: _an,
                    decoration: InputDecoration(
                      labelText: _quen ? 'Mật khẩu mới' : 'Mật khẩu',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _an ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                        onPressed: () => setState(() => _an = !_an),
                        icon: Icon(
                          _an ? Icons.visibility : Icons.visibility_off,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        (v ?? '').length >= 6 ? null : 'Ít nhất 6 ký tự',
                  ),
                  if (datMoi)
                    TextFormField(
                      controller: _nhapLai,
                      obscureText: _an,
                      decoration: const InputDecoration(
                        labelText: 'Nhập lại mật khẩu',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) =>
                          v == _matKhau.text ? null : 'Mật khẩu không khớp',
                    ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _dangLam ? null : _gui,
                    child: Text(_quen ? 'Đổi mật khẩu' : ten),
                  ),
                  if (!_dangKy)
                    TextButton(
                      onPressed: _dangLam ? null : _doiQuen,
                      child: Text(
                        _quen ? 'Quay lại đăng nhập' : 'Quên mật khẩu?',
                      ),
                    ),
                  Text(
                    'Tài khoản chỉ lưu trên máy này, không gửi đi đâu. '
                    'Nên dùng mật khẩu riêng cho Pinmo.',
                    style: chu.bodySmall,
                    textAlign: TextAlign.center,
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
