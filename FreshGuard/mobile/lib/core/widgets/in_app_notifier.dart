import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class InAppNotifier {
  const InAppNotifier._();
  static void success(BuildContext context, String message) =>
      _show(context, message, AppColors.primary, Icons.check_circle_outline);
  static void error(BuildContext context, String message) =>
      _show(context, message, AppColors.danger, Icons.error_outline);
  static void warning(BuildContext context, String message) =>
      _show(context, message, AppColors.warning, Icons.warning_amber_rounded);

  static void _show(
      BuildContext context, String message, Color color, IconData icon) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: color,
      content: Row(children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)))
      ]),
    ));
  }
}
