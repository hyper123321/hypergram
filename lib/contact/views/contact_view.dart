import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hypergram/contact/controllers/contact_controller.dart';
import 'package:hypergram/services/localization/stringextensions.dart';

class ContactView extends StatelessWidget {
  const ContactView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ContactController(),
      child: const _ContactFormView(),
    );
  }
}

class _ContactFormView extends StatelessWidget {
  const _ContactFormView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ContactController>();
    final controllerRead = context.read<ContactController>();
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('contact'.tr(context),
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: Form(
        key: controller.formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            const SizedBox(height: 20),
            Text(
              'contact_form_title'.tr(context),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: controller.subjectController,
              enabled: !controller.isSending,
              decoration: InputDecoration(
                labelText: 'contact_subject'.tr(context),
                prefixIcon: const Icon(Icons.subject_outlined),
                filled: true,
                fillColor: itemBackgroundColor,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide.none),
              ),
              validator: (value) =>
                  controllerRead.validateSubject(context, value),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller.messageController,
              enabled: !controller.isSending,
              decoration: InputDecoration(
                labelText: 'contact_message'.tr(context),
                prefixIcon: const Icon(Icons.message_outlined),
                filled: true,
                fillColor: itemBackgroundColor,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide.none),
              ),
              maxLines: 6,
              validator: (value) =>
                  controllerRead.validateMessage(context, value),
              textInputAction: TextInputAction.newline,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: controller.isSending
                  ? null
                  : () => controllerRead.sendMessage(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                minimumSize: const Size(double.infinity, 50),
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0)),
              ),
              child: controller.isSending
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text('contact_send'.tr(context)),
            ),
          ],
        ),
      ),
    );
  }
}
