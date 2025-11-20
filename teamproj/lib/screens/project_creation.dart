// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teamproj/services/AI_service.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:teamproj/screens/project_details.dart';

class ProjectCreationScreen extends StatefulWidget {
  @override
  _ProjectCreationScreenState createState() => _ProjectCreationScreenState();
}

class Subtask {
  final String title;
  final String description;
  final int daysBeforeDeadline;

  Subtask(
      {required this.title,
      required this.description,
      required this.daysBeforeDeadline});
}

class _ProjectCreationScreenState extends State<ProjectCreationScreen> {
  final TextEditingController _nameController = TextEditingController();
  DateTime? _selectedDeadline;
  List<Subtask> _generatedSubtasks = [];
  bool _projectSaved = false;
  bool _isLoading = false;

  void _selectDeadline() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDeadline = pickedDate;
      });
    }
  }

  // create AI generated project popup
  void _showAIPopup() async {
    TextEditingController aiInputController = TextEditingController();
    DateTime? aiPopupDeadline = _selectedDeadline;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('AI Project Assistant'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // get project description from user
                  const Text('Enter the overall goal of your project:'),
                  TextField(
                    controller: aiInputController,
                    decoration: const InputDecoration(
                        hintText: 'e.g., Build a portfolio website'),
                        maxLines: null,
                  ),

                  const SizedBox(height: 16),
                  // get anticipated deadline from user
                  const Text('Select a deadline for the project:'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        aiPopupDeadline == null
                            ? 'No deadline selected'
                            : 'Deadline: ${aiPopupDeadline != null ? DateFormat('yyyy-MM-dd').format(aiPopupDeadline!) : 'N/A'}',
                        style: const TextStyle(fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2100),
                          );
                          if (pickedDate != null) {
                            setState(() {
                              aiPopupDeadline = pickedDate;
                            });
                          }
                        },
                        child: Text(
                          'Pick Deadline',
                          style: TextStyle(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white
                                    : Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                ),
                // send user input to AI service
                ElevatedButton(
                  onPressed: () {
                    String input = aiInputController.text.trim();
                    if (input.isNotEmpty && aiPopupDeadline != null) {
                      Navigator.of(context).pop({
                        'message': input,
                        'deadline': aiPopupDeadline,
                      });
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Please enter a goal and select a deadline.')),
                      );
                    }
                  },
                  child: const Text('Generate Tasks'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      final message = result['message'] as String;
      final deadline = result['deadline'] as DateTime;
      setState(() => _selectedDeadline = deadline);
      await _generateTasksWithAI(message, deadline);
    }
  }

  // recieve AI generated tasks and parse into subtasks
  Future<void> _generateTasksWithAI(String message, DateTime deadline) async {
    setState(() => _isLoading = true);
    try {
      final response = await sendMessageToAI(message,
          isTaskBreakdown: true, deadline: deadline);
      // pasrse AI response
      List<Subtask> subtasks = [];
      final pattern = RegExp(
          r"Title:\s*(.+?)\s*Description:\s*(.+?)\s*Due:\s*(\d+)",
          dotAll: true);
      // match title, description, and due date
      for (final match in pattern.allMatches(response)) {
        final title = match.group(1)?.trim() ?? '';
        final desc = match.group(2)?.trim() ?? '';
        final daysBefore = int.tryParse(match.group(3) ?? '') ?? 0;

        if (title.isNotEmpty) {
          subtasks.add(Subtask(
              title: title, description: desc, daysBeforeDeadline: daysBefore));
        }
      }

      setState(() {
        _generatedSubtasks = subtasks;
        _isLoading = false;
      });
    } catch (e) {
      print("AI generation failed: $e");
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to generate tasks.')),
      );
    }
  }

  // save porject to Firestore
  void _saveProject() async {
    if (_projectSaved ||
        _nameController.text.isEmpty ||
        _selectedDeadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project name and deadline are required')),
      );
      return;
    }

    setState(() => _projectSaved = true);

    final newProjectRef = FirestoreService().getProjectsCollection().doc();
    final newProject = Project(
      id: newProjectRef.id,
      name: _nameController.text,
      deadline: _selectedDeadline!,
      // subtasks: _generatedSubtasks.map((e) => e.title).toList(),
    );
    await newProjectRef.set(newProject.toJson());

    // progress tracking
    await FirestoreService().incrementUserField('totalProjectsCreated');

    for (var sub in _generatedSubtasks) {
      // get subtask due date from AI suggested days before project deadline
      final subtaskDueDate =
          _selectedDeadline!.subtract(Duration(days: sub.daysBeforeDeadline));
      final newTaskRef = FirestoreService().getTasksCollection().doc();
      final newTask = Task(
        id: newTaskRef.id,
        title: sub.title,
        description: sub.description,
        dueDate: subtaskDueDate,
        completed: false,
        projectId: newProjectRef.id,
      );
      await newTaskRef.set(newTask.toJson());
    }

    final projectDoc = await newProjectRef.get();
    if (!projectDoc.exists) {
      setState(() => _projectSaved = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Project could not be loaded!')),
      );
      return;
    }

    final fetchedProject = Project.fromJson(
        projectDoc.data() as Map<String, dynamic>, projectDoc.id);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
          builder: (context) => ProjectDetailsScreen(project: fetchedProject)),
    );
  }

  // screen build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Project')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Project Name'),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedDeadline == null
                        ? 'No deadline selected'
                        : 'Deadline: ${DateFormat('yyyy-MM-dd').format(_selectedDeadline!)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  TextButton(
                    onPressed: _selectDeadline,
                    child: Text(
                      'Select Deadline',
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'If you wish to use AI to generate subtasks, please click the button below.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),

              const Text(
                'Disclaimer: AI-generated subtasks are suggestions. Please review and adjust them to fit your specific needs.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.redAccent,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // AI Button
              _buildGradientButton(
                label: 'Generate My Subtasks with AI',
                icon: Icons.auto_fix_high,
                onPressed: _showAIPopup,
              ),

              const SizedBox(height: 20),
              _isLoading
                  ? const CircularProgressIndicator()
                  : _generatedSubtasks.isNotEmpty
                      ? ListView.builder(
                          itemCount: _generatedSubtasks.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            final subtask = _generatedSubtasks[index];
                            final dueDate = _selectedDeadline?.subtract(
                                Duration(days: subtask.daysBeforeDeadline));
                            return ListTile(
                              leading: const Icon(Icons.task),
                              title: Text(subtask.title),
                              subtitle: Text(
                                '${subtask.description} (Due ${dueDate != null ? DateFormat('yyyy-MM-dd').format(dueDate) : 'N/A'})',
                              ),
                            );
                          },
                        )
                      : const SizedBox(height: 10),

              const SizedBox(height: 20),
              const Text(
                'Click save to adjust your project and create subtasks.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 10),

              // Save Button
              _buildGradientButton(
                label: 'Save Project',
                icon: Icons.save,
                onPressed: _saveProject,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildGradientButton({
  required String label,
  required IconData icon,
  required VoidCallback onPressed,
}) {
  return InkWell(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(30),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.blueAccent, Colors.indigoAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    ),
  );
}
