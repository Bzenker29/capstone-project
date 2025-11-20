import 'package:teamproj/models/event.dart';

class HolidayUtils {
  /// list of hardcode holidays for the year
  static List<Event> getNationalHolidays(int year) {
    final easterSunday = _calculateEasterSunday(year);
    return [
      Event(
        id: 'holiday_new_year_$year',
        title: 'New Year\'s Day',
        date: DateTime(year, 1, 1),
      ),
      Event(
        id: 'holiday_mlk_$year',
        title: 'Martin Luther King Jr. Day',
        date: _thirdMondayOfJanuary(year),
      ),
      Event(
        id: 'holiday_presidents_$year',
        title: 'Presidents\' Day',
        date: _thirdMondayOfFebruary(year),
      ),
      Event(
        id: 'holiday_easter_$year',
        title: 'Easter Sunday',
        date: easterSunday,
      ),
      Event(
        id: 'holiday_good_friday_$year',
        title: 'Good Friday',
        date: easterSunday.subtract(const Duration(days: 2)),
      ),
      Event(
        id: 'holiday_memorial_$year',
        title: 'Memorial Day',
        date: _lastMondayOfMay(year),
      ),
      Event(
        id: 'holiday_juneteenth_$year',
        title: 'Juneteenth',
        date: DateTime(year, 6, 19),
      ),
      Event(
        id: 'holiday_independence_$year',
        title: 'Independence Day',
        date: DateTime(year, 7, 4),
      ),
      Event(
        id: 'holiday_labor_$year',
        title: 'Labor Day',
        date: _firstMondayOfSeptember(year),
      ),
      Event(
        id: 'holiday_columbus_$year',
        title: 'Columbus Day',
        date: _secondMondayOfOctober(year),
      ),
      Event(
        id: 'holiday_halloween_$year',
        title: 'Halloween',
        date: DateTime(year, 10, 31),
      ),
      Event(
        id: 'holiday_veterans_$year',
        title: 'Veterans Day',
        date: DateTime(year, 11, 11),
      ),
      Event(
        id: 'holiday_thanksgiving_$year',
        title: 'Thanksgiving Day',
        date: _fourthThursdayOfNovember(year),
      ),
      Event(
        id: 'holiday_christmas_$year',
        title: 'Christmas Day',
        date: DateTime(year, 12, 25),
      ),
    ];
  }

  // Helper function to calculate Easter Sunday using the Anonymous Gregorian algorithm.
  static DateTime _calculateEasterSunday(int year) {
    int a = year % 19;
    int b = year ~/ 100;
    int c = year % 100;
    int d = b ~/ 4;
    int e = b % 4;
    int f = (b + 8) ~/ 25;
    int g = (b - f + 1) ~/ 3;
    int h = (19 * a + b - d - g + 15) % 30;
    int i = c ~/ 4;
    int k = c % 4;
    int l = (32 + 2 * e + 2 * i - h - k) % 7;
    int m = (a + 11 * h + 22 * l) ~/ 451;
    int month = (h + l - 7 * m + 114) ~/ 31; // 3 = March, 4 = April.
    int day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(year, month, day);
  }

  // Helper function to compute the third Monday of January.
  static DateTime _thirdMondayOfJanuary(int year) {
    DateTime janFirst = DateTime(year, 1, 1);
    int daysToMonday = (DateTime.monday - janFirst.weekday) % 7;
    DateTime firstMonday = janFirst.add(Duration(days: daysToMonday));
    return firstMonday.add(const Duration(days: 14));
  }

  // Helper function to compute the third Monday of February.
  static DateTime _thirdMondayOfFebruary(int year) {
    DateTime febFirst = DateTime(year, 2, 1);
    int daysToMonday = (DateTime.monday - febFirst.weekday) % 7;
    DateTime firstMonday = febFirst.add(Duration(days: daysToMonday));
    return firstMonday.add(const Duration(days: 14));
  }

  // Helper function to compute the last Monday of May.
  static DateTime _lastMondayOfMay(int year) {
    DateTime mayLast = DateTime(year, 5, 31);
    int daysSinceMonday = (mayLast.weekday - DateTime.monday) % 7;
    return mayLast.subtract(Duration(days: daysSinceMonday));
  }

  // Helper function to compute the first Monday of September.
  static DateTime _firstMondayOfSeptember(int year) {
    DateTime sepFirst = DateTime(year, 9, 1);
    int daysToMonday = (DateTime.monday - sepFirst.weekday) % 7;
    return sepFirst.add(Duration(days: daysToMonday));
  }

  // Helper function to compute the second Monday of October.
  static DateTime _secondMondayOfOctober(int year) {
    DateTime octFirst = DateTime(year, 10, 1);
    int daysToMonday = (DateTime.monday - octFirst.weekday) % 7;
    DateTime firstMonday = octFirst.add(Duration(days: daysToMonday));
    return firstMonday.add(const Duration(days: 7));
  }

  // Helper function to compute the fourth Thursday of November.
  static DateTime _fourthThursdayOfNovember(int year) {
    DateTime novFirst = DateTime(year, 11, 1);
    int daysToThursday = (DateTime.thursday - novFirst.weekday) % 7;
    DateTime firstThursday = novFirst.add(Duration(days: daysToThursday));
    return firstThursday.add(const Duration(days: 21));
  }
}
