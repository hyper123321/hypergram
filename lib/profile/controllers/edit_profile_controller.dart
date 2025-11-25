// user/controllers/edit_profile_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:hypergram/services/api/api.dart';
import 'package:hypergram/services/utils/toastutil.dart';
import 'package:hypergram/services/utils/imagecompressor.dart';
import 'package:hypergram/services/localization/stringextensions.dart';

import '../models/edit_profile_model.dart'; // Import model

class EditProfileController with ChangeNotifier {
  bool _isLoadingData = true;
  bool _isSaving = false;
  bool _isCompressing = false;
  EditProfileModel _profile = EditProfileModel();

  final nameController = TextEditingController(); // Tên này giờ là username
  final bioController = TextEditingController();
  final addressController = TextEditingController();

  final String _cloudinaryCloudName = "dhldfvbe6";
  final String _cloudinaryUploadPreset = "avatar";

  bool get isLoadingData => _isLoadingData;
  bool get isSaving => _isSaving;
  bool get isCompressing => _isCompressing;
  EditProfileModel get profile => _profile;

  Future<void> loadUserProfile(BuildContext context) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      if (context.mounted) ToastUtil.showErrorToast('errorUserNotFound_edit'.tr(context));
      _isLoadingData = false;
      notifyListeners();
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (doc.exists && doc.data() != null) {
        _profile = EditProfileModel.fromMap(doc.data()!);

        nameController.text = _profile.username ?? ''; // <--- SỬA
        bioController.text = _profile.bio ?? '';
        addressController.text = _profile.address ?? '';
      }
    } catch (error) {
      print("Lỗi khi tải profile: $error");
      if (context.mounted) {
        ToastUtil.showErrorToast('errorLoadingData'.tr(context, {'e': error.toString()}));
      }
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  Future<void> pickAvatar() async {
    // ... (Logic pickAvatar giữ nguyên, chỉ gọi notifyListeners) ...
    if (_isSaving || _isCompressing) return;
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      _isCompressing = true; notifyListeners();
      ToastUtil.showToast("Đang xử lý ảnh...");
      File originalFile = File(pickedFile.path);
      File? compressedFile = await ImageCompressor.compressImage(originalFile);
      if (compressedFile != null) { _profile.pickedAvatar = compressedFile; }
      else { ToastUtil.showErrorToast("Lỗi nén ảnh."); }
      _isCompressing = false; notifyListeners();
    }
  }

  Future<void> selectBirthDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _profile.birthDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _profile.birthDate) {
      _profile.birthDate = picked;
      notifyListeners();
    }
  }

  void setGender(String? gender) {
    _profile.gender = gender;
    notifyListeners();
  }

  void setPrivateAccount(bool value) {
    _profile.isPrivateAccount = value;
    notifyListeners();
  }

  Future<void> saveProfile(BuildContext context) async {
    FocusScope.of(context).unfocus();
    _isSaving = true;
    notifyListeners();

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    String? newAvatarUrl;

    try {
      if (_profile.pickedAvatar != null) {
        newAvatarUrl = await CloudinaryApi.uploadImage(
            imageFile: _profile.pickedAvatar!,
            cloudName: _cloudinaryCloudName,
            uploadPreset: _cloudinaryUploadPreset
        );
        if (newAvatarUrl == null) throw Exception("Không thể tải ảnh.");
      }

      _profile.username = nameController.text; // <--- SỬA
      _profile.bio = bioController.text;
      _profile.address = addressController.text;

      Map<String, dynamic> updatedData = _profile.toUpdateMap();
      if (newAvatarUrl != null) {
        updatedData['avatarUrl'] = newAvatarUrl;
      }

      await FirebaseFirestore.instance.collection('users').doc(userId).update(updatedData);

      if(context.mounted) {
        ToastUtil.showToast('profileUpdateSuccess'.tr(context));
        Navigator.pop(context);
      }
    } catch (e) {
      print("Lỗi khi cập nhật: $e");
      if(context.mounted) ToastUtil.showErrorToast('errorUpdatingProfile'.tr(context, {'e': e.toString()}));
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    addressController.dispose();
    super.dispose();
  }
}