import 'package:flutter/material.dart';
import 'applocalizations.dart';

extension StringLocalization on String {
  /// Dịch một string (key) bằng cách sử dụng AppLocalizations.
  String tr(BuildContext context, [Map<String, String>? arguments]) {
    return AppLocalizations.of(context).translate(this, arguments);
  }
}