import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechToTextPage extends StatefulWidget {
  SpeechToTextPage({Key? key}) : super(key: key);

  @override
  _SpeechToTextPageState createState() => _SpeechToTextPageState();
}

class _SpeechToTextPageState extends State<SpeechToTextPage> {
  final SpeechToText _speech = SpeechToText();
  bool _isSpeechAvailable = false;
  bool _isListening = false;
  String _currentSpeech = ""; // Temporary storage for recognized speech
  String _completeText = ""; // Stores full appended speech text

  @override
  void initState() {
    super.initState();
    _initializeSpeech();
  }

  /// Initialize speech recognition
  void _initializeSpeech() async {
    _isSpeechAvailable = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done') {
          _finalizeSpeech(); // Append text when speech stops
        }
      },
      onError: (error) {
        print("Speech recognition error: $error");
      },
    );
    setState(() {});
  }

  /// Start listening for speech
  void _startListening() async {
    if (!_isListening) {
      _speech.listen(
        onResult: _processSpeechResult,
      );
      setState(() {
        _isListening = true;
      });
    }
  }

  /// Stop listening manually
  void _stopListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
      });
      _finalizeSpeech(); // Ensure text is appended when stopped
    }
  }

  /// Store recognized words temporarily
  void _processSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _currentSpeech = result.recognizedWords;
    });
  }

  /// Append only when speech stops
  void _finalizeSpeech() {
    if (_currentSpeech.isNotEmpty) {
      setState(() {
        _completeText = '$_completeText $_currentSpeech'.trim(); // Append new speech
        _currentSpeech = ""; // Reset after appending
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Speech-to-Text'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Recognized Speech:',
                style: TextStyle(fontSize: 20.0),
              ),
            ),
            Expanded(
              child: Container(
                padding: EdgeInsets.all(16),
                child: Text(
                  _isListening
                      ? '$_currentSpeech' // Show live speech updates
                      : _completeText.isNotEmpty
                          ? _completeText // Show full appended speech
                          : _isSpeechAvailable
                              ? 'Tap the microphone to start listening...'
                              : 'Speech recognition not available',
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isListening ? _stopListening : _startListening,
        tooltip: 'Start Listening',
        child: Icon(_isListening ? Icons.mic_off : Icons.mic),
      ),
    );
  }
}
