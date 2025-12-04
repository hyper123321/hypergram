import 'package:flutter/material.dart';
import 'package:hypergram/services/localization/stringextensions.dart';

class HelpView extends StatelessWidget {
  const HelpView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('help'.tr(context),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildExpansionTile(
            context,
            itemBackgroundColor: itemBackgroundColor,
            title: 'help_q1'.tr(context),
            answer: 'help_a1'.tr(context),
          ),
          const SizedBox(height: 8),
          _buildExpansionTile(
            context,
            itemBackgroundColor: itemBackgroundColor,
            title: 'help_q2'.tr(context),
            answer: 'help_a2'.tr(context),
          ),
          const SizedBox(height: 8),
          _buildExpansionTile(
            context,
            itemBackgroundColor: itemBackgroundColor,
            title: 'help_q3'.tr(context),
            answer: 'help_a3'.tr(context),
          ),
        ],
      ),
    );
  }

  Widget _buildExpansionTile(BuildContext context, {
    required Color itemBackgroundColor,
    required String title,
    required String answer,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ExpansionTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
            child: Text(answer, textAlign: TextAlign.justify),
          ),
        ],
      ),
    );
  }
}
