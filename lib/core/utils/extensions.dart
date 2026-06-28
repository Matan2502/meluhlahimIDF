import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

class HeMessages implements timeago.LookupMessages {
  @override String prefixAgo() => 'לפני';
  @override String prefixFromNow() => 'בעוד';
  @override String suffixAgo() => '';
  @override String suffixFromNow() => '';
  @override String lessThanOneMinute(int seconds) => 'רגע';
  @override String aboutAMinute(int minutes) => 'דקה';
  @override String minutes(int minutes) => '$minutes דקות';
  @override String aboutAnHour(int minutes) => 'שעה';
  @override String hours(int hours) => '$hours שעות';
  @override String aDay(int hours) => 'יום';
  @override String days(int days) => '$days ימים';
  @override String aboutAMonth(int days) => 'חודש';
  @override String months(int months) => '$months חודשים';
  @override String aboutAYear(int year) => 'שנה';
  @override String years(int years) => '$years שנים';
  @override String wordSeparator() => ' ';
}

extension DateTimeX on DateTime {
  String get timeAgo => timeago.format(this, locale: 'he');

  String get hhmm {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

extension DurationX on Duration {
  /// "23 דקות" / "1:05 שעות"
  String get short {
    if (inMinutes < 60) return '$inMinutes דק׳';
    final h = inHours;
    final m = inMinutes % 60;
    return '$h:${m.toString().padLeft(2, '0')} שע׳';
  }
}

extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  Size get screenSize => MediaQuery.sizeOf(this);
  bool get isWide => MediaQuery.sizeOf(this).width >= 720;

  void showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message, textAlign: TextAlign.right),
        backgroundColor: isError ? Colors.red.shade800 : null,
        behavior: SnackBarBehavior.floating,
      ));
  }
}
