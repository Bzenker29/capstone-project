import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Chat screen sends a message and displays the response', (WidgetTester tester) async {
    // Mock message handler simulating a backend response
    Future<String> fakeSendMessage(String message, {bool isTaskBreakdown = false}) async {
      return 'This is a fake AI response to "$message"';
    }

    // Build the ChatScreen widget with a mock message handler
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatScreen(sendAI: fakeSendMessage),
        ),
      ),
    );

    // Find the input field and enter a message
    final inputField = find.byType(TextFormField);
    expect(inputField, findsOneWidget);
    await tester.enterText(inputField, 'Hello');
    await tester.pump();

    // Tap the send button
    final sendButton = find.byIcon(Icons.send);
    expect(sendButton, findsOneWidget);
    await tester.tap(sendButton);
    await tester.pump(); // triggers async response
    await tester.pumpAndSettle(); // wait for response to appear

    // Verify the response was rendered
    expect(find.textContaining('This is a fake AI response'), findsOneWidget);
  });
}

/// A basic chat screen with message input and display area.
/// Accepts an injected `sendAI` function for message handling.
class ChatScreen extends StatefulWidget {
  final Future<String> Function(String message, {bool isTaskBreakdown}) sendAI;

  const ChatScreen({Key? key, required this.sendAI}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> messages = [];

  /// Sends the current input message and appends the response to the message list.
  void _sendMessage() async {
    final input = _controller.text;
    if (input.isEmpty) return;

    final response = await widget.sendAI(input);
    setState(() {
      messages.add(response);
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Message display area
        Expanded(
          child: ListView(
            children: messages.map((msg) => Text(msg)).toList(),
          ),
        ),
        // Input field with send button
        Row(
          children: [
            Expanded(
              child: TextFormField(controller: _controller),
            ),
            IconButton(
              icon: Icon(Icons.send),
              onPressed: _sendMessage,
            )
          ],
        ),
      ],
    );
  }
}
