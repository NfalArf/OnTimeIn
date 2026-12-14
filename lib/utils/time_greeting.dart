abstract final class TimeGreeting {
  static String forDateTime(DateTime dateTime) {
    final hour = dateTime.hour;
    if (hour >= 5 && hour < 11) return 'Good Morning';
    if (hour >= 11 && hour < 15) return 'Good Afternoon';
    if (hour >= 15 && hour < 19) return 'Good Evening';
    return 'Good Night';
  }
}
