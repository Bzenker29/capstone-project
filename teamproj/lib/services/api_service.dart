import 'dart:convert'; // For JSON parsing
import 'package:http/http.dart' as http; // For HTTP requests
import 'package:teamproj/constants.dart';


class TranslationApiService {
  static const String baseUrl = 'api.cognitive.microsofttranslator.com';

  // API Key and Region
  final String apiKey = AppConfig.translationApiKey;
  static const String region = 'eastus';

  /// Method to detect the language of the input text
  Future<String> detectLanguage({required String text}) async {
    final String endpoint = '/detect';
    final Uri uri = Uri.https(baseUrl, endpoint, {'api-version': '3.0'});

    try {
      final response = await http.post(
        uri,
        headers: {
          'Ocp-Apim-Subscription-Key': apiKey,
          'Ocp-Apim-Subscription-Region': region,
          'Content-Type': 'application/json',
        },
        body: jsonEncode([{'Text': text}]),
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonResponse = jsonDecode(response.body);
        return jsonResponse[0]['language']; // Returns detected language code
      } else {
        print('Error response: ${response.body}');
        throw Exception(
            'Failed to detect language. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in detectLanguage: $e');
      throw Exception('Language detection failed. Please try again.');
    }
  }

  // Method to translate text
  Future<String> translateText({
    required String text,
    required String from,
    required String to,
  }) async {
    final endpoint = '/translate';
    final uri = Uri.https(baseUrl, endpoint, {
      'api-version': '3.0',
      'from': from,
      'to': to,
    });

    try {
      final response = await http.post(
        uri,
        headers: {
          'Ocp-Apim-Subscription-Key': apiKey,
          'Ocp-Apim-Subscription-Region': region,
          'Content-Type': 'application/json',
        },
        body: jsonEncode([{'Text': text}]),
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonResponse = jsonDecode(response.body);
        final String translatedText = jsonResponse[0]['translations'][0]['text'];
        return translatedText;
      } else {
        print('Error response: ${response.body}');
        throw Exception(
            'Failed to translate text. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in translateText: $e');
      return 'Translation failed. Please try again.';
    }
  }
}