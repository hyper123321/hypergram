// create_post_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'package:hypergram/services/api/api.dart'; // Cloudinary API
import 'package:hypergram/services/utils/imagecompressor.dart';
import 'package:hypergram/services/utils/toastutil.dart';
import 'package:hypergram/services/localization/stringextensions.dart';

// Import các trang con
import '/post/views/select_follow_view.dart';
import '/post/views/add_location_view.dart';
import '/post/views/tag_friends_view.dart';

import '/post/models/create_post_model.dart';

class CreatePostController with ChangeNotifier {
  // 1. STATE & CONTROLLERS
  final CreatePostModel _model = CreatePostModel();
  final textController = TextEditingController();

  // Cloudinary Config
  final String _cloudinaryCloudName = "dhldfvbe6";
  final String _cloudinaryUploadPreset = "images";

  // Getters
  CreatePostModel get model => _model;

  CreatePostController() {
    textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    _model.charCount = textController.text.length;
    notifyListeners();
  }

  // 2. LOGIC XỬ LÝ ẢNH
  Future<void> pickImages() async {
    if (_model.isPosting || _model.isCompressing) return;

    final ImagePicker picker = ImagePicker();
    final List<XFile> pickedFiles = await picker.pickMultiImage();

    if (pickedFiles.isNotEmpty) {
      _model.isCompressing = true;
      notifyListeners();

      ToastUtil.showToast("Đang xử lý ${pickedFiles.length} ảnh...");

      for (XFile xfile in pickedFiles) {
        File originalFile = File(xfile.path);
        File? compressedFile = await ImageCompressor.compressImage(originalFile);

        if (compressedFile != null) {
          _model.selectedImages.add(compressedFile);
        } else {
          print("Bỏ qua file lỗi: ${xfile.name}");
          ToastUtil.showErrorToast("Lỗi nén 1 ảnh.");
        }
      }

      _model.isCompressing = false;
      notifyListeners();
    }
  }

  void removeImage(int index) {
    if (!_model.isPosting && !_model.isCompressing) {
      _model.selectedImages.removeAt(index);
      notifyListeners();
    }
  }

  // 3. LOGIC QUYỀN RIÊNG TƯ
  void setPrivacy(String privacy) {
    _model.selectedPrivacy = privacy;
    if (privacy != 'followers') {
      _model.enableSelectedFollowers = false;
      _model.enableExcludedFollowers = false;
    }
    notifyListeners();
  }

  void toggleSelectedFollowers(bool value) {
    _model.enableSelectedFollowers = value;
    if (value) {
      _model.enableExcludedFollowers = false;
    } else {
      _model.selectedFollowers.clear();
    }
    notifyListeners();
  }

  void toggleExcludedFollowers(bool value) {
    _model.enableExcludedFollowers = value;
    if (value) {
      _model.enableSelectedFollowers = false;
    } else {
      _model.excludedFollowers.clear();
    }
    notifyListeners();
  }

  // 4. LOGIC ĐIỀU HƯỚNG & CHỌN DỮ LIỆU PHỤ
  Future<void> openFollowerSelectionPage(BuildContext context, String type) async {
    final currentList = (type == 'selected') ? _model.selectedFollowers : _model.excludedFollowers;

    final List<String>? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectFollowersPage(
          selectionType: type,
          initiallySelectedIds: currentList,
        ),
        fullscreenDialog: true,
      ),
    );

    if (result != null) {
      if (type == 'selected') {
        _model.selectedFollowers = result;
      } else {
        _model.excludedFollowers = result;
      }
      notifyListeners();
    }
  }

  Future<void> openLocationPicker(BuildContext context) async {
    if (_model.isPosting || _model.isCompressing) return;

    final String? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddLocationPage(),
        fullscreenDialog: true,
      ),
    );
    if (result != null) {
      _model.selectedLocation = result;
      notifyListeners();
    }
  }

  void clearLocation() {
    _model.selectedLocation = null;
    notifyListeners();
  }

  Future<void> openTagFriends(BuildContext context) async {
    if (_model.isPosting || _model.isCompressing) return;

    final Map<String, String>? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TagFriendsPage(
          initiallySelectedIds: _model.taggedFriends.keys.toList(),
        ),
        fullscreenDialog: true,
      ),
    );
    if (result != null) {
      _model.taggedFriends = result;
      notifyListeners();
    }
  }

  void clearTaggedFriends() {
    _model.taggedFriends.clear();
    notifyListeners();
  }

  // 5. LOGIC EMOJI
  void insertEmoji(String emoji) {
    final text = textController.text;
    final selection = textController.selection;

    // Nếu không có selection hợp lệ, thêm vào cuối
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;

    final newText = text.replaceRange(start, end, emoji);
    textController.text = newText;
    textController.selection = TextSelection.fromPosition(
      TextPosition(offset: start + emoji.length),
    );
    // _onTextChanged sẽ tự gọi notifyListeners
  }

  // 6. LOGIC GỬI BÀI (SUBMIT)
  Future<void> submitPost(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ToastUtil.showErrorToast('loginRequiredToPost'.tr(context));
      return;
    }

    final content = textController.text.trim();
    if (content.isEmpty && _model.selectedImages.isEmpty) {
      ToastUtil.showErrorToast('pleaseEnterPostContent'.tr(context));
      return;
    }

    FocusScope.of(context).unfocus();
    _model.isPosting = true;
    notifyListeners();

    try {
      // 1. Upload Ảnh
      List<String> imageUrls = [];
      if (_model.selectedImages.isNotEmpty) {
        for (File imageFile in _model.selectedImages) {
          String? imageUrl = await CloudinaryApi.uploadImage(
              imageFile: imageFile,
              cloudName: _cloudinaryCloudName,
              uploadPreset: _cloudinaryUploadPreset
          );

          if (imageUrl != null) {
            imageUrls.add(imageUrl);
          } else {
            throw Exception('errorUploadingImage'.tr(context));
          }
        }
      }

      // 2. Lấy thông tin User (nếu chưa có username)
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      String username = user.email?.split('@')[0] ?? 'anonymousUser'.tr(context);
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data() as Map<String, dynamic>;
        username = userData['displayName'] ?? username;
      }

      // 3. Tạo Post Data
      Map<String, dynamic> postData = {
        'content': content,
        'likes': [],
        'createdAt': FieldValue.serverTimestamp(),
        'userId': user.uid,
        'username': username,
        'commentCount': 0,
        'privacy': _model.selectedPrivacy,
        'imageUrls': imageUrls,
        'location': _model.selectedLocation,
        'taggedUserIds': _model.taggedFriends.keys.toList(),
      };

      // Thêm logic followers privacy
      if (_model.selectedPrivacy == 'followers') {
        if (_model.enableSelectedFollowers && _model.selectedFollowers.isNotEmpty) {
          postData['selectedFollowers'] = _model.selectedFollowers;
        }
        if (_model.enableExcludedFollowers && _model.excludedFollowers.isNotEmpty) {
          postData['excludedFollowers'] = _model.excludedFollowers;
        }
      }

      // 4. Lưu Firestore
      await FirebaseFirestore.instance.collection('posts').add(postData);

      if (context.mounted) {
        ToastUtil.showToast('postSuccessTitle'.tr(context));
        await Future.delayed(const Duration(milliseconds: 500));
        if (context.mounted) Navigator.pop(context);
      }

    } catch (e) {
      print("Lỗi khi đăng bài: $e");
      if (context.mounted) {
        ToastUtil.showErrorToast('postFailed'.tr(context, {'e': e.toString()}));
      }
    } finally {
      _model.isPosting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }
}