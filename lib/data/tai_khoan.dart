import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';

late TaiKhoan taiKhoan;

class NguoiDung {
  final String uid;
  final String email;

  /// Đăng nhập bằng Google (không có mật khẩu Pinmo).
  final bool google;
  const NguoiDung(this.uid, this.email, {this.google = false});
}

/// Nơi giữ tài khoản thật. Test dùng bản giả, app dùng [DichVuFirebase].
abstract class DichVuTaiKhoan {
  NguoiDung? get hienTai;
  Stream<NguoiDung?> get thayDoi;
  Future<void> dangKy(String email, String matKhau);
  Future<void> dangNhap(String email, String matKhau);
  Future<void> dangNhapGoogle();
  Future<void> guiDatLai(String email);
  Future<void> dangXuat();

  /// Xác nhận lại danh tính ngay trước khi xóa (Firebase bắt buộc).
  /// [matKhau] null nếu tài khoản Google.
  Future<void> xacNhan(String? matKhau);
  Future<void> xoa();
}

class TaiKhoan extends ChangeNotifier {
  final DichVuTaiKhoan dichVu;
  late final StreamSubscription<NguoiDung?> _nghe;
  NguoiDung? _nd;

  TaiKhoan(this.dichVu) : _nd = dichVu.hienTai {
    _nghe = dichVu.thayDoi.listen((nd) {
      if (nd?.uid == _nd?.uid) return;
      _nd = nd;
      notifyListeners();
    });
  }

  NguoiDung? get nguoiDung => _nd;
  bool get dangNhap => _nd != null;
  String get email => _nd?.email ?? '';

  @override
  void dispose() {
    _nghe.cancel();
    super.dispose();
  }
}

/// Lỗi Firebase sang câu tiếng Việt cho người dùng.
LoiNguoiDung loiTaiKhoan(FirebaseAuthException e) => LoiNguoiDung(
  switch (e.code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => tr('Sai email hoặc mật khẩu'),
    'email-already-in-use' => tr('Email này đã có tài khoản, hãy đăng nhập'),
    'invalid-email' => tr('Email không hợp lệ'),
    'weak-password' => tr('Mật khẩu quá yếu, cần ít nhất 6 ký tự'),
    'network-request-failed' => tr('Không có mạng, thử lại sau'),
    'too-many-requests' => tr('Thử sai quá nhiều lần, đợi một lát rồi thử lại'),
    'user-disabled' => tr('Tài khoản đã bị khóa'),
    'requires-recent-login' => tr('Cần đăng nhập lại để làm việc này'),
    'user-mismatch' => tr('Tài khoản xác nhận không khớp'),
    'operation-not-allowed' => tr(
      'Cách đăng nhập này chưa được bật trên máy chủ Pinmo',
    ),
    _ => tr('Lỗi tài khoản ({})', [e.code]),
  },
);

class DichVuFirebase implements DichVuTaiKhoan {
  /// OAuth client loại web trong android/app/google-services.json.
  static const _webClientId =
      '662434449689-4kfqre1n6olfe6ltpugriace2bs9cgf8.apps.googleusercontent.com';

  final _auth = FirebaseAuth.instance;
  Future<void>? _khoiTaoGoogle;

  static NguoiDung? _doi(User? u) => u == null
      ? null
      : NguoiDung(
          u.uid,
          u.email ?? '',
          google: u.providerData.any((p) => p.providerId == 'google.com'),
        );

  @override
  NguoiDung? get hienTai => _doi(_auth.currentUser);

  @override
  Stream<NguoiDung?> get thayDoi => _auth.authStateChanges().map(_doi);

  Future<void> _lam(Future<void> Function() viec) async {
    try {
      await viec();
    } on FirebaseAuthException catch (e) {
      throw loiTaiKhoan(e);
    }
  }

  @override
  Future<void> dangKy(String email, String matKhau) => _lam(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: matKhau,
    ),
  );

  @override
  Future<void> dangNhap(String email, String matKhau) => _lam(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: matKhau,
    ),
  );

  Future<AuthCredential> _theGoogle() async {
    final g = GoogleSignIn.instance;
    await (_khoiTaoGoogle ??= g.initialize(serverClientId: _webClientId));
    try {
      final tk = await g.authenticate();
      return GoogleAuthProvider.credential(idToken: tk.authentication.idToken);
    } on GoogleSignInException catch (e) {
      throw LoiNguoiDung(
        e.code == GoogleSignInExceptionCode.canceled
            ? tr('Đã hủy đăng nhập Google')
            : tr('Không đăng nhập Google được ({})', [e.code.name]),
      );
    }
  }

  @override
  Future<void> dangNhapGoogle() async {
    final the = await _theGoogle();
    await _lam(() => _auth.signInWithCredential(the));
  }

  @override
  Future<void> guiDatLai(String email) {
    _auth.setLanguageCode('vi');
    return _lam(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  @override
  Future<void> dangXuat() async {
    if (hienTai?.google ?? false) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
    await _auth.signOut();
  }

  @override
  Future<void> xacNhan(String? matKhau) async {
    final u = _auth.currentUser!;
    final the = matKhau == null
        ? await _theGoogle()
        : EmailAuthProvider.credential(email: u.email!, password: matKhau);
    await _lam(() => u.reauthenticateWithCredential(the));
  }

  @override
  Future<void> xoa() async {
    final google = hienTai?.google ?? false;
    await _lam(() => _auth.currentUser!.delete());
    if (google) await GoogleSignIn.instance.disconnect().catchError((_) {});
  }
}
