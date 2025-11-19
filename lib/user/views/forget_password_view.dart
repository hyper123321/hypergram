// forget_password_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/stringextensions.dart';
import '/user/controllers/forget_password_controller.dart'; // Import controller

class ForgetPasswd extends StatelessWidget {
  const ForgetPasswd({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ForgetPasswordController(),
      child: const _ForgetPasswordView(),
    );
  }
}

class _ForgetPasswordView extends StatelessWidget {
  const _ForgetPasswordView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Lấy controller
    final controller = context.watch<ForgetPasswordController>();
    final controllerRead = context.read<ForgetPasswordController>();

    // --- Biến UI ---
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;
    final logoTopPadding = screenHeight * 0.10;
    final appBarHeight = AppBar().preferredSize.height;

    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'forgotPassword'.tr(context),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          SizedBox(height: logoTopPadding - appBarHeight),
          // Logo
          Center(
            child: Image.asset(
              logoAssetPath,
              height: 100,
              errorBuilder: (context, error, stackTrace) {
                // Xử lý lỗi ảnh (tùy chọn)
                return const SizedBox(height: 100);
              },
            ),
          ),
          const SizedBox(height: 50),

          // Dòng chữ hướng dẫn
          Text(
            'forgotPasswordInstructions'.tr(context),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 32),

          // Ô nhập Email
          TextFormField(
            controller: controller.emailController,
            enabled: !controller.isSending,
            decoration: InputDecoration(
              labelText: 'email'.tr(context),
              prefixIcon: const Icon(Icons.email_outlined),
              filled: true,
              fillColor: itemBackgroundColor,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
              focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) =>
            controller.isSending ? null : controllerRead.sendResetEmail(context),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'pleaseEnterEmail'.tr(context);
              }
              if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                return 'errorInvalidEmail'.tr(context);
              }
              return null;
            },
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 32),

          // Nút Gửi yêu cầu
          ElevatedButton(
            onPressed: controller.isSending
                ? null
                : () => controllerRead.sendResetEmail(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            child: controller.isSending
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text('sendRequest'.tr(context)),
          ),
        ],
      ),
    );
  }
}