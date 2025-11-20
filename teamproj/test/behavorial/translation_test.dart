import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamproj/screens/translation_screen.dart';
import 'package:teamproj/services/api_service.dart';

/// Fake service for translation testing purposes.
/// Overrides real API calls to return predictable results.
class FakeTranslationApiService extends TranslationApiService {
  @override
  Future<String> detectLanguage({required String text}) async => 'en';

  @override
  Future<String> translateText({
    required String text,
    required String from,
    required String to,
  }) async {
    return (text == 'Hello' && from == 'en' && to == 'es') ? 'Hola' : 'Unknown';
  }
}

void main() {
  testWidgets('Translates "Hello" to "Hola" (Spanish)', (WidgetTester tester) async {
    // Render the TranslationScreen with a mocked API service
    await tester.pumpWidget(
      MaterialApp(
        home: TranslationScreen(service: FakeTranslationApiService()),
      ),
    );

    // Enter input text: "Hello"
    final input = find.byType(TextField);
    await tester.enterText(input, 'Hello');
    await tester.pump();

    // Tap the "Translate" button
    final button = find.text('Translate');
    await tester.tap(button);
    await tester.pumpAndSettle();

    // Verify that the expected output "Hola" appears
    expect(find.text('Hola'), findsOneWidget);
  });
}
