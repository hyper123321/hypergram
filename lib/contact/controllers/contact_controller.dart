import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hypergram/services/mail/email_sender.dart';
import 'package:hypergram/services/localization/stringextensions.dart';

class ContactController with ChangeNotifier {
  final formKey = GlobalKey<FormState>();
  final subjectController = TextEditingController();
  final messageController = TextEditingController();

  bool _isSending = false;
  bool get isSending => _isSending;

  void _setSending(bool value) {
    _isSending = value;
    notifyListeners();
  }

  Future<void> sendMessage(BuildContext context) async {
    if (formKey.currentState?.validate() ?? false) {
      _setSending(true);

      final userEmail = FirebaseAuth.instance.currentUser?.email;
      final sender = EmailSender();

      final success = await sender.sendContactMessage(
        subject: subjectController.text,
        messageBody: messageController.text,
        userEmail: userEmail,
      );

      _setSending(false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('messageSentSuccess'.tr(context))));
        subjectController.clear();
        messageController.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('messageSentFailed'.tr(context))));
      }
    }
  }

  String? validateSubject(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'pleaseEnterSubject'.tr(context);
    }
    return null;
  }

  String? validateMessage(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'pleaseEnterMessage'.tr(context);
    }
    return null;
  }

  @override
  void dispose() {
    subjectController.dispose();
    messageController.dispose();
    super.dispose();
  }
}
