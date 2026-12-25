import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ngôn ngữ giao diện: 'vi' hoặc 'en'.
final ngonNgu = ValueNotifier<String>('vi');

const _khoa = 'ngon_ngu';

/// Lấy ngôn ngữ đã chọn; chưa chọn thì theo máy (tiếng Việt là 'vi', còn lại 'en').
Future<void> docNgonNgu() async {
  final ma = (await SharedPreferences.getInstance()).getString(_khoa);
  final may =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'vi'
      ? 'vi'
      : 'en';
  ngonNgu.value = ma == 'vi' || ma == 'en' ? ma! : may;
}

/// Đổi ngôn ngữ, lưu lại rồi dựng lại mọi màn hình đang mở (giữ nguyên trạng thái).
Future<void> doiNgonNgu(String ma) async {
  ngonNgu.value = ma;
  await (await SharedPreferences.getInstance()).setString(_khoa, ma);
  void dung(Element e) {
    e.markNeedsBuild();
    e.visitChildren(dung);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(dung);
}

/// Chỉ có hai ngôn ngữ: nút đổi ghi tên ngôn ngữ sẽ chuyển sang.
String get tenNgonNguKia => ngonNgu.value == 'vi' ? 'English' : 'Tiếng Việt';

Future<void> doiNgonNguKia() => doiNgonNgu(ngonNgu.value == 'vi' ? 'en' : 'vi');

/// Chữ giao diện theo ngôn ngữ đang chọn. Khóa là câu tiếng Việt;
/// mỗi `{}` lần lượt được thay bằng một phần tử của [so].
String tr(String vi, [List<Object?> so = const []]) {
  var s = ngonNgu.value == 'en' ? (_en[vi] ?? vi) : vi;
  for (final x in so) {
    s = s.replaceFirst('{}', '$x');
  }
  return s;
}

/// "3 ảnh" / "3 photos": đếm có số nhiều cho tiếng Anh.
String dem(int n, String vi) {
  if (ngonNgu.value != 'en') return '$n $vi';
  final (mot, nhieu) = _soNhieu[vi] ?? (vi, vi);
  return '$n ${n == 1 ? mot : nhieu}';
}

const _soNhieu = {
  'ảnh': ('photo', 'photos'),
  'bài': ('entry', 'entries'),
  'ngày': ('day', 'days'),
};

const _en = {
  // Chung
  'Lưu': 'Save',
  'Hủy': 'Cancel',
  'Xóa': 'Delete',
  'Sửa': 'Edit',
  'Thêm': 'Add',
  'Đồng ý': 'OK',
  'Chia sẻ': 'Share',
  'Có lỗi: {}': 'Something went wrong: {}',
  'Không được để trống': 'Required',
  'Không mở được dữ liệu: {}': "Couldn't open data: {}",

  // Trạng thái, danh mục, nhóm (khóa lưu trong DB là tiếng Việt)
  'Đang đi': 'Ongoing',
  'Sắp tới': 'Upcoming',
  'Đã xong': 'Completed',
  'Còn {} ngày': '{} days to go',
  'Ngày {}/{}': 'Day {}/{}',
  'Ngày {} · {}': 'Day {} · {}',
  'Khác': 'Other',

  // Tài khoản, đăng nhập
  'Không có mạng, thử lại sau': 'No connection, try again later',
  'Thử sai quá nhiều lần, đợi một lát rồi thử lại':
      'Too many attempts, wait a moment and try again',
  'Tài khoản đã bị khóa': 'This account has been disabled',
  'Cần đăng nhập lại để làm việc này': 'Please sign in again to do this',
  'Tài khoản xác nhận không khớp': "The confirming account doesn't match",
  'Cách đăng nhập này chưa được bật trên máy chủ Pinmo':
      'This sign-in method is not enabled on the Pinmo server',
  'Lỗi tài khoản ({})': 'Account error ({})',
  'Đã hủy đăng nhập Google': 'Google sign-in cancelled',
  'Không đăng nhập Google được ({})': "Couldn't sign in with Google ({})",
  'Nhật ký du lịch': 'Travel journal',
  'Hãy đăng xuất rồi đăng nhập lại bằng Google trước khi xóa':
      'Please sign out and sign in with Google before deleting',
  'Tiếp tục với Google': 'Continue with Google',
  'Tài khoản': 'Account',
  'Tài khoản trên máy này': 'Account on this device',
  'Đăng xuất': 'Sign out',
  'Đăng xuất? Dữ liệu vẫn được giữ trên máy và trên mây.':
      'Sign out? Your data stays on this device and in the cloud.',
  'Xóa tài khoản': 'Delete account',
  'Mọi chuyến đi, nhật ký và ảnh trên máy này và trên mây sẽ bị xóa. Không hoàn tác được.': 'All trips, journal entries and photos on this device and in the cloud will be deleted. This cannot be undone.',
  'Bạn sẽ cần chọn lại tài khoản Google để xác nhận.':
      "You'll need to choose your Google account again to confirm.",

  // Danh sách chuyến
  'Chuyến đi': 'Trips',
  'Thêm chuyến': 'Add trip',
  'Chưa có chuyến đi nào.\nBấm "Thêm chuyến" để bắt đầu.':
      'No trips yet.\nTap "Add trip" to get started.',
  'Xóa chuyến "{}"? Không hoàn tác được.':
      'Delete trip "{}"? This cannot be undone.',
  'Tùy chọn': 'Options',

  // Form chuyến
  'Chọn ngày đi và ngày về': 'Choose start and end dates',
  'Thêm chuyến đi': 'New trip',
  'Sửa chuyến đi': 'Edit trip',
  'Chọn ảnh bìa': 'Choose cover photo',
  'Bỏ ảnh bìa': 'Remove cover photo',
  'Tên chuyến đi': 'Trip name',
  'Ví dụ: Đà Lạt cuối năm': 'e.g. Year-end in Da Lat',
  'Nơi đến': 'Destination',
  'Hãy chọn ngày đi và ngày về': 'Please choose start and end dates',
  'Lưu chuyến đi': 'Save trip',

  // Chụp nhanh
  'Máy không có camera.': 'This device has no camera.',
  'Pinmo chưa được dùng camera.\nVào Cài đặt > Ứng dụng > Pinmo > Quyền để cho phép.': "Pinmo can't use the camera yet.\nGo to Settings > Apps > Pinmo > Permissions to allow it.",
  'Không mở được camera: {}': "Couldn't open the camera: {}",
  'Không mở được camera.': "Couldn't open the camera.",
  'Đã lưu vào {}': 'Saved to {}',
  'Tạo chuyến đi đầu tiên': 'Create your first trip',
  'Chụp': 'Capture',
  'Đèn flash': 'Flash',
  'Đổi camera': 'Switch camera',
  'Zoom {}': 'Zoom {}',
  'Ghi chú': 'Caption',
  'Đang nghĩ gì?': "What's on your mind?",
  'Ở đâu?': 'Where?',
  'Chụp lại': 'Retake',
  'Lịch sử': 'History',
  'Lịch sử · {}': 'History · {}',
  'Chưa có ảnh nào trong chuyến này.\nBấm nút tròn để chụp tấm đầu tiên.': 'No photos in this trip yet.\nTap the round button to take the first one.',
  'Ảnh lúc {}': 'Photo at {}',

  // Chi tiết chuyến
  'Chụp nhanh': 'Quick snap',
  'Viết nhật ký': 'Write journal',
  'Nhật ký': 'Journal',
  'Sửa chuyến': 'Edit trip',
  'Xóa ảnh này? Không hoàn tác được.':
      'Delete this photo? This cannot be undone.',
  'Xóa ảnh': 'Delete photo',
  'Lưu về máy': 'Save to device',
  'Đã lưu vào máy': 'Saved to device',
  'Không lưu được ảnh': "Couldn't save the photo",
  'Đã viết nhật ký · Xem': 'Journal written · View',

  // Nhật ký
  'Sửa nhật ký': 'Edit journal',
  'Bỏ ảnh {}': 'Remove photo {}',
  'Thêm ảnh\n{}/{}': 'Add photo\n{}/{}',
  'Tiêu đề': 'Title',
  'Địa điểm': 'Place',
  'Tâm trạng': 'Mood',
  'Thời tiết': 'Weather',
  'Nội dung': 'Content',
  'Hôm nay thế nào?': 'How was today?',
  'Lưu nhật ký': 'Save entry',
  'Xóa bài "{}" cùng ảnh trong bài? Không hoàn tác được.':
      'Delete "{}" and its photos? This cannot be undone.',
  'Sửa bài': 'Edit entry',
  'Xóa bài': 'Delete entry',
  'Chưa có kỷ niệm nào.\nBấm + để chụp ảnh hoặc viết nhật ký.':
      'No memories yet.\nTap + to take a photo or write a journal entry.',
  'Ảnh chụp nhanh': 'Quick snap',
};
