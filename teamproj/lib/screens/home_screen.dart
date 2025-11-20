import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teamproj/models/notes.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/models/event.dart';
import 'package:teamproj/models/project.dart';

import 'package:teamproj/services/note_management.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/services/project_service.dart';
import 'package:teamproj/services/streak_service.dart'; // Import the streak service
import 'package:teamproj/services/firestore_services.dart'; // Import the Firestore service
import 'package:teamproj/services/event_management.dart'; // Import the event management service
import 'package:teamproj/services/notification_service.dart';

import 'notes_screen.dart';
import 'leaderboard_screen.dart';
import 'calendar_screen.dart';
import 'timer_screen.dart';
import 'task_details.dart';
import 'settings_screen.dart';
import '../services/AI_service.dart' hide ProjectCreationScreen;
import 'project_details.dart';
import 'project_creation.dart';
import 'project_screen.dart';
import 'package:teamproj/widgets/bottom_navigation_bar.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late FirebaseMessaging _messaging;
  late StreakService _streakService;
  late TasksRepository _tasksRepository; // Add streak service

  Future<String> _getSelectedAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_avatar') ?? 'assets/avatars/fox.png';
  }

  @override
  void initState() {
    super.initState();

    /// NotificationService.showNotification("Title", "Message"); // Test notification
    // Initialize Firebase Messaging
    _messaging = FirebaseMessaging.instance;

    // Configure notification handling
    //_configureFirebaseListeners();

    // Initialize streak service and check email
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      _streakService = StreakService(userId: currentUser.uid);
      _checkStreak();
      _syncEmailToFirestore(currentUser);
    }
    // Initialize TasksRepository
    // _tasksRepository = TasksRepository(
    //   FirestoreService(),
    //   FlutterLocalNotificationsPlugin(),
    // );
    
    // check updated email
  }

  // check for updated email
  Future<void> _syncEmailToFirestore(User currentUser) async {
  try {
    await currentUser.reload();
    final updatedUser = FirebaseAuth.instance.currentUser;
    final currentEmail = updatedUser?.email;
    final userId = updatedUser?.uid;

    if (userId != null && currentEmail != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      final firestoreEmail = (doc.data()?['email'] ?? '') as String;

      if (firestoreEmail != currentEmail) {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'email': currentEmail,
        });
        print('Firestore email updated to $currentEmail');
      }
    }
  } catch (e) {
    print('Failed to sync email with Firestore: $e');
  }
}


  // void _configureFirebaseListeners() {
  //   FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  //     RemoteNotification? notification = message.notification;
  //     AndroidNotification? android = message.notification?.android;
  //     if (notification != null && android != null) {
  //       _showNotification(notification.title, notification.body);
  //     }
  //   });
  //   // Background and terminated state handling
  //   FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
  //     // Handle navigation or other actions based on message data
  //     if (message.data.containsKey('screen')) {
  //       _navigateToScreen(message.data['screen']);
  //     }
  //   });
  // }

  void _navigateToScreen(String screen) {
    // Navigate to a specific screen based on notification data
    if (screen == 'tasks') {
      Navigator.pushNamed(context, '/tasks');
    } else if (screen == 'notes') {
      Navigator.pushNamed(context, '/notes');
    }
  }

  // New Functionality: Hot Streak
  Future<void> _checkStreak() async {
    final int streak = await _streakService.updateStreak();
    if (streak > 0) {
      _showStreakPopup(streak);
    }
  }

  void _showStreakPopup(int streak) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    // Check if popup was already shown
    bool hasShownPopup = prefs.getBool('streak_popup_shown') ?? false;
    if (hasShownPopup) return; // Exit if already shown
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const SizedBox(width: 8),
            Text('🔥 Day $streak! 🔥'),
          ],
        ),
        content: const Text(
          'Keep your streak going!\nYou’re on fire!',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    // mark as shown
    await prefs.setBool('streak_popup_shown', true);
  }

  // Future<void> _scheduleTestNoti() async { // Test notification scheduling
  //   final testTask = Task(
  //     id: 'test_task_id',
  //     title: 'Test Task',
  //     description: 'This is a test task',
  //     dueDate: DateTime.now()
  //         .add(Duration(seconds: 5)), // Set due date to 1 minute from now
  //     completed: false,
  //   );

  //   try {
  //     await _tasksRepository.scheduleTaskNotification(testTask);
  //     print('Test notification scheduled successfully');
  //   } catch (e) {
  //     print('Failed to schedule test notification: $e');
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final String weekInfo = getCurrentWeekInfo();
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.black // Blue background for dark mode
          : const Color(0xFFF2F2F2), // Off-white background for light mode
      appBar: AppBar(
        automaticallyImplyLeading: false, // Removes back arrow on home screen
        title: Text(
          weekInfo,
          style: TextStyle(
            fontWeight: FontWeight.bold, // Make the title text bold
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white // White text for dark mode
                : Colors.black, // Black text for light mode
          ),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.lightBlue // Blue background for dark mode
            : Colors.blue, // Light blue background for light mode
        actions: [
          IconButton(
              icon: const Icon(Icons.settings),
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white // White icon in dark mode
                  : Colors.black, // Black icon in light mode
              onPressed: () {
                // Navigate to settings screen
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => SettingsScreen(
                            eventsRepository: context.read<EventsRepository>(),
                            tasksRepository: context.read<TasksRepository>(),
                            projectRepository: context.read<ProjectRepository>())));
              },
            ),
          IconButton(
            icon: const Icon(Icons.leaderboard),
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white // White icon for dark mode
                : Colors.black, // Black icon for light mode
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const LeaderboardScreen()),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<TaskBloc, TaskState>(
              builder: (context, state) {
                if (state is TaskLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is TasksLoaded) {
                  if (state.tasks.isEmpty) {
                    return FutureBuilder<String>(
                      future: _getSelectedAvatarPath(),
                      builder: (context, snapshot) {
                        final avatarPath =
                            snapshot.data ?? 'assets/avatars/fox.png';
                        final isDark =
                            Theme.of(context).brightness == Brightness.dark;
                        final bubbleColor =
                            isDark ? const Color(0xFF2C2C2C) : Colors.white;
                        final textColor = isDark ? Colors.white : Colors.black;

                        return Center(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 600),
                            opacity: 1,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Speech Bubble
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 600),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: bubbleColor,
                                    border:
                                        Border.all(color: Colors.grey.shade400),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'No tasks yet, add some below!',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: textColor,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),

                                // Triangle
                                CustomPaint(
                                  size: const Size(20, 10),
                                  painter:
                                      _SpeechBubbleTailPainter(bubbleColor),
                                ),

                                const SizedBox(height: 8),

                                // Avatar with entrance animation
                                TweenAnimationBuilder<double>(
                                  duration: const Duration(milliseconds: 600),
                                  tween: Tween(begin: 0, end: 1),
                                  curve: Curves.easeOutBack,
                                  builder: (context, scale, child) {
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                  child: CircleAvatar(
                                    radius: 50,
                                    backgroundImage: AssetImage(avatarPath),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }
                  return TaskListWidget(
                    onEdit: (task) async {
                      final updatedTask = await Navigator.push<Task>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TaskDetailsScreen(task: task),
                        ),
                      );
                      if (updatedTask != null) {
                        context.read<TaskBloc>().add(UpdateTask(updatedTask));
                      }
                    },
                    onDelete: (taskId) {
                      context.read<TaskBloc>().add(DeleteTask(taskId));
                    },
                  );
                } else if (state is TasksError) {
                  return Center(child: Text(state.message));
                } else {
                  return const Center(child: Text('No tasks!'));
                }
              },
            ),
          ),
          // ElevatedButton(
          //   onPressed: () => _scheduleTestNoti(),
          //   child: Text("Noti"),
          // )
        ],
      ),
          floatingActionButton: FloatingActionButton(
          // Add task, project, event button
          onPressed: () => _showAddOptions(context), 
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.lightBlue
              : Colors.blue,
          child: const Icon(
            Icons.add,
            color: Colors.black,
          ),
        ),
      bottomNavigationBar: CustomBottomNavigationBar(currentIndex: 2),
    );
  }

  String getCurrentWeekInfo() {
  final DateTime now = DateTime.now();

  // Calculate the start of the week (Sunday)
  final DateTime startOfWeek = now.subtract(Duration(days: now.weekday % 7));

  // Calculate the end of the week (Saturday)
  final DateTime endOfWeek = startOfWeek.add(Duration(days: 6));

  // Format both dates as MM/dd
  final String formattedStartDate = DateFormat('MM/dd').format(startOfWeek);
  final String formattedEndDate = DateFormat('MM/dd').format(endOfWeek);

  return 'Week of $formattedStartDate - $formattedEndDate';
}

}

// Task List Widget

class TaskListWidget extends StatelessWidget {
  final Function(Task) onEdit;
  final Function(String) onDelete;

  const TaskListWidget({
    super.key,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // add BlocBuilder to listen to TaskBloc state changes
    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, state) {
        print('BlocBuilder triggered: ${state.runtimeType}');
        if (state is TasksLoaded) {
          final now = DateTime.now();

          final filteredTasks = state.tasks.where((task) {
            // filter out completed tasks past their due date
            return !task.completed || !task.dueDate.isBefore(now);
          }).toList();

          return ListView.builder(
            itemCount: filteredTasks.length,
            itemBuilder: (context, index) {
              final task = filteredTasks[index];
              final bool isOverdue =
                  task.dueDate.isBefore(DateTime.now()) && !task.completed;

              return Dismissible(
                key: ValueKey('${task.id}-${task.completed}'), // update on checkbox
                direction: DismissDirection.horizontal,
                background: _buildDeleteBackground(),
                secondaryBackground: _buildEditBackground(),
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.startToEnd) {
                    context.read<TaskBloc>().add(DeleteTask(task.id));
                    return false;
                  } else if (direction == DismissDirection.endToStart) {
                    onEdit(task);
                    return false;
                  }
                  return false;
                },
                child: ListTile(
                  leading: Checkbox(
                    value: task.completed,
                    onChanged: (bool? newValue) {
                      if (newValue != null) {
                        context.read<TaskBloc>().add(
                              ToggleTaskCompletion(task.id, newValue),
                            );
                      }
                    },
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      decoration: task.completed
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.completed
                          ? Colors.grey
                          : Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${task.description} - Due ${DateFormat('MM-dd').format(task.dueDate)}'),
                      if (isOverdue)
                        const Text(
                          'Overdue',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => onEdit(task),
                ),
              );
            },
          );
        } else if (state is TaskLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is TasksError) {
          return Center(child: Text(state.message));
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }

  Widget _buildDeleteBackground() => Container(
        color: Colors.red,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 16),
        child: const Row(
          children: [
            Icon(Icons.delete, color: Colors.white),
            SizedBox(width: 10),
            Text("Delete",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      );

  Widget _buildEditBackground() => Container(
        color: Colors.blue,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.edit, color: Colors.white),
            SizedBox(width: 10),
            Text("Edit",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                    ),
          ],
        ),
      );
}

// Method to show the AddTaskDialog
Future<void> _showAddTaskDialog(BuildContext context) async {
  final taskBloc = context.read<TaskBloc>(); // Get TaskBloc reference

  await showDialog(
    context: context,
    builder: (context) {
      return AddTaskDialog(
        onTaskAdded: (Task newTask) {
          taskBloc.add(AddTask(newTask)); // Use stored bloc reference
        },
      );
    },
  );
}

Future<void> _showAddEventDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (context) {
      return AddEventDialog(
        onEventAdded: (Event newEvent) {
          context.read<EventBloc>().add(AddEvent(newEvent));
        },
      );
    },
  );
}

// task, project, or event creation pop-up
Future<void> _showAddOptions(BuildContext context) async {
  showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('New'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.task),
                title: Text('Task'),
                onTap: () {
                  // Handle task creation
                  Navigator.of(context).pop();
                  // nav to task creation screen
                  _showAddTaskDialog(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.work),
                title: Text('Project'),
                onTap: () {
                  // Handle project creation
                  Navigator.of(context).pop();
                  // nav to project creation
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProjectCreationScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.event),
                title: Text('Event'),
                onTap: () {
                  // Handle event creation
                  Navigator.of(context).pop();
                  _showAddEventDialog(context);
                },
              ),
            ],
          ),
        );
      });
}

// Add Task Dialog

class AddTaskDialog extends StatefulWidget {
  final void Function(Task) onTaskAdded; // Callback function

  const AddTaskDialog({super.key, required this.onTaskAdded});

  @override
  _AddTaskDialogState createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Task'),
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

  Future<void> _selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

class AddEventDialog extends StatefulWidget {
  final void Function(Event) onEventAdded;

  const AddEventDialog({super.key, required this.onEventAdded});

  @override
  _AddEventDialogState createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<AddEventDialog> {
  final _titleController = TextEditingController();
  DateTime? _selectedDate;

  void _saveEvent() {
    if (_titleController.text.isEmpty || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (_selectedDate!.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Event date and time cannot be in the past')),
      );
      return;
    }

    final event = Event(
      id: FirebaseFirestore.instance.collection('events').doc().id,
      title: _titleController.text,
      date: _selectedDate!,
    );

    widget.onEventAdded(event);
    Navigator.of(context).pop();
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );

    if (pickedDate != null) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        setState(() {
          _selectedDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Event'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Event Title'),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedDate == null
                    ? 'No date selected'
                    : 'Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}',
              ),
              TextButton(
                onPressed: _selectDate,
                child: const Text('Select Date'),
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
        TextButton(
          onPressed: _saveEvent,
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

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }
}

class NoTasksWithAvatar extends StatelessWidget {
  final String avatarPath;

  const NoTasksWithAvatar({super.key, required this.avatarPath});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 50),
              child: CircleAvatar(
                radius: 50,
                backgroundImage: AssetImage(avatarPath),
                backgroundColor: Colors.grey[200],
              ),
            ),
            Positioned(
              top: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'No tasks yet, add some below!',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                      ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpeechBubbleTailPainter extends CustomPainter {
  final Color color;

  _SpeechBubbleTailPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SpeechBubbleTailPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
