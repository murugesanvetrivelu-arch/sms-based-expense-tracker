import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../core/constants/app_constants.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    // Try to set local timezone (India)
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    } catch (_) {}

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (details) {
        // Handled in app via routing
      },
    );

    await _createChannels();
    _initialized = true;
  }

  Future<void> _createChannels() async {
    const eveningChannel = AndroidNotificationChannel(
      AppConstants.eveningReviewChannelId,
      AppConstants.eveningReviewChannelName,
      description: 'Evening review reminder for your transactions',
      importance: Importance.high,
    );

    const smsChannel = AndroidNotificationChannel(
      AppConstants.smsAlertChannelId,
      AppConstants.smsAlertChannelName,
      description: 'Notifications for new SMS-imported transactions',
      importance: Importance.defaultImportance,
    );

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(eveningChannel);
    await androidPlugin?.createNotificationChannel(smsChannel);
  }

  /// Schedule a daily evening review reminder.
  Future<void> scheduleEveningReminder({
    required int hour,
    required int minute,
  }) async {
    await cancelEveningReminder();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, hour, minute);

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      AppConstants.eveningReviewNotificationId,
      'Time to review your expenses!',
      'Tap to see what was spent today and categorize transactions.',
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.eveningReviewChannelId,
          AppConstants.eveningReviewChannelName,
          channelDescription:
              'Evening review reminder for your transactions',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          styleInformation: const BigTextStyleInformation(
            'Your transactions are waiting for a quick review. '
            'Tap to categorize and get insights on your spending today.',
          ),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelEveningReminder() async {
    await _plugin.cancel(AppConstants.eveningReviewNotificationId);
  }

  /// Show an immediate notification for new SMS transactions.
  Future<void> showNewTransactionsNotification(int count) async {
    await _plugin.show(
      AppConstants.smsNewTransactionNotificationId,
      count == 1
          ? '1 new transaction imported'
          : '$count new transactions imported',
      'Tap to review and categorize them.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.smsAlertChannelId,
          AppConstants.smsAlertChannelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }
}
