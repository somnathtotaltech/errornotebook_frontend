import 'package:intl/intl.dart';

/// Date Formatter Utility
/// 
/// Provides date formatting functions for display:
/// - Format dates for display (e.g., "Jan 15, 2024")
/// - Relative time (e.g., "2 days ago")
class DateFormatter {
  /// Format date for display
  /// 
  /// Example: "Jan 15, 2024"
  static String formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy').format(date);
  }

  /// Format date and time for display
  /// 
  /// Example: "Jan 15, 2024 at 3:30 PM"
  static String formatDateTime(DateTime date) {
    return DateFormat('MMM d, yyyy \'at\' h:mm a').format(date);
  }

  /// Format relative time
  /// 
  /// Examples:
  /// - "Just now" (less than 1 minute)
  /// - "5 minutes ago"
  /// - "2 hours ago"
  /// - "3 days ago"
  /// - Falls back to formatted date if more than 7 days
  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return formatDate(date);
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }

  /// Format time only
  /// 
  /// Example: "3:30 PM"
  static String formatTime(DateTime date) {
    return DateFormat('h:mm a').format(date);
  }
}
