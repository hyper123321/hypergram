// register_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/stringextensions.dart';
import '/user/controllers/register_controller.dart'; // Import controller

// Widget chính cung cấp Controller
class Register extends StatelessWidget {
  const Register({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RegisterController(),
      child: const _RegisterView(),
    );
  }
}

// Widget UI
class _RegisterView extends StatelessWidget {
  const _RegisterView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Lấy controller
    final controller = context.watch<RegisterController>();
    final controllerRead = context.read<RegisterController>();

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
          'register'.tr(context),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        automaticallyImplyLeading: Navigator.canPop(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          SizedBox(height: logoTopPadding - appBarHeight),
          Center(
            child: Image.asset(
              logoAssetPath,
              height: 100,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.image_not_supported_outlined,
                    size: 60, color: colorScheme.primary);
              },
            ),
          ),
          const SizedBox(height: 50),

          Form(
            key: controller.formKey,
            child: Column(
              children: [
                // Email
                TextFormField(
                  controller: controller.emailController,
                  enabled: !controller.isLoading,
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
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      controllerRead.validateEmail(context, value),
                ),
                const SizedBox(height: 16),

                // Password
                TextFormField(
                  controller: controller.passwordController,
                  enabled: !controller.isLoading,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'password'.tr(context),
                    prefixIcon: const Icon(Icons.lock_outline),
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
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      controllerRead.validatePassword(context, value),
                ),
                const SizedBox(height: 16),

                // Confirm Password
                TextFormField(
                  controller: controller.confirmPasswordController,
                  enabled: !controller.isLoading,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'confirmPassword'.tr(context),
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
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
                  textInputAction: TextInputAction.done,
                  onEditingComplete: controller.isLoading
                      ? null
                      : () => controllerRead.signUp(context),
                  validator: (value) =>
                      controllerRead.validateConfirmPassword(context, value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Register Button
          ElevatedButton(
            onPressed: controller.isLoading
                ? null
                : () => controllerRead.signUp(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            child: controller.isLoading
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text('register'.tr(context)),
          ),
          const SizedBox(height: 32),

          // Login Link
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('alreadyHaveAccount'.tr(context)),
              TextButton(
                onPressed: controller.isLoading
                    ? null
                    : () => controllerRead.navigateToLogin(context),
                child: Text(
                  'login'.tr(context),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}