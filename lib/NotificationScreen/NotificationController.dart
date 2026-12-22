import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Services/NotificationService.dart';

class NotificationController extends GetxController {
  List<dynamic> notifications = [];
  bool showUnreadOnly = false;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  void loadNotifications() {
    notifications = NotificationService.getSavedNotifications();
    update();
  }

  void setFilter({required bool unreadOnly}) {
    showUnreadOnly = unreadOnly;
    update();
  }

  Future<void> markSingleAsRead(String id) async {
    for (final item in notifications) {
      if (item is Map && item['id'].toString() == id) {
        item['isRead'] = true;
        break;
      }
    }
    await GetStorage().write('app_notification_history', notifications);
    update();
  }

  Future<void> markAllRead() async {
    await NotificationService.markAllNotificationsAsRead();
    notifications = NotificationService.getSavedNotifications();
    update();
  }

  Future<void> removeNotificationById(String id) async {
    notifications.removeWhere(
          (item) => item is Map && item['id'].toString() == id,
    );
    await GetStorage().write('app_notification_history', notifications);
    update();
  }

  Future<void> clearAllNotifications() async {
    await NotificationService.clearSavedNotifications();
    notifications.clear();
    update();
  }
}