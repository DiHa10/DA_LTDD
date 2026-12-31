import 'package:pinmo/utils/ngon_ngu.dart';

/// Thêm số 0 cho đủ hai chữ số: 7 -> "07".
String _haiChuSo(int so) => so.toString().padLeft(2, '0');

/// Ngày dạng "31/12/2026".
String chuNgay(DateTime luc) =>
    '${_haiChuSo(luc.day)}/${_haiChuSo(luc.month)}/${luc.year}';

/// Giờ dạng "08:05".
String chuGio(DateTime luc) =>
    '${_haiChuSo(luc.hour)}:${_haiChuSo(luc.minute)}';

/// Hai thời điểm có cùng một ngày không.
bool cungNgay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Tiêu đề của một ngày trong nhật ký: "Hôm nay" hoặc "31/12/2026".
String tieuDeNgay(DateTime luc) =>
    cungNgay(luc, DateTime.now()) ? dich('Hôm nay') : chuNgay(luc);
