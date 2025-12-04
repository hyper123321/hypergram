import 'dart:math';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailSender {
  final String _username = 'vienetworksmedia1@gmail.com';
  final String _password = 'wngo fwlb rxei rqun'; 

  Future<String?> sendOtp(String recipientEmail) async {
    final smtpServer = gmail(_username, _password);
    String otp = Random().nextInt(1000000).toString().padLeft(6, '0');

    final message = Message()
      ..from = Address(_username, 'Hypergram')
      ..recipients.add(recipientEmail)
      ..subject = 'Mã xác thực OTP: $otp'
      ..text = 'Mã xác thực của bạn là: $otp. Mã này có hiệu lực trong 5 phút.'
      ..html = '''<h1>Mã OTP: $otp</h1>
<p>Vui lòng không chia sẻ mã này.</p>''';

    try {
      final sendReport = await send(message, smtpServer);
      print('Đã gửi email OTP thành công: ' + sendReport.toString());
      return otp;
    } on MailerException catch (e) {
      print('Gửi mail OTP thất bại. Lỗi: $e');
      for (var p in e.problems) {
        print('Vấn đề: ${p.code}: ${p.msg}');
      }
      return null;
    }
  }

  Future<bool> sendContactMessage({
    required String subject,
    required String messageBody,
    String? userEmail,
  }) async {
    final smtpServer = gmail(_username, _password);
    final recipientEmail = _username; // Gửi về chính mình

    final fullMessage = '''
      <h2>Tin nhắn mới từ Form Liên hệ Hypergram</h2>
      <p><b>Từ:</b> ${userEmail ?? 'Người dùng không đăng nhập'}</p>
      <hr>
      <h3>Chủ đề: $subject</h3>
      <p>${messageBody.replaceAll('\n', '<br>')}</p>
    ''';

    final message = Message()
      ..from = Address(_username, 'Hypergram Contact Form')
      ..recipients.add(recipientEmail)
      ..subject = '[Hypergram Contact] $subject'
      ..html = fullMessage;

    try {
      await send(message, smtpServer);
      print('Đã gửi email liên hệ thành công.');
      return true;
    } on MailerException catch (e) {
      print('Gửi mail liên hệ thất bại. Lỗi: $e');
      for (var p in e.problems) {
        print('Vấn đề: ${p.code}: ${p.msg}');
      }
      return false;
    }
  }
}
