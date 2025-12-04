import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/user/controllers/forget_password_controller.dart';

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
    final controller = context.watch<ForgetPasswordController>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Quên mật khẩu',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        leading: controller.otpSent
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () =>
                    context.read<ForgetPasswordController>().goBackToEmailInput(),
              )
            : null,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: controller.otpSent ? _buildOtpView(context) : _buildEmailView(context),
      ),
    );
  }

  Widget _buildEmailView(BuildContext context) {
    final controller = context.watch<ForgetPasswordController>();
    final controllerRead = context.read<ForgetPasswordController>();
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor =
        isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      key: const ValueKey('emailView'),
      padding: const EdgeInsets.all(24.0),
      children: [
        const Text(
          'Vui lòng nhập địa chỉ email đã đăng ký tài khoản của bạn. Chúng tôi sẽ gửi hướng dẫn đặt lại mật khẩu qua email đó.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 32),
        TextFormField(
          controller: controller.emailController,
          enabled: !controller.isSending,
          decoration: InputDecoration(
            labelText: 'Email',
            prefixIcon: const Icon(Icons.email_outlined),
            filled: true,
            fillColor: itemBackgroundColor,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
          ),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) =>
              controller.isSending ? null : controllerRead.sendOtp(context),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: controller.isSending ? null : () => controllerRead.sendOtp(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          child: controller.isSending
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Gửi yêu cầu'),
        ),
      ],
    );
  }

  Widget _buildOtpView(BuildContext context) {
    final controller = context.watch<ForgetPasswordController>();
    final controllerRead = context.read<ForgetPasswordController>();
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      key: const ValueKey('otpView'),
      padding: const EdgeInsets.all(24.0),
      children: [
        Text(
          'Chúng tôi đã gửi một mã OTP đến ${controller.emailController.text}. Vui lòng nhập mã đó bên dưới.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 32),
        TextFormField(
          controller: controller.otpController,
          enabled: !controller.isVerifying,
          decoration: InputDecoration(
            labelText: 'Mã OTP',
            prefixIcon: const Icon(Icons.password_rounded),
          ),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) =>
              controller.isVerifying ? null : controllerRead.verifyOtp(context),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: controller.isVerifying ? null : () => controllerRead.verifyOtp(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          child: controller.isVerifying
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Xác nhận'),
        ),
      ],
    );
  }
}
