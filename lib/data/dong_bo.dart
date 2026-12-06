import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';

/// Đồng bộ đang chạy cho tài khoản hiện tại; null khi chưa đăng nhập hoặc trong test.
DongBo? dongBo;

/// Đẩy phần chữ của từng chuyến lên Firestore: `users/{uid}/chuyen/{ma}`.
/// Máy là nơi chính; khi đăng nhập, chuyến có trên mây mà máy chưa có thì được tải về.
// shortcut: chuyến xóa ở máy A vẫn còn ở máy B và sẽ được B đẩy lại; cần cờ "đã xóa" nếu dùng nhiều máy cùng lúc.
class DongBo {
  final CollectionReference<Map<String, dynamic>> _kho;
  final CoSoDuLieu _db;

  /// Mã chuyến -> nội dung đã có trên mây, để chỉ gửi chuyến đã đổi.
  final _daGui = <String, String>{};
  Timer? _hen;
  bool _dangGui = false, _canGuiLai = false;

  DongBo._(this._kho, this._db);

  static Future<DongBo> batDau(String uid, CoSoDuLieu db) async {
    final d = DongBo._(
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('chuyen'),
      db,
    );
    await d._keoVe();
    db.addListener(d._henGui);
    d._henGui();
    return dongBo = d;
  }

  Future<void> _keoVe() async {
    try {
      final coSan = await _db.maChuyen();
      for (final doc in (await _kho.get()).docs) {
        final duLieu = doc.data()['du_lieu'];
        if (duLieu is! Map) continue;
        if (!coSan.containsKey(doc.id)) {
          await _db.nhapChuyen(Map<String, Object?>.from(duLieu));
        }
        _daGui[doc.id] = jsonEncode(duLieu);
      }
    } catch (e) {
      // Mất mạng: dùng dữ liệu trên máy, lần sau mở app sẽ thử lại.
      debugPrint('Không tải được dữ liệu trên mây: $e');
    }
  }

  void _henGui() {
    _hen?.cancel();
    _hen = Timer(const Duration(seconds: 2), _gui);
  }

  Future<void> _gui() async {
    if (_dangGui) {
      _canGuiLai = true;
      return;
    }
    _dangGui = true;
    try {
      final ma = await _db.maChuyen();
      final lo = _kho.firestore.batch();
      final doi = <String>[];
      for (final MapEntry(key: m, value: id) in ma.entries) {
        final duLieu = await _db.xuatChuyen(id);
        final chu = jsonEncode(duLieu);
        if (_daGui[m] == chu) continue;
        lo.set(_kho.doc(m), {
          'du_lieu': duLieu,
          'cap_nhat': FieldValue.serverTimestamp(),
        });
        _daGui[m] = chu;
        doi.add(m);
      }
      for (final m in _daGui.keys.where((k) => !ma.containsKey(k)).toList()) {
        lo.delete(_kho.doc(m));
        _daGui.remove(m);
        doi.add(m);
      }
      if (doi.isEmpty) return;
      // Không chờ: khi mất mạng Firestore giữ lại và tự gửi lúc có mạng.
      unawaited(
        lo.commit().catchError((Object e) {
          debugPrint('Gửi lên mây lỗi: $e');
          doi.forEach(_daGui.remove);
        }),
      );
    } catch (e) {
      debugPrint('Đồng bộ lỗi: $e');
    } finally {
      _dangGui = false;
      if (_canGuiLai) {
        _canGuiLai = false;
        _henGui();
      }
    }
  }

  /// Gửi nốt thay đổi rồi ngừng (trước khi đăng xuất).
  Future<void> dung() async {
    _db.removeListener(_henGui);
    _hen?.cancel();
    await _gui();
    await _kho.firestore.waitForPendingWrites().timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    if (dongBo == this) dongBo = null;
  }

  /// Xóa mọi chuyến của tài khoản trên mây (khi xóa tài khoản).
  Future<void> xoaTrenMay() async {
    _db.removeListener(_henGui);
    _hen?.cancel();
    final lo = _kho.firestore.batch();
    for (final d in (await _kho.get(
      const GetOptions(source: Source.server),
    )).docs) {
      lo.delete(d.reference);
    }
    await lo.commit();
    _daGui.clear();
    if (dongBo == this) dongBo = null;
  }
}
