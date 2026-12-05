enum TrangThai { sapToi, dangDi, daXong }

/// Chỉ lấy phần ngày, bỏ giờ.
DateTime chiNgay(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime homNay() => chiNgay(DateTime.now());

/// Số ngày từ [a] tới [b]. Tính bằng giờ UTC để không lệch khi đổi giờ mùa hè.
int soNgay(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String _hai(int n) => n.toString().padLeft(2, '0');

String dinhDangNgay(DateTime d) => '${_hai(d.day)}/${_hai(d.month)}/${d.year}';

String _luuNgay(DateTime d) => '${d.year}-${_hai(d.month)}-${_hai(d.day)}';

class ChuyenDi {
  final int? id;
  final String ten;
  final String noiDen;
  final DateTime ngayDi;
  final DateTime ngayVe;

  /// Tên file ảnh bìa trong thư mục ảnh của app, null nếu không có.
  final String? anhBia;

  ChuyenDi({
    this.id,
    required this.ten,
    required this.noiDen,
    required DateTime ngayDi,
    required DateTime ngayVe,
    this.anhBia,
  }) : ngayDi = chiNgay(ngayDi),
       ngayVe = chiNgay(ngayVe) {
    if (this.ngayVe.isBefore(this.ngayDi)) {
      throw ArgumentError('Ngày về phải sau ngày đi');
    }
  }

  TrangThai trangThai(DateTime hom) {
    if (soNgay(hom, ngayDi) > 0) return TrangThai.sapToi;
    if (soNgay(ngayVe, hom) > 0) return TrangThai.daXong;
    return TrangThai.dangDi;
  }

  /// Số ngày còn lại tới ngày đi.
  int conNgay(DateTime hom) => soNgay(hom, ngayDi);

  /// Hôm nay là ngày thứ mấy của chuyến (bắt đầu từ 1).
  int ngayThu(DateTime hom) => soNgay(ngayDi, hom) + 1;

  int get tongNgay => soNgay(ngayDi, ngayVe) + 1;

  ChuyenDi copyWith({
    String? ten,
    String? noiDen,
    DateTime? ngayDi,
    DateTime? ngayVe,
    String? anhBia,
    bool boAnhBia = false,
  }) => ChuyenDi(
    id: id,
    ten: ten ?? this.ten,
    noiDen: noiDen ?? this.noiDen,
    ngayDi: ngayDi ?? this.ngayDi,
    ngayVe: ngayVe ?? this.ngayVe,
    anhBia: boAnhBia ? null : anhBia ?? this.anhBia,
  );

  Map<String, Object?> toMap() => {
    'id': ?id,
    'ten': ten,
    'noi_den': noiDen,
    'ngay_di': _luuNgay(ngayDi),
    'ngay_ve': _luuNgay(ngayVe),
    'anh_bia': anhBia,
  };

  factory ChuyenDi.fromMap(Map<String, Object?> m) => ChuyenDi(
    id: m['id'] as int,
    ten: m['ten'] as String,
    noiDen: m['noi_den'] as String,
    ngayDi: DateTime.parse(m['ngay_di'] as String),
    ngayVe: DateTime.parse(m['ngay_ve'] as String),
    anhBia: m['anh_bia'] as String?,
  );
}

String dinhDangGio(DateTime d) => '${_hai(d.hour)}:${_hai(d.minute)}';

/// Ảnh chụp nhanh trong chuyến đi.
class KhoanhKhac {
  final int? id;
  final int chuyenId;

  /// Tên file ảnh trong thư mục ảnh của app.
  final String anh;
  final String ghiChu;
  final DateTime thoiGian;
  final String diaDiem;

  /// Bài nhật ký đã viết từ ảnh này, null nếu chưa viết.
  final int? nhatKyId;

  const KhoanhKhac({
    this.id,
    required this.chuyenId,
    required this.anh,
    this.ghiChu = '',
    required this.thoiGian,
    this.diaDiem = '',
    this.nhatKyId,
  });

  Map<String, Object?> toMap() => {
    'id': ?id,
    'chuyen_id': chuyenId,
    'anh': anh,
    'ghi_chu': ghiChu,
    'thoi_gian': thoiGian.toIso8601String(),
    'dia_diem': diaDiem,
    'nhat_ky_id': nhatKyId,
  };

  factory KhoanhKhac.fromMap(Map<String, Object?> m) => KhoanhKhac(
    id: m['id'] as int,
    chuyenId: m['chuyen_id'] as int,
    anh: m['anh'] as String,
    ghiChu: m['ghi_chu'] as String,
    thoiGian: DateTime.parse(m['thoi_gian'] as String),
    diaDiem: m['dia_diem'] as String,
    nhatKyId: m['nhat_ky_id'] as int?,
  );
}

const tamTrangDs = ['😄', '😊', '😐', '😔', '😫'];
const thoiTietDs = ['☀️', '⛅', '🌧️', '⛈️', '❄️'];

class NhatKy {
  final int? id;
  final int chuyenId;
  final DateTime thoiGian;
  final String tieuDe;
  final String noiDung;
  final String diaDiem;

  /// Emoji trong [tamTrangDs] / [thoiTietDs], null nếu không chọn.
  final String? tamTrang;
  final String? thoiTiet;

  /// Tên các file ảnh, theo thứ tự hiển thị.
  final List<String> anh;

  const NhatKy({
    this.id,
    required this.chuyenId,
    required this.thoiGian,
    required this.tieuDe,
    this.noiDung = '',
    this.diaDiem = '',
    this.tamTrang,
    this.thoiTiet,
    this.anh = const [],
  });

  /// Không gồm [anh]: ảnh nằm ở bảng nhat_ky_anh.
  Map<String, Object?> toMap() => {
    'id': ?id,
    'chuyen_id': chuyenId,
    'thoi_gian': thoiGian.toIso8601String(),
    'tieu_de': tieuDe,
    'noi_dung': noiDung,
    'dia_diem': diaDiem,
    'tam_trang': tamTrang,
    'thoi_tiet': thoiTiet,
  };

  factory NhatKy.fromMap(Map<String, Object?> m, List<String> anh) => NhatKy(
    id: m['id'] as int,
    chuyenId: m['chuyen_id'] as int,
    thoiGian: DateTime.parse(m['thoi_gian'] as String),
    tieuDe: m['tieu_de'] as String,
    noiDung: m['noi_dung'] as String,
    diaDiem: m['dia_diem'] as String,
    tamTrang: m['tam_trang'] as String?,
    thoiTiet: m['thoi_tiet'] as String?,
    anh: anh,
  );
}

/// Chuyến mặc định để chụp: đang đi, rồi sắp tới gần nhất, rồi vừa xong gần nhất.
/// [ds] đã sắp theo ngày đi.
ChuyenDi? chuyenMacDinh(List<ChuyenDi> ds, DateTime hom) {
  ChuyenDi? sapToi, daXong;
  for (final c in ds) {
    switch (c.trangThai(hom)) {
      case TrangThai.dangDi:
        return c;
      case TrangThai.sapToi:
        sapToi ??= c;
      case TrangThai.daXong:
        if (daXong == null || !c.ngayVe.isBefore(daXong.ngayVe)) daXong = c;
    }
  }
  return sapToi ?? daXong;
}
