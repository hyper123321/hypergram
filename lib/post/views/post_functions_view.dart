// post_functions_view.dart
import 'package:flutter/material.dart';

// Để tương thích ngược với code cũ của bạn, ta giữ tên class là PostFunctions
// Nhưng thực tế nó chỉ chứa logic hiển thị Dialog.
// Các file khác gọi 'PostFunctions.deletePost' sẽ cần đổi thành 'PostFunctionsController.handleDelete'
// HOẶC ta làm wrapper ở đây.

// TỐT NHẤT: Đổi tên class này thành PostFunctionsView để rõ ràng
class PostFunctions {

  // Hiển thị Dialog xác nhận xóa
  static void showDeleteConfirmationDialog(BuildContext context, {required VoidCallback onConfirm}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xóa bài viết?"),
        content: const Text("Bạn có chắc chắn muốn xóa bài viết này không?"),
        actions: [
          TextButton(
              child: const Text("Hủy"),
              onPressed: () => Navigator.pop(ctx)
          ),
          TextButton(
            onPressed: onConfirm, // Gọi callback từ Controller
            child: const Text("Xóa", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}