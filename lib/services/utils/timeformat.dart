import 'package:intl/intl.dart';

class TimeFormatter {
  static String formatTimestamp(DateTime timestamp, {String? locale}) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    // 1. Dưới 1 tuần (7 ngày)
    if (difference.inDays < 7) {
      if (difference.inSeconds < 60) {
        // Xử lý 0 giây
        return difference.inSeconds < 1 ? "vừa xong" : "${difference.inSeconds} giây trước";
      } else if (difference.inMinutes < 60) {
        return "${difference.inMinutes} phút trước";
      } else if (difference.inHours < 24) {
        return "${difference.inHours} giờ trước";
      } else {
        // Hiển thị "X ngày Y giờ trước"
        int days = difference.inDays;
        int hours = difference.inHours % 24;
        if (hours == 0) {
          return "$days ngày trước";
        }
        return "$days ngày $hours giờ trước";
      }
    }
    // 2. Từ 1 tuần trở lên
    else {
      // Hiển thị ngày giờ cụ thể
      return DateFormat('dd/MM/yyyy HH:mm', locale).format(timestamp);
    }
  }
}