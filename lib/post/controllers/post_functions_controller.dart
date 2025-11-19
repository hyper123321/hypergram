// post_functions_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';

import '/services/utils/toastutil.dart';
import '/post/models/post_functions_model.dart';
import '/post/views/post_functions_view.dart'; // Import View để gọi Dialog

class PostFunctionsController {

  // 1. LOGIC XÓA BÀI VIẾT
  static void handleDelete(BuildContext context, String postId, {Function? onAfterDelete}) {
    // Đóng BottomSheet trước
    Navigator.pop(context);

    // Gọi View để hiện Dialog xác nhận
    PostFunctions.showDeleteConfirmationDialog(
        context,
        onConfirm: () async {
          try {
            await FirebaseFirestore.instance.collection('posts').doc(postId).delete();
            if (context.mounted) Navigator.pop(context); // Đóng Dialog

            ToastUtil.showToast(PostFunctionsModel.msgDeleteSuccess);

            if (onAfterDelete != null) {
              onAfterDelete();
            }
          } catch (e) {
            ToastUtil.showErrorToast("Lỗi khi xóa: $e");
          }
        }
    );
  }

  // 2. LOGIC SAO CHÉP
  static void copyText(BuildContext context, String content) {
    Navigator.pop(context); // Đóng BottomSheet
    if (content.isEmpty) {
      ToastUtil.showToast(PostFunctionsModel.msgNoContent);
      return;
    }
    Clipboard.setData(ClipboardData(text: content));
    ToastUtil.showToast(PostFunctionsModel.msgCopySuccess);
  }

  // 3. LOGIC TẢI ẢNH
  static Future<void> downloadImage(BuildContext context, List<dynamic> imageUrls) async {
    Navigator.pop(context); // Đóng BottomSheet

    if (imageUrls.isEmpty) {
      ToastUtil.showToast(PostFunctionsModel.msgNoImage);
      return;
    }

    // Check quyền
    var photoStatus = await Permission.photos.request();
    // Android 13+ dùng photos, dưới dùng storage
    var storageStatus = await Permission.storage.request();

    // Logic check quyền cơ bản (có thể cần tinh chỉnh tùy version Android)
    if (!photoStatus.isGranted && !storageStatus.isGranted) {
      // Thử check manageExternalStorage cho Android mới nếu cần
      var manageStatus = await Permission.manageExternalStorage.status;
      if (!manageStatus.isGranted) {
        ToastUtil.showErrorToast(PostFunctionsModel.msgPermissionDenied);
        return;
      }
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
            fileName = "$fileName.jpg";
          }

          String savePath = "${tempDir.path}/$fileName";

          // Tải về thư mục tạm
          await dio.download(url, savePath);

          // Lưu vào thư viện ảnh
          await Gal.putImage(savePath, album: null);
          successCount++;
        }
      }
      ToastUtil.showToast("Đã lưu thành công $successCount/${imageUrls.length} ảnh.");
    } catch (e) {
      print("Lỗi tải ảnh: $e");
      ToastUtil.showErrorToast("Lỗi khi đang tải ảnh.");
    }
  }

  // 4. LOGIC LƯU BÀI VIẾT (BOOKMARK)
  static Future<void> savePost(BuildContext context, String postId) async {
    Navigator.pop(context); // Đóng BottomSheet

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
        ToastUtil.showToast(PostFunctionsModel.msgUnsaveSuccess);
      } else {
        await userRef.update({'savedPosts': FieldValue.arrayUnion([postId])});
        ToastUtil.showToast(PostFunctionsModel.msgSaveSuccess);
      }
    } catch (e) {
      ToastUtil.showErrorToast("Lỗi khi lưu bài viết: $e");
    }
  }

  // 5. CÁC TÍNH NĂNG CHƯA PHÁT TRIỂN
  static void editPost(BuildContext context) {
    Navigator.pop(context);
    ToastUtil.showToast("Chức năng chỉnh sửa đang được phát triển.");
  }

  static void changeStatus(BuildContext context) {
    Navigator.pop(context);
    ToastUtil.showToast("Chức năng đổi trạng thái đang được phát triển.");
  }
}