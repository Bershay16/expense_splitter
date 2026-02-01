import 'package:intl/intl.dart';

/// Utility class for formatting currency amounts
class CurrencyFormatter {
  // Use 0 decimal digits for whole numbers
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _compactFormat = NumberFormat.compactCurrency(
    symbol: '₹',
    decimalDigits: 0,
  );

  /// Format amount as currency (whole numbers)
  static String format(double amount) {
    return _currencyFormat.format(amount);
  }

  /// Format amount as compact currency (e.g., ₹1K)
  static String formatCompact(double amount) {
    return _compactFormat.format(amount);
  }

  /// Format amount without symbol (whole numbers)
  static String formatWithoutSymbol(double amount) {
    return NumberFormat('#,##0').format(amount);
  }

  /// Parse string to double
  static double? parse(String value) {
    try {
      return double.parse(value.replaceAll(',', ''));
    } catch (e) {
      return null;
    }
  }
}

/// Utility class for formatting dates
class DateFormatter {
  static final DateFormat _dateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _dateTimeFormat = DateFormat(
    'MMM dd, yyyy • hh:mm a',
  );
  static final DateFormat _shortDateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');

  /// Format date
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Format time
  static String formatTime(DateTime date) {
    return _timeFormat.format(date);
  }

  /// Format date and time
  static String formatDateTime(DateTime date) {
    return _dateTimeFormat.format(date);
  }

  /// Format as short date
  static String formatShortDate(DateTime date) {
    return _shortDateFormat.format(date);
  }

  /// Format as month and year
  static String formatMonthYear(DateTime date) {
    return _monthYearFormat.format(date);
  }

  /// Format relative time (e.g., "2 hours ago")
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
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

  /// Check if date is today
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// Check if date is yesterday
  static bool isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
  }

  /// Format with smart relative dates
  static String formatSmart(DateTime date) {
    if (isToday(date)) {
      return 'Today, ${formatTime(date)}';
    } else if (isYesterday(date)) {
      return 'Yesterday, ${formatTime(date)}';
    } else if (DateTime.now().difference(date).inDays < 7) {
      return '${DateFormat('EEEE').format(date)}, ${formatTime(date)}';
    } else {
      return formatDateTime(date);
    }
  }
}
