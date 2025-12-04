import 'package:flutter/material.dart';
import 'package:hypergram/services/mail/email_sender.dart';

class ForgetPasswordController with ChangeNotifier {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

  bool _isSending = false;
  bool get isSending => _isSending;

  bool _isVerifying = false;
  bool get isVerifying => _isVerifying;

  bool _otpSent = false;
  bool get otpSent => _otpSent;

  String? _generatedOtp;

  void _setSending(bool value) {
    _isSending = value;
    notifyListeners();
  }

  void _setVerifying(bool value) {
    _isVerifying = value;
    notifyListeners();
  }

  Future<void> sendOtp(BuildContext context) async {
    if (emailController.text.trim().isEmpty || !RegExp(r'\S+@\S+\.\S+').hasMatch(emailController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập địa chỉ email hợp lệ.')));
      return;
    }
    
    _setSending(true);
    
    EmailSender sender = EmailSender();
    _generatedOtp = await sender.sendOtp(emailController.text.trim());
    
    if (_generatedOtp != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi mã OTP! Vui lòng kiểm tra email.')));
      _otpSent = true;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gửi mã OTP thất bại. Vui lòng thử lại.')));
    }
    
    _setSending(false);
  }

  void verifyOtp(BuildContext context) {
    if (otpController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập mã OTP.')));
      return;
    }
    
    _setVerifying(true);
    
    // Using a short delay for UX
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_generatedOtp != null && otpController.text.trim() == _generatedOtp) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xác thực thành công!')));
        print("Xác thực OTP thành công!");
        // TODO: Điều hướng đến trang tạo mật khẩu mới
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mã OTP không chính xác.')));
      }
      _setVerifying(false);
    });
  }

  void goBackToEmailInput() {
    _otpSent = false;
    _generatedOtp = null;
    otpController.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    emailController.dispose();
    otpController.dispose();
    super.dispose();
  }
}
