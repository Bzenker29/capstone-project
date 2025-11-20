import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:intl/intl.dart';
import 'package:teamproj/constants.dart';
import 'package:teamproj/services/AI_service.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:teamproj/screens/project_details.dart';

final model = GenerativeModel(
  model: 'gemini-2.0-flash-exp',
  apiKey: AppConfig.chatApiKey,
  generationConfig: GenerationConfig(
    temperature: 1,
    topK: 40,
    topP: 0.95,
    maxOutputTokens: 8192,
    responseMimeType: 'text/plain',
  ),
);

Future<String> sendMessageToAI(String message, {bool isTaskBreakdown = false, DateTime? deadline}) async {
  try {
    final formattedDeadline = deadline != null ? DateFormat('yyyy-MM-dd').format(deadline) : 'Not specified';

    final content = [
      Content.text(
        isTaskBreakdown
            ? "You are an expert project planner. Given the following project title and a deadline, break the project into only clear, actionable, and relevant tasks. For each task, include:\n\n1. Task title\n2. A one-line description\n3. Number of days before the deadline by which it should be completed.\n\nReturn in this format:\n\nTitle: <Task Title>\nDescription: <Short Description>\nDue: <Days Before Deadline>\n\nProject Title: \"$message\"\nDeadline: $formattedDeadline"
            : message,
      )
    ];

    final response = await model.generateContent(content).timeout(
      const Duration(seconds: 60),
      onTimeout: () => throw TimeoutException("AI response took too long."),
    );

    if (response.text == null || response.text!.trim().isEmpty) {
      throw Exception("AI returned an empty response.");
    }

    print("AI RESPONSE: ${response.text}");
    return response.text!;
  } catch (e) {
    print("ERROR: AI request failed - $e");
    return "ERROR: $e";
  }
}

// AI created subtasks
class SubtaskGen {
  final String title;
  final String description;
  final int daysBeforeDeadline;

  SubtaskGen({
    required this.title,
    required this.description,
    required this.daysBeforeDeadline,
  });
}

