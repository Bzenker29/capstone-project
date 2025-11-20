import 'package:flutter_test/flutter_test.dart';
import 'package:teamproj/services/greeting_helper.dart';

void main() {
  group('getGreetingFromHour', () {
    // Tests that all hours between 0 and 11 return "Good Morning"
    test('returns "Good Morning" for hour 0 to 11', () {
      for (var hour = 0; hour < 12; hour++) {
        expect(getGreetingFromHour(hour), 'Good Morning');
      }
    });

    // Tests that all hours between 12 and 16 return "Good Afternoon"
    test('returns "Good Afternoon" for hour 12 to 16', () {
      for (var hour = 12; hour < 17; hour++) {
        expect(getGreetingFromHour(hour), 'Good Afternoon');
      }
    });

    // Tests that all hours between 17 and 23 return "Good Evening"
    test('returns "Good Evening" for hour 17 to 23', () {
      for (var hour = 17; hour < 24; hour++) {
        expect(getGreetingFromHour(hour), 'Good Evening');
      }
    });
  });
}
