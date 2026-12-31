/// Một mục trong nhật ký: một tấm ảnh kèm lời ghi chú.
class MucNhatKy {
  /// Số thứ tự do cơ sở dữ liệu tự cấp.
  final int id;

  /// Tên file ảnh trong thư mục ảnh của app.
  /// Để trống nếu là bài nhật ký cũ chỉ có chữ, không có ảnh.
  final String tenFileAnh;

  /// Lời ghi chú người dùng viết cho ảnh.
  final String ghiChu;

  /// Lúc chụp ảnh.
  final DateTime thoiGian;

  /// Địa điểm đã nhập ở bản cũ. Bản này không còn ô nhập, chỉ hiện lại.
  final String diaDiem;

  const MucNhatKy({
    required this.id,
    required this.tenFileAnh,
    required this.ghiChu,
    required this.thoiGian,
    required this.diaDiem,
  });

  /// Tạo mục từ một dòng đọc trong cơ sở dữ liệu.
  factory MucNhatKy.tuDong(Map<String, Object?> dong) => MucNhatKy(
    id: dong['id'] as int,
    tenFileAnh: dong['anh'] as String,
    ghiChu: dong['ghi_chu'] as String,
    thoiGian: DateTime.parse(dong['thoi_gian'] as String),
    diaDiem: dong['dia_diem'] as String,
  );

  bool get coAnh => tenFileAnh.isNotEmpty;
}
