/// Shared layout, spacing, timing, and Firestore collection constants for
/// Cozy Pixel RPG Life OS.
abstract final class AppConstants {
  /// Responsive breakpoint separating Mobile (< 800px) and PC/Desktop (>= 800px).
  static const double desktopBreakpoint = 800.0;

  /// Sidebar dimensions on PC/Desktop.
  static const double sidebarExpandedWidth = 256.0;
  static const double sidebarCollapsedWidth = 80.0;

  /// Maximum comfortable reading width for main content panes.
  static const double maxContentWidth = 1160.0;

  /// 4/8dp spacing scale (ui-ux-pro-max spacing rhythm).
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 24.0;
  static const double space2xl = 32.0;

  /// Consistent icon sizing tokens.
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double iconXl = 32.0;

  /// Minimum interactive hit target (48dp Android / >= 44pt iOS).
  static const double minTouchTarget = 48.0;

  /// Pixel border thickness and hard offset shadow.
  static const double pixelBorderWidth = 2.0;
  static const double pixelShadowOffset = 3.0;

  /// Context-aware motion tokens.
  static const Duration pressDuration = Duration(milliseconds: 90);
  static const Duration hoverDuration = Duration(milliseconds: 150);
  static const Duration panelDuration = Duration(milliseconds: 220);
}

/// Centralized Firestore paths under `users/{uid}/...` matching AGENTS.md.
abstract final class FirestorePaths {
  static String userRoot(String uid) => 'users/$uid';
  static String profileMain(String uid) => 'users/$uid/profile/main';
  static String stats(String uid) => 'users/$uid/stats';
  static String stat(String uid, String statKey) => 'users/$uid/stats/$statKey';
  static String goals(String uid) => 'users/$uid/goals';
  static String tasks(String uid) => 'users/$uid/tasks';
  static String taskLogs(String uid) => 'users/$uid/task_logs';
  static String rewardShop(String uid) => 'users/$uid/reward_shop';
  static String rewardRedemptions(String uid) =>
      'users/$uid/reward_redemptions';
  static String diaryDays(String uid) => 'users/$uid/diary_days';
  static String diaryDay(String uid, String yyyyMmDd) =>
      'users/$uid/diary_days/$yyyyMmDd';
  static String diaryEntries(String uid) => 'users/$uid/diary_entries';
  static String vaccineRecords(String uid) => 'users/$uid/vaccine_records';
  static String healthRecords(String uid) => 'users/$uid/health_records';
  static String weightLogs(String uid) => 'users/$uid/weight_logs';
  static String calendarEvents(String uid) => 'users/$uid/calendar_events';
}
