import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

// Class helper để quản lý toast thống nhất (kiểu hệ thống)
class ToastUtil {

  // Toast mặc định (cho thành công, thông tin)
  static void showToast(String msg) {
    Fluttertoast.showToast(
        msg: msg,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        // Bỏ backgroundColor và textColor để dùng mặc định của hệ thống
        fontSize: 16.0
    );
  }

  // Toast lỗi (thời gian hiển thị dài hơn)
  static void showErrorToast(String msg) {
    Fluttertoast.showToast(
        msg: msg,
        toastLength: Toast.LENGTH_LONG, // Hiện lâu hơn cho lỗi
        gravity: ToastGravity.BOTTOM,
        // Bỏ backgroundColor và textColor
        fontSize: 16.0
    );
  }
}