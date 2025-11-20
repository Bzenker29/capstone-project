import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/services/note_management.dart';
import 'package:teamproj/screens/note_details.dart';
import 'package:teamproj/widgets/add_note_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class TaskDetailsScreen extends StatefulWidget {
  final Task task;

  const TaskDetailsScreen({Key? key, required this.task}) : super(key: key);

  @override
  _TaskDetailsScreenState createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late DateTime _dueDate;
  late Task _task;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description);
    _dueDate = widget.task.dueDate;
    _task = widget.task;
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) {
      setState(() {
        _dueDate = pickedDate;
      });
    }
  }

  void _deleteTask() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: const Text('Are you sure you want to delete this task?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                // Dispatch the delete event
                context.read<TaskBloc>().add(DeleteTask(widget.task.id));
                Navigator.of(dialogContext).pop(); // Close the dialog
                Navigator.of(context).pop(); // Return to the previous screen
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _saveChanges() {
    final updatedTask = Task(
      id: widget.task.id,
      title: _titleController.text,
      description: _descriptionController.text,
      dueDate: _dueDate,
      completed: widget.task.completed,
      projectId: widget.task.projectId,
    );
    Navigator.of(context).pop(updatedTask);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.black // Blue background for dark mode
          : const Color(0xFFF2F2F2), // Off-white background for light mode
      appBar: AppBar(
        title: Text(widget.task.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
                maxLines: null,
                keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Due Date: ${DateFormat('yyyy-MM-dd').format(_dueDate)}'),
                TextButton(
                  onPressed: _selectDate,
                  child: Text(
                    'Select Date',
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
            ElevatedButton(
              onPressed: _saveChanges,
              child: Text(
                'Save Changes',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),

            const SizedBox(height: 20),
            Builder(
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;

                if (_task.noteId == null) {
                  return ElevatedButton.icon(
                    icon: Icon(
                      Icons.note_add_outlined,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                    label: Text(
                      'Add Note',
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),

                    onPressed: () async {
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      final Note? result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NoteDetailsScreen(
                            note: null,
                            initTitle:
                                'Notes for ${_task.title}', // pass task title
                            isDarkMode: isDark,
                            taskId: _task.id,
                          ),
                        ),
                      );

                      if (result != null) {
                        final userId = FirebaseAuth.instance.currentUser!.uid;

                        final notesCollection = FirebaseFirestore.instance
                            .collection('users')
                            .doc(userId)
                            .collection('notes');

                        await notesCollection
                            .doc(result.id)
                            .set(result.toJson());

                        // update the task to link the noteId
                        context
                            .read<TaskBloc>()
                            .add(AddNoteToTask(_task.id, result.id));

                        // fetch updated task and update state
                        final taskDoc = await FirebaseFirestore.instance
                            .collection('users')
                            .doc(userId)
                            .collection('tasks')
                            .doc(_task.id)
                            .get();

                        if (taskDoc.exists) {
                          final updatedTask =
                              Task.fromJson(taskDoc.data()!, taskDoc.id);
                          setState(() {
                            _task = updatedTask;
                          });
                        }
                      }
                    },
                  );
                } else {
                  // retrieve note from Firestore based on note ID
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .collection('notes')
                        .doc(_task.noteId!)
                        .get(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const CircularProgressIndicator();
                      }

                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return const Text("Linked note not found.");
                      }

                      final data =
                          snapshot.data!.data() as Map<String, dynamic>;
                      final note = Note(
                        id: snapshot.data!.id,
                        title: data['title'] ?? '',
                        content: data['content'] ?? '',
                        date: DateTime.parse(data['date']),
                        isDrawing: data['isDrawing'] ?? false,
                        noteClassId: data['noteClassId'] ?? 'other',
                        taskId: data['taskId'],
                      );

                      return ElevatedButton.icon(
                        icon: const Icon(Icons.sticky_note_2_outlined),
                        label: const Text('Go to Linked Note'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NoteDetailsScreen(
                                note: note,
                                isDarkMode: isDark,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                }
              },
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: _deleteTask,
              child: Text(
                'Delete Task',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold, // Make the text bold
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
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}
