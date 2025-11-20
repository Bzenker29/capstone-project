import 'package:flutter/material.dart';
import 'package:teamproj/services/api_service.dart';

class TranslationScreen extends StatefulWidget {
  final TranslationApiService? service;

  const TranslationScreen({Key? key, this.service}) : super(key: key);

  @override
  _TranslationScreenState createState() => _TranslationScreenState();
}


class _TranslationScreenState extends State<TranslationScreen> {
  final TextEditingController _inputController = TextEditingController();
  String _selectedLanguage = 'es'; // Default Spanish
  String _translatedText = '';
  bool _isLoading = false;

  final Map<String, String> _languages = {
    'English': 'en',
    'Spanish': 'es',
    'French': 'fr',
    'German': 'de',
    'Japanese': 'ja',
    'Chinese (Simplified)': 'zh-Hans',
    'Russian': 'ru',
    'Italian': 'it',
    'Portuguese': 'pt',
    'Korean': 'ko',
    'Arabic': 'ar',
    'Hindi': 'hi',
  };

  // Function to handle translation
  Future<void> _translateText() async {
    final String textToTranslate = _inputController.text.trim();

    if (textToTranslate.isEmpty) {
      setState(() {
        _translatedText = 'Please enter text to translate.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _translatedText = '';
    });

    try {
      final apiService = widget.service ?? TranslationApiService();
      final detectedLanguageAbbreviation =
          await apiService.detectLanguage(text: textToTranslate);

      // Translate the text
      final translation = await apiService.translateText(
        text: textToTranslate,
        from: detectedLanguageAbbreviation,
        to: _selectedLanguage,
      );

      setState(() {
        _translatedText = translation;
      });
    } catch (e) {
      setState(() {
        _translatedText = 'An error occurred during translation.';
      });
      print('Error: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Translation Screen'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Input Text Field
            TextField(
              controller: _inputController,
              decoration: const InputDecoration(
                labelText: 'Enter text to translate',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Dropdown for target language
            DropdownButton<String>(
              value: _selectedLanguage,
              isExpanded: true,
              items: _languages.entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.value,
                  child: Text(entry.key),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedLanguage = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // Translate Button
            ElevatedButton(
              onPressed: _translateText,
              child: _isLoading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text('Translate'),
            ),
            const SizedBox(height: 16),

            // Translation Output
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _translatedText,
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }
}
