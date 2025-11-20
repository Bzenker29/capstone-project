/// Utility function for generating a greeting message based on the hour.
String getGreetingFromHour(int hour) {
  if (hour < 0 || hour > 23) {
    throw ArgumentError('Hour must be between 0 and 23');
  }

  if (hour < 12) {
    return 'Good Morning';
  } else if (hour < 17) {
    return 'Good Afternoon';
  } else {
    return 'Good Evening';
  }
}
