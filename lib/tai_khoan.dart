import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

late TaiKhoan taiKhoan;

// shortcut: một tài khoản demo lưu trên máy, đổi sang Firebase Auth khi cần bảo mật thật hoặc nhiều máy.
class TaiKhoan extends ChangeNotifier {
  static const _khoa = 'tai_khoan';

  final SharedPreferences _prefs;
  Map<String, dynamic>? _tk;

  TaiKhoan._(this._prefs, this._tk);

  static Future<TaiKhoan> tai() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_khoa);
    return taiKhoan = TaiKhoan._(
      prefs,
      s == null ? null : jsonDecode(s) as Map<String, dynamic>,
    );
  }

  bool get daCo => _tk != null;
  bool get dangNhap => _tk?['dangNhap'] == true;
  String get email => _tk?['email'] as String? ?? '';

  /// an@gmail.com -> a***@gmail.com
  String get emailChe => email.replaceRange(1, email.indexOf('@'), '***');

  Future<void> dangKy(String email, String matKhau) {
    if (daCo) throw StateError('Máy này đã có tài khoản');
    return _ghi(_tao(email, matKhau));
  }

  /// Trả về false nếu sai email hoặc mật khẩu.
  Future<bool> vao(String email, String matKhau) async {
    if (!_dungEmail(email) ||
        _bam(matKhau, _tk!['muoi'] as String) != _tk!['bam']) {
      return false;
    }
    await _ghi({..._tk!, 'dangNhap': true});
    return true;
  }

  /// Bản demo không gửi được email, nên chỉ kiểm tra đúng email đã đăng ký.
  Future<bool> datLai(String email, String matKhau) async {
    if (!_dungEmail(email)) return false;
    await _ghi(_tao(email, matKhau));
    return true;
  }

  Future<void> ra() => _ghi({..._tk!, 'dangNhap': false});

  /// Xóa hẳn tài khoản khỏi máy (CH Play bắt buộc có chức năng này).
  Future<void> xoa() async {
    if (!await _prefs.remove(_khoa)) {
      throw Exception('Không xóa được tài khoản');
    }
    _tk = null;
    notifyListeners();
  }

  bool _dungEmail(String e) => daCo && _chuan(e) == email;

  String _chuan(String e) => e.trim().toLowerCase();

  Map<String, dynamic> _tao(String email, String matKhau) {
    final r = Random.secure();
    final muoi = base64Encode(List.generate(16, (_) => r.nextInt(256)));
    return {
      'email': _chuan(email),
      'muoi': muoi,
      'bam': _bam(matKhau, muoi),
      'dangNhap': true,
    };
  }

  // PBKDF2-HMAC-SHA256, một khối.
  String _bam(String matKhau, String muoi) {
    final hmac = Hmac(sha256, utf8.encode(matKhau));
    var u = hmac.convert([...base64Decode(muoi), 0, 0, 0, 1]).bytes;
    final kq = [...u];
    for (var i = 1; i < 20000; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < kq.length; j++) {
        kq[j] ^= u[j];
      }
    }
    return base64Encode(kq);
  }

  Future<void> _ghi(Map<String, dynamic> moi) async {
    if (!await _prefs.setString(_khoa, jsonEncode(moi))) {
      throw Exception('Không ghi được tài khoản');
    }
    _tk = moi;
    notifyListeners();
  }
}
