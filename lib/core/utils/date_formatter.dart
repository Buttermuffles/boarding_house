import 'package:intl/intl.dart';

class DateFormatter {
  static final _longDate = DateFormat('MMMM d, y');
  static final _shortDate = DateFormat('MMM d, y');
  static final _monthYear = DateFormat('MMMM y');
  static final _billingMonth = DateFormat('yyyy-MM');

  static String toLong(DateTime date) => _longDate.format(date);
  static String toShort(DateTime date) => _shortDate.format(date);
  static String toMonthYear(DateTime date) => _monthYear.format(date);
  static String toBillingMonth(DateTime date) => _billingMonth.format(date);

  static String billingMonthDisplay(String yyyyMm) {
    final parts = yyyyMm.split('-');
    if (parts.length != 2) return yyyyMm;
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]));
    return _monthYear.format(date);
  }

  static String relativeTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 30) return _shortDate.format(date);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}
