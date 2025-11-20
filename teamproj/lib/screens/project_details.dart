import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/services/project_service.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/screens/task_details.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:intl/intl.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final Project project;

  const ProjectDetailsScreen({Key? key, required this.project}) : super(key: key);

  @override
  _ProjectDetailsScreenState createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  String? _imageUrl;
  late Project _project;
  bool _aiTasksAdded = false;

  final List<String> stockBackgrounds = [
    'assets/backgrounds/proj_back1.png',
    'assets/backgrounds/proj_back2.png',
    'assets/backgrounds/proj_back3.png',
    'assets/backgrounds/proj_back4.png',
    'assets/backgrounds/proj_back5.png',
    'assets/backgrounds/proj_back6.png',
    'assets/backgrounds/proj_back7.png',
    'assets/backgrounds/proj_back8.png',
  ];

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _imageUrl = widget.project.imageUrl;
    print('DEBUG: ProjectDetailsScreen loaded with projectId: ${widget.project.id}');

    // Automatically add AI-generated subtasks if they exist.
    if (_project.subtasks.isNotEmpty && !_aiTasksAdded) {
      _addAITasks(_project.subtasks);
      _aiTasksAdded = true;
    }
  }

  // precache already selected image to reduce image loading times
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_imageUrl != null && _imageUrl!.isNotEmpty) {
      final imageProvider = _imageUrl!.startsWith('http')
          ? NetworkImage(_imageUrl!)
         : AssetImage(_imageUrl!) as ImageProvider;
      precacheImage(imageProvider, context);
    }
  }

  // Automatically dispatch an AddTask event for each AI-generated subtask.
  void _addAITasks(List<String> aiTaskTitles) {
    for (String title in aiTaskTitles) {
      final newTaskRef = FirestoreService().getTasksCollection().doc();
      final newTask = Task(
        id: newTaskRef.id,
        title: title,
        description: '',
        dueDate: widget.project.deadline,
        completed: false,
        projectId: widget.project.id,
      );
      context.read<TaskBloc>().add(AddTask(newTask));
    }
  }



  Future<void> _removeSubtask(int index) async {
    List<String> updatedSubtasks = List<String>.from(_project.subtasks);
    updatedSubtasks.removeAt(index);

    final FirestoreService _firestoreService = FirestoreService();
    await _firestoreService.updateProjectSubtasks(_project.id, updatedSubtasks);

    setState(() {
      _project = Project(
        id: _project.id,
        name: _project.name,
        deadline: _project.deadline,
        imageUrl: _project.imageUrl,
        subtasks: updatedSubtasks,
      );
    });
  }

  void _saveProject() {
    final updatedProject = Project(
      id: widget.project.id,
      name: widget.project.name,
      deadline: widget.project.deadline,
      imageUrl: _imageUrl,
    );

    context.read<ProjectBloc>().add(UpdateProject(updatedProject));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project saved successfully!')),
    );

    Navigator.of(context).pop();
  }

  void _deleteProject() async {
    // Delete all associated subtasks
    final tasksSnapshot = await FirestoreService()
        .getTasksCollection()
        .where('projectId', isEqualTo: widget.project.id)
        .get();

    for (var doc in tasksSnapshot.docs) {
      await doc.reference.delete();
    }

    // Delete the project
    context.read<ProjectBloc>().add(DeleteProject(widget.project.id));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project and associated subtasks deleted successfully!')),
    );

    Navigator.of(context).pop();
  }

  // Function to show a dialog with stock backgrounds for selection.
  void _showBackgroundSelector() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Select Background"),
          content: Container(
            width: double.maxFinite,
            child: GridView.builder(
              shrinkWrap: true,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
              itemCount: stockBackgrounds.length,
              itemBuilder: (BuildContext context, int index) {
                final imagePath = stockBackgrounds[index];
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _imageUrl = imagePath;
                    });
                    Navigator.of(context).pop();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Image.asset(imagePath, fit: BoxFit.cover),
                  ),
                );
              },
            ),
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

            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                                    Stack(
                    children: [
                      _imageUrl != null && _imageUrl!.isNotEmpty
                          ? (_imageUrl!.startsWith('http')
                              ? Image.network(
                                  _imageUrl!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Image.asset(
                                  _imageUrl!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ))
                          : Image.asset(
                              'assets/backgrounds/proj_back1.png',
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton(
                          icon: Icon(
                            Icons.edit,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.white
                                : Colors.black,
                          ),
                          onPressed: _showBackgroundSelector,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Due ${DateFormat('MM/dd').format(widget.project.deadline)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtasks', style: TextStyle(fontSize: 18)),
                      ElevatedButton(
                        onPressed: () => _showAddTaskDialog(context, widget.project),
                        child: const Text('Add a subtask'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Task list
             BlocBuilder<TaskBloc, TaskState>(
              builder: (context, state) {
                if (state is TasksLoaded) {
                  final projectTasks = state.tasks
                      .where((task) => task.projectId == widget.project.id)
                      .toList();
                  final completedTasks = projectTasks.where((task) => task.completed).length;
                  final progress = projectTasks.isNotEmpty ? completedTasks / projectTasks.length : 0.0;

                  return Column(
                    children: [
                      // Display subtasks list or an empty message
                      projectTasks.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text('No subtasks available.'),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: projectTasks.length,
                              itemBuilder: (context, index) {
                                final task = projectTasks[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                                  child: ListTile(
                                    title: Text(
                                      task.title,
                                      style: TextStyle(
                                        decoration: task.completed ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                    subtitle: Text(
                                      task.description,
                                      style: TextStyle(
                                        decoration: task.completed ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                    onTap: () async {
                                      final updatedTask = await Navigator.push<Task>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TaskDetailsScreen(task: task),
                                        ),
                                      );

                                      // Send update event if a new task is returned
                                      if (updatedTask != null) {
                                        context.read<TaskBloc>().add(UpdateTask(updatedTask));
                                      }
                                    },
                                    trailing: const Icon(Icons.arrow_forward_ios),
                                  ),
                                );
                              },
                            ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: progress,
                                backgroundColor: Colors.grey[300],
                                color: Colors.green,
                              ),
                              const SizedBox(height: 4),
                              Text('${(progress * 100).toStringAsFixed(0)}% Complete'),
                            ],
                          ),
                        ),                      
                        Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ElevatedButton(
                              onPressed: _saveProject,
                              child: Text(
                                'Save Project',
                                style: TextStyle(
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white
                                      : Colors.black,
                                ),
                              ),

                            ),
                            ElevatedButton(
                              onPressed: _deleteProject,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              child: Text(
                                'Delete Project',
                                style: TextStyle(
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white
                                      : Colors.black,
                                ),
                              ),

                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                } else {
                  // Show a spinner if tasks are not yet loaded.
                  return const Center(child: CircularProgressIndicator());
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}


Future<void> _showAddTaskDialog(BuildContext context, Project project) async {
  await showDialog(
    context: context,
    builder: (context) {
      return AddTaskDialog(
        onTaskAdded: (Task newTask) {
          context.read<TaskBloc>().add(AddTask(newTask));
        },
        project: project,
      );
    },
  );
}



class AddTaskDialog extends StatefulWidget {
  final Function(Task) onTaskAdded;
  final Project project;

  const AddTaskDialog({Key? key, required this.onTaskAdded, required this.project}) : super(key: key);

  @override
  _AddTaskDialogState createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _selectedDate;

  // Method to handle date selection
  void _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a subtask'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedDate == null
                    ? 'No date selected'
                    : 'Due Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}',
                style: const TextStyle(fontSize: 16),
              ),
              TextButton(
                onPressed: _selectDate,
                child: const Text('Select Date'),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(), // Close dialog
          child: Text(
            'Cancel',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),

        ),
        TextButton(
          onPressed: () {
            if (_titleController.text.isNotEmpty &&
                _descriptionController.text.isNotEmpty &&
                _selectedDate != null) {
              final newTask = Task(
                id: DateTime.now().toString(),
                title: _titleController.text,
                description: _descriptionController.text,
                dueDate: _selectedDate!,
                projectId: widget.project.id,
                completed: false, // Default to false
              );

              widget.onTaskAdded(newTask); // Use callback to add task
              Navigator.of(context).pop(); // Close the dialog
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please fill all fields')),
              );
            }
          },
          child: Text(
            'Save',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),

        ),
      ],
    );
  }
}
