import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:sqflite/sqflite.dart';

late CoSoDuLieu csdl;

class CoSoDuLieu extends ChangeNotifier {
  final Database _db;

  /// Thư mục chứa ảnh do app chép vào.
  final String thuMucAnh;

  List<ChuyenDi> _chuyenDi = const [];
  List<KhoanhKhac> _khoanhKhac = const [];
  List<NhatKy> _nhatKy = const [];
  List<LichTrinh> _lichTrinh = const [];
  List<HanhLy> _hanhLy = const [];
  List<ChiTieu> _chiTieu = const [];

  CoSoDuLieu._(this._db, this.thuMucAnh);

  static int _dem = 0;

  /// Dữ liệu riêng của tài khoản [uid]: file `pinmo_<uid>.db` và thư mục `anh/<uid>`.
  /// Test truyền [factory], [duongDan], [thuMucAnh] để không đụng dữ liệu thật.
  static Future<CoSoDuLieu> mo({
    String? uid,
    DatabaseFactory? factory,
    String? duongDan,
    String? thuMucAnh,
  }) async {
    final f = factory ?? databaseFactory;
    if (duongDan == null) {
      final goc = await f.getDatabasesPath();
      final anhGoc = p.join(
        (await getApplicationDocumentsDirectory()).path,
        'anh',
      );
      duongDan = p.join(goc, uid == null ? 'pinmo.db' : 'pinmo_$uid.db');
      thuMucAnh ??= uid == null ? anhGoc : p.join(anhGoc, uid);
      if (uid != null) await _chuyenDuLieuCu(goc, anhGoc, duongDan, thuMucAnh);
    }
    thuMucAnh ??= p.join(
      (await getApplicationDocumentsDirectory()).path,
      'anh',
    );
    await Directory(thuMucAnh).create(recursive: true);
    final db = await f.openDatabase(
      duongDan,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, _) async {
          await _taoV1(db);
          await _taoV2(db);
          await _taoV3(db);
          await _taoV4(db);
          await _taoV5(db);
          await _taoV6(db);
        },
        onUpgrade: (db, cu, _) async {
          if (cu < 2) await _taoV2(db);
          if (cu < 3) await _taoV3(db);
          if (cu < 4) await _taoV4(db);
          if (cu < 5) await _taoV5(db);
          if (cu < 6) await _taoV6(db);
        },
      ),
    );
    final c = CoSoDuLieu._(db, thuMucAnh);
    await c._docLai();
    return csdl = c;
  }

  /// Bản trước khi có tài khoản Firebase lưu chung pinmo.db và anh/:
  /// giao cho tài khoản đầu tiên đăng nhập trên máy.
  static Future<void> _chuyenDuLieuCu(
    String goc,
    String anhGoc,
    String dbMoi,
    String anhMoi,
  ) async {
    final cu = File(p.join(goc, 'pinmo.db'));
    if (await File(dbMoi).exists() || !await cu.exists()) return;
    await cu.rename(dbMoi);
    await Directory(anhMoi).create(recursive: true);
    await for (final f in Directory(anhGoc).list()) {
      if (f is File) await f.rename(p.join(anhMoi, p.basename(f.path)));
    }
  }

  static Future<void> _taoV1(Database db) => db.execute('''
    CREATE TABLE chuyen_di(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ten TEXT NOT NULL,
      noi_den TEXT NOT NULL,
      ngay_di TEXT NOT NULL,
      ngay_ve TEXT NOT NULL,
      anh_bia TEXT
    )''');

  /// Giai đoạn 2: chụp nhanh và nhật ký.
  static Future<void> _taoV2(Database db) async {
    await db.execute('''
      CREATE TABLE khoanh_khac(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chuyen_id INTEGER NOT NULL,
        anh TEXT NOT NULL,
        ghi_chu TEXT NOT NULL,
        thoi_gian TEXT NOT NULL,
        dia_diem TEXT NOT NULL,
        nhat_ky_id INTEGER
      )''');
    await db.execute('''
      CREATE TABLE nhat_ky(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chuyen_id INTEGER NOT NULL,
        thoi_gian TEXT NOT NULL,
        tieu_de TEXT NOT NULL,
        noi_dung TEXT NOT NULL,
        dia_diem TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE nhat_ky_anh(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nhat_ky_id INTEGER NOT NULL,
        anh TEXT NOT NULL,
        thu_tu INTEGER NOT NULL
      )''');
  }

  /// Giai đoạn 3: tâm trạng và thời tiết của bài nhật ký.
  static Future<void> _taoV3(Database db) async {
    await db.execute('ALTER TABLE nhat_ky ADD COLUMN tam_trang TEXT');
    await db.execute('ALTER TABLE nhat_ky ADD COLUMN thoi_tiet TEXT');
  }

  /// Giai đoạn 4: lịch trình, hành lý, chi tiêu, ngân sách.
  static Future<void> _taoV4(Database db) async {
    await db.execute('ALTER TABLE chuyen_di ADD COLUMN ngan_sach INTEGER');
    await db.execute('''
      CREATE TABLE lich_trinh(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chuyen_id INTEGER NOT NULL,
        ngay TEXT NOT NULL,
        gio TEXT,
        viec TEXT NOT NULL,
        xong INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE hanh_ly(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chuyen_id INTEGER NOT NULL,
        ten TEXT NOT NULL,
        nhom TEXT NOT NULL,
        da_soan INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE chi_tieu(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chuyen_id INTEGER NOT NULL,
        so_tien INTEGER NOT NULL,
        danh_muc TEXT NOT NULL,
        ghi_chu TEXT NOT NULL,
        ngay TEXT NOT NULL
      )''');
  }

  /// Giai đoạn 5: đánh dấu yêu thích ảnh và bài nhật ký.
  static Future<void> _taoV5(Database db) async {
    for (final b in ['khoanh_khac', 'nhat_ky']) {
      await db.execute(
        'ALTER TABLE $b ADD COLUMN yeu_thich INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  /// Giai đoạn 6: mã chuyến không đổi giữa các máy, dùng để đồng bộ.
  static Future<void> _taoV6(Database db) async {
    await db.execute('ALTER TABLE chuyen_di ADD COLUMN ma TEXT');
    for (final r in await db.query('chuyen_di', columns: ['id'])) {
      await db.update(
        'chuyen_di',
        {'ma': maMoi()},
        where: 'id = ?',
        whereArgs: [r['id']],
      );
    }
  }

  /// [bang] là 'khoanh_khac' hoặc 'nhat_ky'.
  Future<void> datYeuThich(String bang, int id, bool yeuThich) async {
    assert(bang == 'khoanh_khac' || bang == 'nhat_ky');
    await _db.update(
      bang,
      {'yeu_thich': yeuThich ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    await _docLai();
  }

  List<KhoanhKhac> get khoanhKhac => _khoanhKhac;
  List<NhatKy> get nhatKy => _nhatKy;

  /// Bảng chỉ có dữ liệu chữ, xóa theo chuyến là đủ.
  static const _bangPhu = ['lich_trinh', 'hanh_ly', 'chi_tieu'];

  List<ChuyenDi> get chuyenDi => _chuyenDi;

  List<LichTrinh> lichTrinhCua(int chuyenId) =>
      _lichTrinh.where((x) => x.chuyenId == chuyenId).toList();

  List<HanhLy> hanhLyCua(int chuyenId) =>
      _hanhLy.where((x) => x.chuyenId == chuyenId).toList();

  List<ChiTieu> chiTieuCua(int chuyenId) =>
      _chiTieu.where((x) => x.chuyenId == chuyenId).toList();

  /// Thêm (id null) hoặc sửa một dòng của [bang] trong [_bangPhu].
  Future<void> luuDong(String bang, Map<String, Object?> dong) async {
    assert(_bangPhu.contains(bang));
    final id = dong['id'];
    if (id == null) {
      await _db.insert(bang, dong);
    } else {
      await _db.update(bang, dong, where: 'id = ?', whereArgs: [id]);
    }
    await _docLai();
  }

  Future<void> themNhieuDong(String bang, List<Map<String, Object?>> ds) async {
    assert(_bangPhu.contains(bang));
    await _db.transaction((t) async {
      for (final d in ds) {
        await t.insert(bang, d);
      }
    });
    await _docLai();
  }

  Future<void> xoaDong(String bang, int id) async {
    assert(_bangPhu.contains(bang));
    await _db.delete(bang, where: 'id = ?', whereArgs: [id]);
    await _docLai();
  }

  /// Bài nhật ký của một chuyến, cũ nhất trước.
  List<NhatKy> nhatKyCua(int chuyenId) =>
      _nhatKy.where((n) => n.chuyenId == chuyenId).toList();

  /// Ảnh chụp nhanh của một chuyến, mới nhất trước.
  List<KhoanhKhac> khoanhKhacCua(int chuyenId) =>
      _khoanhKhac.where((k) => k.chuyenId == chuyenId).toList();

  ChuyenDi? timChuyen(int id) => _tim(_chuyenDi, (c) => c.id == id);

  KhoanhKhac? timKhoanhKhac(int id) => _tim(_khoanhKhac, (k) => k.id == id);

  NhatKy? timNhatKy(int id) => _tim(_nhatKy, (n) => n.id == id);

  static T? _tim<T>(List<T> ds, bool Function(T) dung) {
    for (final x in ds) {
      if (dung(x)) return x;
    }
    return null;
  }

  String duongDanAnh(String ten) => p.join(thuMucAnh, ten);

  Future<void> _docLai() async {
    final chuyen = await _db.query('chuyen_di', orderBy: 'ngay_di, id');
    final kk = await _db.query(
      'khoanh_khac',
      orderBy: 'thoi_gian DESC, id DESC',
    );
    final nk = await _db.query('nhat_ky', orderBy: 'thoi_gian, id');
    final anhNk = <int, List<String>>{};
    for (final r in await _db.query('nhat_ky_anh', orderBy: 'thu_tu')) {
      (anhNk[r['nhat_ky_id'] as int] ??= []).add(r['anh'] as String);
    }
    final lt = await _db.query('lich_trinh', orderBy: 'ngay, gio, id');
    final hl = await _db.query('hanh_ly', orderBy: 'id');
    final ct = await _db.query('chi_tieu', orderBy: 'ngay DESC, id DESC');
    _lichTrinh = List.unmodifiable(lt.map(LichTrinh.fromMap));
    _hanhLy = List.unmodifiable(hl.map(HanhLy.fromMap));
    _chiTieu = List.unmodifiable(ct.map(ChiTieu.fromMap));
    _chuyenDi = List.unmodifiable(chuyen.map(ChuyenDi.fromMap));
    _khoanhKhac = List.unmodifiable(kk.map(KhoanhKhac.fromMap));
    _nhatKy = List.unmodifiable(
      nk.map((m) => NhatKy.fromMap(m, anhNk[m['id']] ?? const [])),
    );
    notifyListeners();
  }

  Future<void> themChuyen(ChuyenDi c) async {
    await _db.insert('chuyen_di', {...c.toMap()..remove('id'), 'ma': maMoi()});
    await _docLai();
  }

  Future<void> suaChuyen(ChuyenDi c) async {
    final cu = timChuyen(c.id!);
    await _db.update(
      'chuyen_di',
      c.toMap(),
      where: 'id = ?',
      whereArgs: [c.id],
    );
    // Chỉ xóa ảnh cũ sau khi đã lưu xong bản mới.
    if (cu?.anhBia != c.anhBia) await xoaAnh(cu?.anhBia);
    await _docLai();
  }

  /// Xóa chuyến cùng ảnh chụp nhanh, nhật ký và mọi file ảnh của nó.
  Future<void> xoaChuyen(ChuyenDi c) async {
    final anh = <String?>[c.anhBia];
    await _db.transaction((t) async {
      final nk = '(SELECT id FROM nhat_ky WHERE chuyen_id = ?)';
      for (final r in await t.query(
        'khoanh_khac',
        columns: ['anh'],
        where: 'chuyen_id = ?',
        whereArgs: [c.id],
      )) {
        anh.add(r['anh'] as String);
      }
      for (final r in await t.query(
        'nhat_ky_anh',
        columns: ['anh'],
        where: 'nhat_ky_id IN $nk',
        whereArgs: [c.id],
      )) {
        anh.add(r['anh'] as String);
      }
      await t.delete(
        'nhat_ky_anh',
        where: 'nhat_ky_id IN $nk',
        whereArgs: [c.id],
      );
      await t.delete('nhat_ky', where: 'chuyen_id = ?', whereArgs: [c.id]);
      await t.delete('khoanh_khac', where: 'chuyen_id = ?', whereArgs: [c.id]);
      for (final b in _bangPhu) {
        await t.delete(b, where: 'chuyen_id = ?', whereArgs: [c.id]);
      }
      await t.delete('chuyen_di', where: 'id = ?', whereArgs: [c.id]);
    });
    // File chỉ xóa sau khi dữ liệu đã xóa xong.
    for (final a in anh) {
      await xoaAnh(a);
    }
    await _docLai();
  }

  /// [k.anh] phải là file đã chép vào app bằng [luuAnh].
  Future<void> themKhoanhKhac(KhoanhKhac k) async {
    await _db.insert('khoanh_khac', k.toMap()..remove('id'));
    await _docLai();
  }

  /// Bài nhật ký viết từ ảnh vẫn giữ bản sao ảnh riêng nên không bị mất.
  Future<void> xoaKhoanhKhac(KhoanhKhac k) async {
    await _db.delete('khoanh_khac', where: 'id = ?', whereArgs: [k.id]);
    await xoaAnh(k.anh);
    await _docLai();
  }

  /// Thêm hoặc sửa bài [n]. Ảnh trong [n.anh] phải đã chép vào app.
  /// [tu]: ảnh chụp nhanh mà bài được viết từ đó, sẽ được đánh dấu.
  /// Ảnh của bản cũ không còn dùng sẽ bị xóa sau khi lưu xong.
  Future<void> luuNhatKy(NhatKy n, {KhoanhKhac? tu}) async {
    final cu = n.id == null ? null : timNhatKy(n.id!);
    await _db.transaction((t) async {
      var id = n.id;
      if (id == null) {
        id = await t.insert('nhat_ky', n.toMap());
      } else {
        await t.update('nhat_ky', n.toMap(), where: 'id = ?', whereArgs: [id]);
        await t.delete('nhat_ky_anh', where: 'nhat_ky_id = ?', whereArgs: [id]);
      }
      for (var i = 0; i < n.anh.length; i++) {
        await t.insert('nhat_ky_anh', {
          'nhat_ky_id': id,
          'anh': n.anh[i],
          'thu_tu': i,
        });
      }
      if (tu != null) {
        await t.update(
          'khoanh_khac',
          {'nhat_ky_id': id},
          where: 'id = ?',
          whereArgs: [tu.id],
        );
      }
    });
    for (final a in cu?.anh ?? const <String>[]) {
      if (!n.anh.contains(a)) await xoaAnh(a);
    }
    await _docLai();
  }

  /// Xóa bài và ảnh của bài; ảnh chụp nhanh gốc thì giữ lại.
  Future<void> xoaNhatKy(NhatKy n) async {
    await _db.transaction((t) async {
      await t.delete('nhat_ky_anh', where: 'nhat_ky_id = ?', whereArgs: [n.id]);
      await t.delete('nhat_ky', where: 'id = ?', whereArgs: [n.id]);
      await t.update(
        'khoanh_khac',
        {'nhat_ky_id': null},
        where: 'nhat_ky_id = ?',
        whereArgs: [n.id],
      );
    });
    for (final a in n.anh) {
      await xoaAnh(a);
    }
    await _docLai();
  }

  /// Chép ảnh từ [nguon] vào thư mục của app, trả về tên file mới.
  Future<String> luuAnh(String nguon) async {
    // Thêm số đếm: chép nhiều ảnh liền nhau có thể trùng micro giây.
    final ten =
        'a${DateTime.now().microsecondsSinceEpoch}_${_dem++}'
        '${p.extension(nguon).toLowerCase()}';
    await File(nguon).copy(duongDanAnh(ten));
    return ten;
  }

  Future<void> xoaAnh(String? ten) async {
    if (ten == null) return;
    final f = File(duongDanAnh(ten));
    if (await f.exists()) await f.delete();
  }

  /// Xóa mọi dữ liệu và toàn bộ ảnh của app.
  Future<void> xoaHet() async {
    await _db.transaction((t) async {
      for (final bang in [
        'nhat_ky_anh',
        'nhat_ky',
        'khoanh_khac',
        ..._bangPhu,
        'chuyen_di',
      ]) {
        await t.delete(bang);
      }
    });
    final thuMuc = Directory(thuMucAnh);
    if (await thuMuc.exists()) await thuMuc.delete(recursive: true);
    await thuMuc.create(recursive: true);
    await _docLai();
  }

  Future<void> dong() => _db.close();

  // ---- Đồng bộ: một chuyến cùng mọi dòng con thành một Map chỉ có chữ, số. ----

  /// Mã đồng bộ -> id trên máy của mọi chuyến.
  Future<Map<String, int>> maChuyen() async => {
    for (final r in await _db.query('chuyen_di', columns: ['id', 'ma']))
      r['ma'] as String: r['id'] as int,
  };

  static Map<String, Object?> _bo(Map<String, Object?> m, List<String> cot) =>
      {...m}..removeWhere((k, _) => cot.contains(k));

  Future<Map<String, Object?>> xuatChuyen(int id) async {
    final c = (await _db.query(
      'chuyen_di',
      where: 'id = ?',
      whereArgs: [id],
    )).single;
    Future<List<Map<String, Object?>>> con(String bang) async => [
      for (final r in await _db.query(
        bang,
        where: 'chuyen_id = ?',
        whereArgs: [id],
        orderBy: 'id',
      ))
        _bo(r, ['chuyen_id']),
    ];
    final nhatKy = await con('nhat_ky');
    for (final n in nhatKy) {
      n['anh'] = [
        for (final r in await _db.query(
          'nhat_ky_anh',
          where: 'nhat_ky_id = ?',
          whereArgs: [n['id']],
          orderBy: 'thu_tu',
        ))
          r['anh'],
      ];
    }
    return {
      'chuyen': _bo(c, ['id']),
      'khoanh_khac': await con('khoanh_khac'),
      'nhat_ky': nhatKy,
      for (final b in _bangPhu)
        b: [
          for (final r in await con(b)) _bo(r, ['id']),
        ],
    };
  }

  /// Thêm một chuyến từ [xuatChuyen] của máy khác; id trên máy được cấp mới.
  // shortcut: ảnh chỉ có tên file, máy mới không có file thì hiện ô ảnh hỏng; đẩy ảnh lên Storage khi cần.
  Future<void> nhapChuyen(Map<String, Object?> d) async {
    List<Map<String, Object?>> ds(String k) => [
      for (final x in (d[k] as List? ?? const []))
        Map<String, Object?>.from(x as Map),
    ];
    await _db.transaction((t) async {
      final id = await t.insert(
        'chuyen_di',
        Map<String, Object?>.from(d['chuyen']! as Map),
      );
      final doiNk = <Object?, int>{};
      for (final n in ds('nhat_ky')) {
        final anh = (n.remove('anh') as List?) ?? const [];
        final moi = await t.insert('nhat_ky', {
          ..._bo(n, ['id']),
          'chuyen_id': id,
        });
        doiNk[n['id']] = moi;
        for (var i = 0; i < anh.length; i++) {
          await t.insert('nhat_ky_anh', {
            'nhat_ky_id': moi,
            'anh': anh[i],
            'thu_tu': i,
          });
        }
      }
      for (final k in ds('khoanh_khac')) {
        await t.insert('khoanh_khac', {
          ..._bo(k, ['id']),
          'chuyen_id': id,
          'nhat_ky_id': doiNk[k['nhat_ky_id']],
        });
      }
      for (final b in _bangPhu) {
        for (final r in ds(b)) {
          await t.insert(b, {...r, 'chuyen_id': id});
        }
      }
    });
    await _docLai();
  }
}

/// Mã ngẫu nhiên 32 ký tự hex.
String maMoi() {
  final r = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
