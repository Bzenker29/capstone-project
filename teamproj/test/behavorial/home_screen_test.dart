import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamproj/screens/opening_screen.dart';
import 'package:teamproj/screens/signup_screen.dart';

void main() {
  testWidgets('Sign Up button navigates to SignupScreen', (WidgetTester tester) async {
    // Load the OpeningScreen inside a MaterialApp (needed for navigation)
    await tester.pumpWidget(
      MaterialApp(
        home: OpeningScreen(),
      ),
    );

    // Confirm that the SIGN UP button is rendered
    final signUpButtonFinder = find.text('SIGN UP');
    expect(signUpButtonFinder, findsOneWidget);

    // Simulate a tap on the SIGN UP button
    await tester.tap(signUpButtonFinder);

    // Wait for navigation and UI transitions to settle
    await tester.pumpAndSettle();

    // Confirm that SignupScreen is now visible
    expect(find.byType(SignupScreen), findsOneWidget);
  });
}
