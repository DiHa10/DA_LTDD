import 'package:material_ui/material_ui.dart';

/// Ngôn ngữ đang dùng: 'vi' (tiếng Việt) hoặc 'en' (tiếng Anh).
String ngonNgu = 'vi';

/// Điện thoại đặt tiếng Việt thì app dùng tiếng Việt, còn lại dùng tiếng Anh.
void chonNgonNguTheoMay() {
  final ngonNguMay =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  ngonNgu = ngonNguMay == 'vi' ? 'vi' : 'en';
}

/// Trả về câu [cauTiengViet] theo ngôn ngữ đang dùng.
/// Nếu trong câu có `{}` thì thay bằng [giaTri].
/// Ví dụ: `dich('Zoom {}', '2x')` ra "Zoom 2x".
String dich(String cauTiengViet, [Object? giaTri]) {
  final cau = ngonNgu == 'en'
      ? (_tiengAnh[cauTiengViet] ?? cauTiengViet)
      : cauTiengViet;
  return cau.replaceFirst('{}', '$giaTri');
}

/// Từ điển: câu tiếng Việt -> câu tiếng Anh.
const _tiengAnh = {
  // Dùng chung
  'Có lỗi: {}': 'Something went wrong: {}',
  'Không mở được dữ liệu: {}': 'Could not open your data: {}',
  'Hủy': 'Cancel',
  'Lưu': 'Save',
  'Xóa': 'Delete',
  'Ghi chú': 'Note',
  'Nhật ký': 'Journal',
  'Hôm nay': 'Today',

  // Màn chụp ảnh
  'Máy không có camera.': 'This device has no camera.',
  'Không mở được camera.': 'Could not open the camera.',
  'Pinmo chưa được dùng camera.\nVào Cài đặt > Ứng dụng > Pinmo > Quyền để cho phép.': 'Pinmo is not allowed to use the camera.\nGo to Settings > Apps > Pinmo > Permissions to allow it.',
  'Chụp': 'Take photo',
  'Chụp lại': 'Retake',
  'Đổi camera': 'Switch camera',
  'Zoom {}': 'Zoom {}',
  'Hôm nay có gì vui?': 'What happened today?',
  'Đã lưu vào nhật ký': 'Saved to your journal',
  'Bấm nút tròn để chụp tấm đầu tiên.':
      'Tap the round button to take your first photo.',

  // Màn nhật ký và màn xem ảnh
  'Nhật ký còn trống.\nHãy chụp tấm ảnh đầu tiên.':
      'Your journal is empty.\nTake your first photo.',
  'Chưa có ghi chú': 'No note yet',
  'Sửa ghi chú': 'Edit note',
  'Lưu về máy': 'Save to device',
  'Đã lưu vào máy': 'Saved to your device',
  'Không lưu được ảnh': 'Could not save the photo',
  'Xóa mục này? Không hoàn tác được.':
      'Delete this entry? This cannot be undone.',
};
