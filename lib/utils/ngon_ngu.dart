import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ngôn ngữ giao diện: 'vi' (mặc định) hoặc 'en'.
final ngonNgu = ValueNotifier<String>('vi');

const _khoa = 'ngon_ngu';

Future<void> docNgonNgu() async {
  final ma = (await SharedPreferences.getInstance()).getString(_khoa);
  if (ma == 'en' || ma == 'vi') ngonNgu.value = ma!;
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
  'Số tiền không hợp lệ': 'Invalid amount',
  'Không được để trống': 'Required',
  'Không mở được dữ liệu: {}': "Couldn't open data: {}",
  'Yêu thích': 'Favorites',
  'Bỏ yêu thích': 'Remove from favorites',

  // Trạng thái, danh mục, nhóm (khóa lưu trong DB là tiếng Việt)
  'Đang đi': 'Ongoing',
  'Sắp tới': 'Upcoming',
  'Đã xong': 'Completed',
  'Còn {} ngày': '{} days to go',
  'Ngày {}/{}': 'Day {}/{}',
  'Ngày {} · {}': 'Day {} · {}',
  'Ăn uống': 'Food & drink',
  'Di chuyển': 'Transport',
  'Lưu trú': 'Lodging',
  'Vui chơi': 'Activities',
  'Mua sắm': 'Shopping',
  'Khác': 'Other',
  'Giấy tờ': 'Documents',
  'Quần áo': 'Clothes',
  'Vệ sinh': 'Toiletries',
  'Điện tử': 'Electronics',
  'CCCD / hộ chiếu': 'ID card / passport',
  'Vé xe / vé máy bay': 'Bus / plane tickets',
  'Tiền mặt, thẻ': 'Cash, cards',
  'Áo thun': 'T-shirts',
  'Quần dài': 'Trousers',
  'Đồ ngủ': 'Pajamas',
  'Áo khoác': 'Jacket',
  'Dép': 'Sandals',
  'Bàn chải, kem đánh răng': 'Toothbrush, toothpaste',
  'Khăn tắm': 'Towel',
  'Kem chống nắng': 'Sunscreen',
  'Sạc điện thoại': 'Phone charger',
  'Pin dự phòng': 'Power bank',
  'Tai nghe': 'Earphones',
  'Thuốc cá nhân': 'Personal medicine',
  'Ô / áo mưa': 'Umbrella / raincoat',
  'Bình nước': 'Water bottle',

  // Tài khoản, đăng nhập
  'Sai email hoặc mật khẩu': 'Wrong email or password',
  'Email này đã có tài khoản, hãy đăng nhập':
      'This email already has an account, please sign in',
  'Email không hợp lệ': 'Invalid email',
  'Mật khẩu quá yếu, cần ít nhất 6 ký tự':
      'Password too weak, use at least 6 characters',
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
  'Đã gửi email đặt lại mật khẩu tới {}. Xem cả thư mục Spam.':
      'Password reset email sent to {}. Check your Spam folder too.',
  'Đăng nhập': 'Sign in',
  'Đăng ký': 'Sign up',
  'Quên mật khẩu': 'Forgot password',
  'Nhập email đã đăng ký, Pinmo sẽ gửi đường dẫn để bạn đặt mật khẩu mới.': "Enter your account email and Pinmo will send you a link to set a new password.",
  'Mật khẩu': 'Password',
  'Hiện mật khẩu': 'Show password',
  'Ẩn mật khẩu': 'Hide password',
  'Ít nhất 6 ký tự': 'At least 6 characters',
  'Nhập lại mật khẩu': 'Confirm password',
  'Mật khẩu không khớp': "Passwords don't match",
  'Quên mật khẩu?': 'Forgot password?',
  'Tạo tài khoản': 'Create account',
  'Gửi email đặt lại': 'Send reset email',
  'hoặc': 'or',
  'Tiếp tục với Google': 'Continue with Google',
  'Chưa có tài khoản? Đăng ký': "Don't have an account? Sign up",
  'Đã có tài khoản? Đăng nhập': 'Already have an account? Sign in',
  'Quay lại đăng nhập': 'Back to sign in',
  'Tài khoản': 'Account',
  'Tài khoản trên máy này': 'Account on this device',
  'Đăng xuất': 'Sign out',
  'Đăng xuất? Dữ liệu vẫn được giữ trên máy và trên mây.':
      'Sign out? Your data stays on this device and in the cloud.',
  'Xóa tài khoản': 'Delete account',
  'Xóa tài khoản?': 'Delete account?',
  'Mọi chuyến đi, nhật ký và ảnh trên máy này và trên mây sẽ bị xóa. Không hoàn tác được.': 'All trips, journal entries and photos on this device and in the cloud will be deleted. This cannot be undone.',
  'Bạn sẽ cần chọn lại tài khoản Google để xác nhận.':
      "You'll need to choose your Google account again to confirm.",
  'Mật khẩu để xác nhận': 'Password to confirm',

  // Danh sách chuyến
  'Chuyến đi': 'Trips',
  'Tìm kiếm': 'Search',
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
  'Ngân sách (không bắt buộc)': 'Budget (optional)',
  'Lưu chuyến đi': 'Save trip',

  // Chụp nhanh
  'Máy không có camera.': 'This device has no camera.',
  'Pinmo chưa được dùng camera.\nVào Cài đặt > Ứng dụng > Pinmo > Quyền để cho phép.': "Pinmo can't use the camera yet.\nGo to Settings > Apps > Pinmo > Permissions to allow it.",
  'Không mở được camera: {}': "Couldn't open the camera: {}",
  'Không mở được camera.': "Couldn't open the camera.",
  'Chụp vào chuyến': 'Save photos to trip',
  'Tạo chuyến mới': 'New trip',
  'Đã lưu vào {}': 'Saved to {}',
  'Tạo chuyến đi đầu tiên': 'Create your first trip',
  'Chụp': 'Capture',
  'Đèn flash': 'Flash',
  'Đổi camera': 'Switch camera',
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
  'Thêm đồ': 'Add item',
  'Thêm chi tiêu': 'Add expense',
  'Tất cả': 'All',
  'Ảnh': 'Photos',
  'Nhật ký': 'Journal',
  'Lịch trình': 'Itinerary',
  'Hành lý': 'Packing',
  'Sửa chuyến': 'Edit trip',
  'Kỷ niệm': 'Memories',
  'Kế hoạch': 'Plan',
  'Chi tiêu': 'Expenses',
  'Chưa có ảnh nào.\nBấm + rồi chọn "Chụp nhanh".':
      'No photos yet.\nTap + and choose "Quick snap".',
  'Xóa ảnh này? Không hoàn tác được.':
      'Delete this photo? This cannot be undone.',
  'Xóa ảnh': 'Delete photo',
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
  'Chưa có bài nhật ký.\nBấm + rồi chọn "Viết nhật ký".':
      'No journal entries yet.\nTap + and choose "Write journal".',
  'Chưa có kỷ niệm nào.\nBấm + để chụp ảnh hoặc viết nhật ký.':
      'No memories yet.\nTap + to take a photo or write a journal entry.',
  'Ảnh chụp nhanh': 'Quick snap',

  // Kế hoạch
  'Thêm việc': 'Add activity',
  'Sửa việc': 'Edit activity',
  'Việc cần làm': 'Activity',
  'Cả ngày': 'All day',
  'Bỏ giờ': 'Clear time',
  'Xóa việc "{}"?': 'Delete "{}"?',
  'Tên đồ': 'Item name',
  'Chưa có đồ nào.': 'No items yet.',
  'Dùng danh sách gợi ý': 'Use suggested list',
  'Đã soạn {}/{}': 'Packed {}/{}',
  'Tiến độ soạn đồ': 'Packing progress',
  'Xóa "{}" khỏi danh sách?': 'Remove "{}" from the list?',
  'Ngân sách chuyến đi': 'Trip budget',
  'Để trống để bỏ ngân sách': 'Leave empty to remove the budget',
  'Đã chi': 'Spent',
  'Đặt ngân sách': 'Set budget',
  'Đã dùng ngân sách': 'Budget used',
  'Vượt ngân sách {}': 'Over budget by {}',
  'Còn lại {} ({}% đã dùng)': '{} left ({}% used)',
  'Chưa có khoản chi nào.\nBấm + rồi chọn "Thêm chi tiêu".':
      'No expenses yet.\nTap + and choose "Add expense".',
  'Xóa khoản {}?': 'Delete {} expense?',
  '{}\ndanh mục': '{}\ncategories',
  '{}%\nngân sách': '{}%\nof budget',
  'Biểu đồ chi tiêu: {}': 'Spending chart: {}',
  'Sửa chi tiêu': 'Edit expense',
  'Số tiền': 'Amount',
  'Nhập số tiền': 'Enter an amount',
  'Ghi chú (không bắt buộc)': 'Note (optional)',

  // Tìm kiếm
  'Tìm chuyến đi, nhật ký, ảnh…': 'Search trips, journal, photos…',
  'Xóa chữ': 'Clear',
  'Chỉ yêu thích': 'Favorites only',
  'Gõ tên chuyến, nơi đến, tiêu đề hay ghi chú ảnh.\nTìm không cần gõ dấu.': 'Type a trip name, destination, title or photo caption.\nAccents are optional.',
  'Chưa có mục yêu thích.\nBấm ☆ trên ảnh hoặc bài nhật ký để lưu vào đây.':
      'No favorites yet.\nTap ☆ on a photo or journal entry to save it here.',
  'Không tìm thấy "{}".': 'No results for "{}".',
  'Chuyến đi ({})': 'Trips ({})',
  'Nhật ký ({})': 'Journal ({})',
  'Ảnh ({})': 'Photos ({})',
};
