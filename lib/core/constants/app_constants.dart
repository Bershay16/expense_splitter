/// Application-wide constants
class AppConstants {
  // App Info
  static const String appName = 'Expense Splitter';
  static const String appVersion = '1.0.0';

  // Hive Box Names
  static const String userBoxName = 'users';
  static const String groupBoxName = 'groups';
  static const String expenseBoxName = 'expenses';
  static const String settingsBoxName = 'settings';

  // Hive Type IDs
  static const int userTypeId = 0;
  static const int groupTypeId = 1;
  static const int expenseTypeId = 2;
  static const int participantTypeId = 3;
  static const int splitTypeId = 4;
  static const int settlementTypeId = 5;

  // Settings Keys
  static const String themeKey = 'theme_mode';
  static const String currentUserIdKey = 'current_user_id';

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration longAnimation = Duration(milliseconds: 500);

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 12.0;
  static const double cardElevation = 2.0;

  // Validation
  static const int maxNameLength = 50;
  static const int maxDescriptionLength = 200;
  static const double minAmount = 0.01;
  static const double maxAmount = 999999999.99;
}
