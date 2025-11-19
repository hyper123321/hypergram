// edit_profile_model.dart
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileModel {
  String? displayName;
  String? bio;
  String? address;
  DateTime? birthDate;
  String? gender;
  String? avatarUrl;
  bool isPrivateAccount;
  File? pickedAvatar; // Ảnh mới được chọn từ máy

  EditProfileModel({
    this.displayName,
    this.bio,
    this.address,
    this.birthDate,
    this.gender,
    this.avatarUrl,
    this.isPrivateAccount = false,
    this.pickedAvatar,
  });

  // Khởi tạo từ Firestore Data
  factory EditProfileModel.fromMap(Map<String, dynamic> data) {
    return EditProfileModel(
      displayName: data['displayName'],
      bio: data['bio'],
      address: data['address'],
      birthDate: (data['birthDate'] as Timestamp?)?.toDate(),
      gender: data['gender'],
      avatarUrl: data['avatarUrl'],
      isPrivateAccount: data['accountType'] == 'private',
    );
  }

  // Chuyển thành Map để update lên Firestore
  Map<String, dynamic> toUpdateMap() {
    return {
      'displayName': displayName?.trim(),
      'bio': bio?.trim(),
      'address': address?.trim(),
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'gender': gender,
      'accountType': isPrivateAccount ? 'private' : 'public',
      // avatarUrl sẽ được thêm vào riêng sau khi upload xong
    };
  }
}