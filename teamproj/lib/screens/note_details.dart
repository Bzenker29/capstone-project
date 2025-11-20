import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/screens/translation_screen.dart';
import 'package:intl/intl.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'package:scribble/scribble.dart';
import 'package:teamproj/models/note_class.dart';
import 'package:teamproj/services/note_management.dart';
import 'package:teamproj/screens/notes_screen.dart';
import 'package:teamproj/services/preferences_helper.dart';
import 'package:teamproj/screens/translation_screen.dart';
import 'package:teamproj/services/api_service.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'dart:ui';
import 'package:image/image.dart' as img;
import 'package:teamproj/widgets/themes.dart';

class NoteDetailsScreen extends StatefulWidget {
  final Note? note;
  final String? initTitle; // for automatically naming task linked notes
  final bool isDarkMode;
  final String? taskId;

  const NoteDetailsScreen(
      {Key? key,
      required this.note,
      this.initTitle,
      required this.isDarkMode,
      this.taskId})
      : super(key: key);

  @override
  _NoteDetailsScreenState createState() => _NoteDetailsScreenState();
}

class _NoteDetailsScreenState extends State<NoteDetailsScreen>
    with WidgetsBindingObserver {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  final ScrollController _scrollController = ScrollController();
  String? _taskId;
  bool _isScrollMode = false;
  double strokeWidth = 5.0;
  Color strokeColor = Colors.black;
  bool _isDrawing = false;
  bool _isEraser = false;
  final ScribbleNotifier _drawingController = ScribbleNotifier();
  String _selectedNoteClassId = 'personal'; //
  // Translation
  String _selectedLanguage = 'es';
  String _translatedText = '';
  bool _isTranslating = false;
  final SpeechToText _speech = SpeechToText();
  bool _isSpeechAvailable = false;
  bool _isListening = false;
  String _currentSpeech = ""; // Stores real-time transcribed text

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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Observe app lifecycle
    // If it's a new note, ask the user if they want a sketch note or text note
    if (widget.note == null) {
      Future.delayed(Duration.zero, () => _showNoteTypeDialog());
    }
    final note = widget.note;
    _taskId =
        note?.taskId ?? widget.taskId; // use passed-in taskId if note is null

    _titleController = TextEditingController(
        text: widget.note?.title ?? widget.initTitle ?? '');
    _descriptionController =
        TextEditingController(text: widget.note?.content ?? '');
    _isDrawing = widget.note?.isDrawing ?? false;
    _selectedNoteClassId = widget.note?.noteClassId ?? 'personal';
    _initializeSpeech();

    // Set initial pen color based on dark mode
    strokeColor = widget.isDarkMode ? Colors.white : Colors.black;
    _drawingController.setColor(strokeColor);

    if (_isDrawing && widget.note != null) {
      _loadDrawingFromBase64(widget.note!.content);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // App is being suspended or sent to the background, save the note
      _saveNote();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _scrollController.dispose();
    _drawingController.dispose();
    WidgetsBinding.instance
        .removeObserver(this); // Remove observer when screen is disposed
    super.dispose();
  }

  /// Inverts the colors of the given image and returns the inverted image as a Uint8List.
  Uint8List _invertBlackWhiteImage(Uint8List imageData) {
    img.Image? originalImage = img.decodeImage(imageData);
    if (originalImage == null) return Uint8List(0);

    for (int y = 0; y < originalImage.height; y++) {
      for (int x = 0; x < originalImage.width; x++) {
        final pixel = originalImage.getPixel(x, y);
        num r = 255 - pixel.r;
        num g = 255 - pixel.g;
        num b = 255 - pixel.b;
        num a = pixel.a; // Keep alpha unchanged
        ///img.Color color =
        //    Color.fromARGB(a.toInt(), r.toInt(), g.toInt(), b.toInt()) as img.Color;
        img.Color color2 =
            originalImage.getColor(r.toInt(), g.toInt(), b.toInt(), a.toInt());
        originalImage.setPixel(x, y, color2);
      }
    }

    // Convert back to Base64
    Uint8List invertedBytes = Uint8List.fromList(img.encodePng(originalImage));
    return invertedBytes;
  }

  String _resizeAndConvertToBase64(Uint8List imageData) {
    img.Image? originalImage = img.decodeImage(imageData);
    if (originalImage == null) return '';

    // Flip the image vertically to correct orientation
    img.Image flippedImage = img.flipVertical(originalImage);

    // Resize the flipped image while maintaining aspect ratio
    img.Image resizedImage = img.copyResize(flippedImage, height: 100);

    // Convert resized image back to Uint8List
    Uint8List resizedBytes = Uint8List.fromList(img.encodePng(resizedImage));

    if (Theme.of(context).brightness == Brightness.dark) {
      resizedBytes = _invertBlackWhiteImage(resizedBytes);
    }

    return base64Encode(resizedBytes);
  }

  void _saveNote() async {
    String content = _descriptionController.text;
    final Note newNote;

    String imgData = '';
    // will save image data in base64 format. Content and image data are separate because content is invalid format error for displaying image.
    if (_isDrawing) {
      final image = await _drawingController.renderImage();
      Uint8List uint8list = image.buffer.asUint8List();
      print(image);
      //imgData = base64Encode(uint8list);
      imgData = _resizeAndConvertToBase64(uint8list);
      String sketchJson = jsonEncode(_drawingController.currentSketch.toJson());
      if (widget.isDarkMode) {
        final Map<String, dynamic> sketchMap = jsonDecode(sketchJson);
        Sketch sketch = Sketch.fromJson(sketchMap);
        sketch = sketch.copyWith(
          lines: sketch.lines.map((line) {
            return _shouldInvert(line.color)
                ? line.copyWith(color: _invertColor(line.color))
                : line;
          }).toList(),
        );
        sketchJson = jsonEncode(sketch.toJson());
      }
      content = base64Encode(utf8.encode(sketchJson));
      //print(base64Decode(imgData));
    }
    // Check if the note is a drawing or text and create the note accordingly
    if (_isDrawing) {
      newNote = Note(
        id: widget.note?.id ?? DateTime.now().toString(),
        title: _titleController.text,
        content: content,
        date: DateTime.now(),
        isDrawing: _isDrawing,
        taskId: _taskId,
        noteClassId: _selectedNoteClassId,
        imageData: imgData,
      );
      print(newNote.imageData);
    } else {
      newNote = Note(
        id: widget.note?.id ?? DateTime.now().toString(),
        title: _titleController.text,
        content: _descriptionController.text,
        date: DateTime.now(),
        isDrawing: _isDrawing,
        taskId: _taskId,
        noteClassId: _selectedNoteClassId,
      );
    }
    if (mounted) {
      Navigator.of(context).pop(newNote);
    }
    print('Note saved');
  }

  /// Load the drawing from a base64 string and invert colors if needed
  void _loadDrawingFromBase64(String base64String) {
    try {
      final String sketchJson = utf8.decode(base64.decode(base64String));
      final Map<String, dynamic> sketchMap = jsonDecode(sketchJson);
      Sketch sketch = Sketch.fromJson(sketchMap);

      if (widget.isDarkMode) {
        sketch = sketch.copyWith(
          lines: sketch.lines.map((line) {
            return _shouldInvert(line.color)
                ? line.copyWith(color: _invertColor(line.color))
                : line;
          }).toList(),
        );
      }

      _drawingController.setSketch(sketch: sketch);
    } catch (e) {
      print('Error loading and inverting drawing: $e');
    }
  }

  // check if the color is black or white
  bool _shouldInvert(int color) {
    int r = (color >> 16) & 0xFF;
    int g = (color >> 8) & 0xFF;
    int b = color & 0xFF;

    return (r == 0 && g == 0 && b == 0) || (r == 255 && g == 255 && b == 255);
  }

  // invert color function for black and white
  int _invertColor(int color) {
    int a = (color >> 24) & 0xFF;
    int r = (color >> 16) & 0xFF;
    int g = (color >> 8) & 0xFF;
    int b = color & 0xFF;

    if (r == 0 && g == 0 && b == 0) {
      r = g = b = 255;
    } else if (r == 255 && g == 255 && b == 255) {
      r = g = b = 0;
    }

    return (a << 24) | (r << 16) | (g << 8) | b;
  }

  // Show a dialog to select the note type (text or drawing)
  void _showNoteTypeDialog() async {
    bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (context) => Stack(
        children: [
          // Blurred Background
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
            child: Container(color: Colors.black.withValues()), // Dark overlay
          ),

          // Dialog Box
          AlertDialog(
            //backgroundColor: Colors.white.withValues(), // Slight transparency
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)), // Rounded corners
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.of(context).pop(); // Go back one screen
                    Navigator.of(context).pop(); // Go back another screen
                  },
                ),
                Text(
                  "Note Type",
                  style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                      fontSize: 32), // Make text bigger
                ),
                SizedBox(width: 48), // To balance layout
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false), // Text Note
                child: Text(
                  "Text",
                  style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                      fontSize: 24),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true), // Drawing Note
                child: Text(
                  "Sketch",
                  style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                      fontSize: 24),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (result != null) {
      setState(() {
        _isDrawing = result;
      });
    }
  }

  // void _toggleDrawingMode() {
  //   setState(() {
  //     _isDrawing = !_isDrawing;
  //     strokeColor = widget.isDarkMode ? Colors.white : Colors.black;
  //     _drawingController.setColor(strokeColor);
  //   });
  // }

  void _openTranslationScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TranslationScreen()),
    );
  }

  Future<void> _translateText() async {
    final String textToTranslate = _descriptionController.text.trim();

    if (textToTranslate.isEmpty) {
      return;
    }

    setState(() {
      _isTranslating = true;
    });

    try {
      final apiService = TranslationApiService();
      final detectedLanguageAbbreviation =
          await apiService.detectLanguage(text: textToTranslate);

      final translation = await apiService.translateText(
        text: textToTranslate,
        from: detectedLanguageAbbreviation,
        to: _selectedLanguage,
      );

      setState(() {
        _descriptionController.text +=
            translation; // Update note content directly
      });
    } catch (e) {
      print("Translation error: $e");
    } finally {
      setState(() {
        _isTranslating = false;
      });
    }
  }

  // Initialize speech recognition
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

  // Start listening for speech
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

  // Stop listening manually
  void _stopListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
      });
      _finalizeSpeech(); // Append speech when stopping
    }
  }

  // Store recognized words temporarily
  void _processSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _currentSpeech = result.recognizedWords;
    });
  }

  // Append recognized speech to the note's content
  void _finalizeSpeech() {
    if (_currentSpeech.isNotEmpty) {
      setState(() {
        _descriptionController.text += " $_currentSpeech"; // Append text
        _currentSpeech = ""; // Reset after appending
      });
    }
  }

  // Share the note content or drawing
  void _shareNote() async {
    String title = _titleController.text.trim();
    String content = _descriptionController.text.trim();

    if (title.isEmpty && content.isEmpty) return;

    String noteText = title.isNotEmpty ? "$title\n\n$content" : content;
    if (!_isDrawing) {
      Share.share(noteText);
    } else {
      final image = await _drawingController.renderImage();
      final flippedImage =
          img.flipVertical(img.decodeImage(image.buffer.asUint8List())!);
      final flippedBytes = Uint8List.fromList(img.encodePng(flippedImage));
      //final invertedBytes = _invertImageColors(flippedBytes);
      if (Theme.of(context).brightness == Brightness.dark) {
        final invertedBytes = _invertBlackWhiteImage(flippedBytes);
        Share.shareXFiles(
            [XFile.fromData(invertedBytes, mimeType: 'image/jpeg')]);
      } else {
        Share.shareXFiles(
            [XFile.fromData(flippedBytes, mimeType: 'image/jpeg')]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildNoteDetailsScaffold();
  }

  // Build the main scaffold for the note details screen
  Widget _buildNoteDetailsScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note?.title ?? 'New Note'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            // check if the note content has changed
            if ((widget.note?.content != _descriptionController.text) &&
                _descriptionController.text.isNotEmpty) {
              _saveNote(); // Save the note before exiting
            } else if ((widget.note?.isDrawing == true || _isDrawing) &&
                _drawingController.currentSketch.lines.isNotEmpty) {
              if (widget.note?.content !=
                  jsonEncode(_drawingController.currentSketch.toJson())) {
                _saveNote();
              }
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Note',
            onPressed: _shareNote,
          ),
          Visibility(
            visible: !_isDrawing,
            child: IconButton(
              icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
              tooltip: _isListening ? 'Stop Listening' : 'Start Listening',
              onPressed: _isListening ? _stopListening : _startListening,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Title field
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),

            // Category Dropdown
            DropdownButtonFormField<String>(
              value: _selectedNoteClassId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: builtInClasses(context).map((noteClass) {
                return DropdownMenuItem<String>(
                  value: noteClass.id,
                  child: Text(noteClass.name),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedNoteClassId = value!;
                });
              },
            ),
            const SizedBox(height: 10),
            Visibility(
              visible: _isDrawing || (widget.note?.isDrawing == true),
              child: _buildControls(),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.vertical,
                child: _isDrawing
                    ? Container(
                        width: double.infinity,
                        height: 750,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                        ),
                        child: Scribble(
                          notifier: _drawingController,
                          drawPen: true,
                          drawEraser: true,
                        ),
                      )
                    : TextField(
                        controller: _descriptionController,
                        textInputAction: TextInputAction.newline,
                        keyboardType: TextInputType.multiline,
                        minLines: 20,
                        maxLines: null,
                        decoration: const InputDecoration(
                          labelText: '',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Visibility(
                  visible: !_isDrawing,
                  child: Expanded(
                    child: DropdownButton<String>(
                      value: _selectedLanguage,
                      isExpanded: true,
                      items: _languages.entries.map((entry) {
                        return DropdownMenuItem(
                          value: entry.value,
                          child: Text(entry.key),
                        );
                      }).toList(),
                      onChanged: _isDrawing
                          ? null // Disable if in drawing mode
                          : (value) {
                              setState(() {
                                _selectedLanguage = value!;
                              });
                            },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Visibility(
                  visible: !_isDrawing,
                  child: ElevatedButton(
                    onPressed: _isDrawing
                        ? null
                        : _translateText, // Disable if in drawing mode
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDrawing
                          ? Colors.grey
                          : Colors.blue, // Greyed out if disabled
                    ),
                    child: _isTranslating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                                CircularProgressIndicator(color: Colors.white),
                          )
                        : const Text('Translate'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Build the controls for the drawing mode
  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      color: Colors.grey[200],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(
              _isScrollMode ? Icons.pan_tool : Icons.edit,
              color: widget.isDarkMode ? Colors.black : null,
            ),
            onPressed: () {
              setState(() {
                // set state for scroll mode
                _isScrollMode = !_isScrollMode;
                _drawingController.setAllowedPointersMode(
                  _isScrollMode
                      ? ScribblePointerMode.penOnly
                      : ScribblePointerMode.all,
                );
                if (Theme.of(context).brightness == Brightness.dark) {
                  _drawingController.setColor(
                    widget.isDarkMode ? Colors.white : Colors.black,
                  );
                }
              });
            },
          ),
          IconButton(
            // Undo button
            icon: Icon(Icons.undo,
                color: widget.isDarkMode ? Colors.black : null),
            onPressed: () => _drawingController.undo(),
          ),
          IconButton(
            // Redo button
            icon: Icon(Icons.redo,
                color: widget.isDarkMode ? Colors.black : null),
            onPressed: () => _drawingController.redo(),
          ),
          IconButton(
            // Eraser button
            icon: Icon(_isEraser ? Icons.create : Icons.clear,
                color: widget.isDarkMode ? Colors.black : null),
            onPressed: () {
              setState(() {
                _isEraser = !_isEraser;
                if (_isEraser) {
                  _drawingController.setEraser();
                } else {
                  _drawingController.setColor(
                      widget.isDarkMode ? Colors.white : Colors.black);
                }
              });
            },
          ),
          DropdownButton<double>(
            value: strokeWidth,
            items: [2.0, 5.0, 10.0, 15.0]
                .map((size) => DropdownMenuItem(
                      value: size,
                      child: Container(
                        color: widget.isDarkMode ? Colors.white : Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          "$size",
                          style: TextStyle(
                            color:
                                widget.isDarkMode ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  strokeWidth = value;
                  _drawingController.setStrokeWidth(strokeWidth);
                });
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.color_lens, color: strokeColor),
            onPressed: () async {
              Color? pickedColor = await _pickColor(context);
              if (pickedColor != null) {
                setState(() {
                  strokeColor = pickedColor;
                  _drawingController.setColor(strokeColor);
                });
              }
            },
          ),
        ],
      ),
    );
  }

  /// Show a color picker dialog and return the selected color
  Future<Color?> _pickColor(BuildContext context) async {
    return showDialog<Color>(
      context: context,
      builder: (context) => AlertDialog(
        content: Wrap(
          spacing: 5,
          children: [
            _colorOption(widget.isDarkMode ? Colors.white : Colors.black),
            _colorOption(Colors.red),
            _colorOption(Colors.blue),
            _colorOption(Colors.green),
            _colorOption(Colors.orange),
            _colorOption(Colors.purple),
            _colorOption(Colors.pink),
            _colorOption(Colors.teal),
            _colorOption(Colors.yellow),
            _colorOption(Colors.grey),
            _colorOption(Colors.brown),
            _colorOption(Colors.indigo),
            _colorOption(Colors.cyan),
            _colorOption(Colors.lime),
            _colorOption(Colors.purple),
          ],
        ),
      ),
    );
  }

  // widget for color option for drawings
  Widget _colorOption(Color color) {
    return GestureDetector(
      onTap: () => Navigator.pop(context, color),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black, width: 1),
        ),
      ),
    );
  }

  // void _scrollToBottom() {
  //   Future.delayed(const Duration(milliseconds: 100), () {
  //     _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  //   });
  // }
}
