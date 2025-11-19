// edit_profile_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import 'package:hypergram/services/localization/stringextensions.dart';
import 'package:hypergram/services/api/api.dart'; // Để dùng CloudinaryApi.getThumbnail

import '/profile/controllers/edit_profile_controller.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EditProfileController(),
      child: const _EditProfileView(),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView({Key? key}) : super(key: key);

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  @override
  void initState() {
    super.initState();
    // Gọi loadUserProfile khi view khởi tạo
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EditProfileController>().loadUserProfile(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe thay đổi từ Controller
    final controller = context.watch<EditProfileController>();
    final controllerRead = context.read<EditProfileController>();
    final profile = controller.profile;

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;

    // Logic hiển thị ảnh đại diện
    ImageProvider? avatarImage;
    if (profile.pickedAvatar != null) {
      avatarImage = FileImage(profile.pickedAvatar!);
    } else if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty) {
      avatarImage = CachedNetworkImageProvider(
          CloudinaryApi.getThumbnail(profile.avatarUrl!, width: 240, height: 240)
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('editProfile'.tr(context), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: controller.isSaving || controller.isCompressing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70))
                : const Icon(Icons.check),
            // Disable nút khi đang load/save/nén
            onPressed: (controller.isLoadingData || controller.isSaving || controller.isCompressing)
                ? null
                : () => controllerRead.saveProfile(context),
            tooltip: 'saveChanges'.tr(context),
          )
        ],
      ),
      body: controller.isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // --- PHẦN AVATAR ---
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: colorScheme.primaryContainer,
                  backgroundImage: avatarImage,
                  child: (avatarImage == null && !controller.isSaving && !controller.isCompressing)
                      ? Icon(Icons.person, size: 60, color: colorScheme.onPrimaryContainer)
                      : (controller.isSaving || controller.isCompressing)
                      ? CircularProgressIndicator(color: colorScheme.primary)
                      : null,
                ),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey.shade300,
                  child: IconButton(
                    icon: const Icon(Icons.camera_alt, size: 20, color: Colors.black87),
                    onPressed: (controller.isSaving || controller.isCompressing)
                        ? null
                        : controllerRead.pickAvatar,
                    tooltip: 'changeAvatar'.tr(context),
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 32),

          // --- FORM NHẬP LIỆU ---

          // Tên hiển thị
          TextFormField(
            controller: controller.nameController,
            enabled: !controller.isSaving,
            decoration: InputDecoration(
              labelText: 'displayName'.tr(context),
              prefixIcon: const Icon(Icons.person_outline),
              filled: true, fillColor: itemBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          // Tiểu sử
          TextFormField(
            controller: controller.bioController,
            enabled: !controller.isSaving,
            decoration: InputDecoration(
              labelText: 'bio'.tr(context),
              prefixIcon: const Icon(Icons.info_outline),
              filled: true, fillColor: itemBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 16),

          // Địa chỉ
          TextFormField(
            controller: controller.addressController,
            enabled: !controller.isSaving,
            decoration: InputDecoration(
              labelText: 'address'.tr(context),
              prefixIcon: const Icon(Icons.location_on_outlined),
              filled: true, fillColor: itemBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          // Ngày sinh
          TextFormField(
            key: ValueKey(profile.birthDate?.millisecondsSinceEpoch),
            initialValue: profile.birthDate != null ? DateFormat('dd/MM/yyyy').format(profile.birthDate!) : null,
            readOnly: true,
            onTap: controller.isSaving ? null : () => controllerRead.selectBirthDate(context),
            decoration: InputDecoration(
              labelText: 'birthDate'.tr(context),
              hintText: 'tapToSelectDate'.tr(context),
              prefixIcon: const Icon(Icons.cake_outlined),
              filled: true, fillColor: itemBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          // Giới tính (Dropdown)
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'gender'.tr(context),
              prefixIcon: const Icon(Icons.wc_outlined),
              filled: true, fillColor: itemBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            ),
            value: profile.gender,
            items: [
              DropdownMenuItem(value: null, child: Text('notSelected'.tr(context))),
              DropdownMenuItem(value: 'Nam', child: Text('male'.tr(context))),
              DropdownMenuItem(value: 'Nữ', child: Text('female'.tr(context))),
              DropdownMenuItem(value: 'Khác', child: Text('other'.tr(context))),
            ],
            onChanged: controller.isSaving ? null : (value) => controllerRead.setGender(value),
          ),
          const SizedBox(height: 16),

          // Switch Tài khoản riêng tư
          Container(
            decoration: BoxDecoration(
              color: itemBackgroundColor,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: SwitchListTile(
              title: Text(
                'privateAccount'.tr(context),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              secondary: Icon(
                profile.isPrivateAccount ? Icons.lock_outline : Icons.public,
                color: colorScheme.primary,
              ),
              value: profile.isPrivateAccount,
              onChanged: controller.isSaving ? null : (bool value) => controllerRead.setPrivateAccount(value),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}