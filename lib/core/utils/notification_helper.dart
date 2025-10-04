import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum NotificationType { success, error, warning, info }

class NotificationHelper {
  static void showInAppNotification({
    required String title,
    required String body,
    NotificationType type = NotificationType.info,
  }) {
    Get.snackbar(
      title,
      body,
      snackPosition: SnackPosition.TOP,
      backgroundColor: _getBackgroundColor(type),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.all(12),
      borderRadius: 8,
    );
  }



  static Color _getBackgroundColor(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return Colors.green.shade700;
      case NotificationType.error:
        return Colors.red.shade700;
      case NotificationType.warning:
        return Colors.orange.shade700;
      case NotificationType.info:
      default:
        return Colors.blue.shade700;
    }
  }
}

/*
EXAMPLE USAGE:

NotificationHelper.showInAppNotification(
  title: 'Success!',
  body: 'Your profile has been updated.',
  type: NotificationType.success,
);

NotificationHelper.showInAppNotification(
  title: 'Error',
  body: 'Could not connect to the server.',
  type: NotificationType.error,
);

*/