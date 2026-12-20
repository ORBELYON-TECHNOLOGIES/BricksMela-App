import 'package:bm_api/bm_api.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/core_l10n.dart';

/// Display formats (SRS 28.2): the rupee symbol with Indian digit grouping
/// (12,000 / 1,00,000), dates as '26 Oct 2026', times as '10:30 am' IST.
abstract final class BmFormat {
  static const String rupee = '₹';
  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _shortDate = DateFormat('d MMM');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _month = DateFormat('MMM yyyy');

  /// Indian grouping: the last three digits, then groups of two.
  static String indianGroup(int value) {
    final digits = value.abs().toString();
    if (digits.length <= 3) return value < 0 ? '-$digits' : digits;
    final head = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i).isEven) buffer.write(',');
      buffer.write(head[i]);
    }
    return '${value < 0 ? '-' : ''}$buffer,${digits.substring(digits.length - 3)}';
  }

  /// Paise as rupees; paise are shown only when they are not zero.
  static String inr(int paise) {
    // The sign is written once, in front: -50 paise is '-₹0.50', never '₹0.50'.
    final amount = paise.abs();
    final rest = amount % 100;
    final sign = paise < 0 ? '-' : '';
    return '$sign$rupee${indianGroup(amount ~/ 100)}${rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}'}';
  }

  static DateTime _ist(DateTime t) => t.toUtc().add(PlanClock.istOffset);

  static String date(DateTime t) => _date.format(_ist(t));
  static String shortDate(DateTime t) => _shortDate.format(_ist(t));
  static String monthYear(DateTime t) => _month.format(_ist(t));
  static String time(DateTime t) => _time.format(_ist(t)).toLowerCase();
  static String dateTime(DateTime t) => '${date(t)}, ${time(t)}';

  /// A file size as people read it: 820 B, 412 KB, 1.2 MB.
  static String fileSize(int bytes) {
    if (bytes < 1024) return '${bytes < 0 ? 0 : bytes} B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Minutes after midnight as '5:00 am'.
  static String minutesOfDay(int minutes) =>
      _time.format(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60)).toLowerCase();

  /// 'Updated 2 h ago' style relative time, from real timestamps only.
  static String ago(CoreL10n l, DateTime t, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(t);
    if (diff.inMinutes < 1) return l.timeJustNow;
    if (diff.inHours < 1) return l.timeMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l.timeHoursAgo(diff.inHours);
    if (diff.inDays < 30) return l.timeDaysAgo(diff.inDays);
    return date(t);
  }

  /// An 'available from' date in the past shows 'Available now'.
  static String availability(CoreL10n l, DateTime? from, {DateTime? now}) {
    if (from == null) return l.notStated;
    final today = PlanClock.istDate(now ?? DateTime.now());
    return PlanClock.istDate(from).isAfter(today) ? l.availableFrom(shortDate(from)) : l.availableNow;
  }

  static String rent(CoreL10n l, int? paise, {bool isFrom = false}) {
    if (paise == null) return l.rentOnRequest;
    return isFrom ? l.amountFromPerMonth(inr(paise)) : l.amountPerMonth(inr(paise));
  }

  static final RegExp _wholeNumber = RegExp(r'^[0-9]{1,12}$');

  /// Rupees typed by the user ('12,000' or '12000') as paise; null if blank
  /// or not a whole, non-negative number.
  static int? parseRupees(String input) {
    final clean = input.replaceAll(RegExp(r'[,\s₹]'), '');
    // Digits only: `int.parse` alone would also accept '+5' and '0x10'.
    if (!_wholeNumber.hasMatch(clean)) return null;
    final value = int.tryParse(clean);
    return value == null ? null : value * 100;
  }

  static String rupeesInput(int? paise) => paise == null ? '' : '${paise ~/ 100}';
}
