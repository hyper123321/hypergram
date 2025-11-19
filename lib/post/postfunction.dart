import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart'; // Để tải ảnh
import 'package:permission_handler/permission_handler.dart'; // Để xin quyền
import 'package:path_provider/path_provider.dart'; // Để lấy thư mục tạm
import 'dart:io'; // Để dùng File
import 'package:gal/gal.dart'; // Sửa: Dùng thư viện mới
import '../services/utils/toastutil.dart'; // Sửa đường dẫn

class PostFunctions {

  // 1. Xóa bài viết
  static void deletePost(BuildContext context, String postId, {Function? onAfterDelete}) {
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Xóa bài viết?"),
        content: Text("Bạn có chắc chắn muốn xóa bài viết này không?"),
        actions: [
          TextButton(child: Text("Hủy"), onPressed: () => Navigator.pop(ctx)),
          TextButton(
            child: Text("Xóa", style: TextStyle(color: Colors.redAccent)),
            onPressed: () async {
              try {
                await FirebaseFirestore.instance.collection('posts').doc(postId).delete();
                Navigator.pop(ctx);
                ToastUtil.showToast("Đã xóa bài viết.");

                if (onAfterDelete != null) {
                  onAfterDelete();
                }
              } catch (e) {
                ToastUtil.showErrorToast("Lỗi khi xóa: $e");
              }
            },
          ),
        ],
      ),
    );
  }

  // 2. Sao chép văn bản
  static void copyText(BuildContext context, String content) {
    Navigator.pop(context);
    if (content.isEmpty) {
      // SỬA LỖI: Dùng showToast
      ToastUtil.showToast("Không có văn bản để sao chép.");
      return;
    }
    Clipboard.setData(ClipboardData(text: content));
    ToastUtil.showToast("Đã sao chép văn bản.");
  }

  // 3. Tải ảnh
  static Future<void> downloadImage(BuildContext context, List<dynamic> imageUrls) async {
    Navigator.pop(context);
    if (imageUrls.isEmpty) {
      // SỬA LỖI: Dùng showToast
      ToastUtil.showToast("Không có ảnh để tải.");
      return;
    }

    var photoStatus = await Permission.photos.request();
    var storageStatus = await Permission.storage.request();

    if (!photoStatus.isGranted && !storageStatus.isGranted) {
      ToastUtil.showErrorToast("Cần cấp quyền truy cập ảnh để lưu.");
      return;
    }

    ToastUtil.showToast("Đang tải ${imageUrls.length} ảnh...");

    try {
      final Dio dio = Dio();
      final tempDir = await getTemporaryDirectory();
      int successCount = 0;

      for (var url in imageUrls) {
        if (url is String && url.isNotEmpty) {
          String fileName = url.split('/').last.split('?').first;
          if (!fileName.contains('.')) {
            fileName = "${fileName}.jpg";
          }

          String savePath = "${tempDir.path}/$fileName";

          await dio.download(url, savePath);

          // SỬA LỖI: Gal.putImage trả về Future<void> (không phải bool)
          // Nó sẽ ném lỗi (throw error) nếu thất bại.
          // Sửa: Bỏ 'name' và dùng 'album' (tham số đúng của 'gal')
          await Gal.putImage(savePath, album: null);
          successCount++; // Nếu không ném lỗi, tính là thành công
        }
      }
      ToastUtil.showToast("Đã lưu thành công $successCount/${imageUrls.length} ảnh.");
    } catch (e) {
      print("Lỗi tải ảnh: $e");
      ToastUtil.showErrorToast("Lỗi khi đang tải ảnh.");
    }
  }


  // 4. Chỉnh sửa
  static void editPost(BuildContext context) {
    Navigator.pop(context);
    ToastUtil.showToast("Chức năng chỉnh sửa đang được phát triển.");
  }

  // 5. Lưu bài viết
  static Future<void> savePost(BuildContext context, String postId) async {
    Navigator.pop(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ToastUtil.showErrorToast("Bạn cần đăng nhập để lưu bài viết.");
      return;
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

    try {
      final doc = await userRef.get();
      final data = doc.data() as Map<String, dynamic>?;
      final List<dynamic> savedPosts = data?['savedPosts'] ?? [];

      if (savedPosts.contains(postId)) {
        await userRef.update({'savedPosts': FieldValue.arrayRemove([postId])});
        ToastUtil.showToast("Đã bỏ lưu bài viết.");
      } else {
        await userRef.update({'savedPosts': FieldValue.arrayUnion([postId])});
        ToastUtil.showToast("Đã lưu bài viết.");
      }
    } catch (e) {
      ToastUtil.showErrorToast("Lỗi khi lưu bài viết: $e");
    }
  }

  // 6. Đổi trạng thái
  static void changeStatus(BuildContext context) {
    Navigator.pop(context);
    ToastUtil.showToast("Chức năng đổi trạng thái đang được phát triển.");
  }
}