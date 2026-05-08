class AppConstants {
  static const String appName = 'SpendSense';
  static const String dbName = 'spendsense.db';
  static const int dbVersion = 2;

  // Notification channels
  static const String eveningReviewChannelId = 'evening_review';
  static const String eveningReviewChannelName = 'Evening Review';
  static const String smsAlertChannelId = 'sms_alert';
  static const String smsAlertChannelName = 'SMS Alerts';

  // Notification IDs
  static const int eveningReviewNotificationId = 1001;
  static const int smsNewTransactionNotificationId = 1002;

  // Shared preferences keys
  static const String keyReminderEnabled = 'reminder_enabled';
  static const String keyReminderHour = 'reminder_hour';
  static const String keyReminderMinute = 'reminder_minute';
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyDefaultAccountId = 'default_account_id';
  static const String keyLastSmsSync = 'last_sms_sync';

  // Default values
  static const int defaultReminderHour = 21; // 9 PM
  static const int defaultReminderMinute = 0;

  // Category icons map
  static const Map<String, String> categoryIconMap = {
    'Food & Dining': 'food',
    'Shopping': 'shopping',
    'Transport': 'transport',
    'Utilities': 'utilities',
    'Entertainment': 'entertainment',
    'Health': 'health',
    'Education': 'education',
    'Travel': 'travel',
    'Groceries': 'groceries',
    'Fuel': 'fuel',
    'EMI': 'emi',
    'Investment': 'investment',
    'Transfer': 'transfer',
    'Salary': 'salary',
    'Others': 'others',
  };
}
