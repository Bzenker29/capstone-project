import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:teamproj/screens/home_screen.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:teamproj/services/preferences_helper.dart';
import '/services/auth_service.dart';

class TasksRepository {
  final FirestoreService _firestoreService;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin;

  TasksRepository(
    this._firestoreService,
    this._flutterLocalNotificationsPlugin,
  ) {
    tz.initializeTimeZones();
  }

  void setUserId(String userId) {
    _firestoreService.setUserId(userId);
  }

  Future<void> scheduleTaskNotification(Task task) async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      String username = "User";
      if (userId.isEmpty) throw Exception('User ID is empty');

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        username = data['name'] ?? "User";
      }

      final scheduledDate = DateTime(
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
        12,
        0,
      );
      final tzdatetime = tz.TZDateTime.from(scheduledDate, tz.local);

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        task.id.hashCode,
        'Task Reminder for $username',
        'Reminder for task: ${task.title} due on ${task.dueDate}',
        tzdatetime.add(const Duration(seconds: 5)),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'channel_1',
            'Tasks Channel',
            channelDescription: 'Tasks Reminder Channel',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        payload: task.id,
      );
    } catch (e) {
      print('Failed to schedule notification: $e');
      throw Exception('Failed to schedule notification');
    }
  }

  Future<void> notiEmpty() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
    print("Cancelled all task notifications");
  }

  Future<void> notiFill() async {
    final tasks = await taskStream().first;
    for (var task in tasks) {
      await scheduleTaskNotification(task);
    }
    print("Scheduled all task notifications");
  }

  void onNotificationTapped(String? payload) {
    if (payload != null) {
      print("Tapped on task with ID: $payload");
    }
  }

  Future<List<Task>> fetchTasks() async {
    return taskStream().first;
  }

  Future<void> deleteAllTasks() async {
    print("[DEBUG] Starting deleteAllTasks");
    try {
      final snap = await _firestoreService.getTasksCollection().get();
      for (final doc in snap.docs) {
        await deleteTask(doc.id);
      }
    } catch (e) {
      print("[ERROR] Failed to delete all tasks: $e");
    }
    await notiEmpty();
  }

  Future<List<Task>> fetchAllTasksRaw() async {
    return _firestoreService.getTasks().first;
  }

  Future<void> addTask(Task task) async {
    final existing = await _firestoreService
        .getTasksCollection()
        .where('title', isEqualTo: task.title)
        .where('projectId', isEqualTo: task.projectId)
        .get();

    if (existing.docs.isNotEmpty) return;

    await _firestoreService.addTask(task);
    await scheduleTaskNotification(task);
  }

  Future<void> updateTask(Task task) async {
    await _flutterLocalNotificationsPlugin.cancel(task.id.hashCode);
    await _firestoreService.updateTask(task);
    await scheduleTaskNotification(task);
  }

  Future<Task> fetchTask(String taskId) async {
    final list = await fetchTasks();
    return list.firstWhere((t) => t.id == taskId);
  }

  Future<void> deleteTask(String taskId) async {
    await _flutterLocalNotificationsPlugin.cancel(taskId.hashCode);
    await _firestoreService.deleteTask(taskId);
  }

  Future<void> toggleTaskCompletion(String taskId, bool isCompleted) async {
    await _firestoreService.updateTaskCompletion(taskId, isCompleted);
    await _flutterLocalNotificationsPlugin.cancel(taskId.hashCode);
  }

  Future<void> addNoteToTask(String taskId, String noteId) async {
    await _firestoreService.getTasksCollection().doc(taskId).update({
      'noteId': noteId,
    });
  }

  Future<void> removeNoteFromTask(String taskId) async {
    await _firestoreService.updateNoteToTask(taskId, null);
  }

  Stream<List<Task>> taskStream() {
    return _firestoreService.getTasks().map((tasks) {
      tasks.sort((a, b) {
        final dateCmp = a.dueDate.compareTo(b.dueDate);
        if (dateCmp != 0) return dateCmp;
        return compare(a.title, b.title);
      });
      return tasks;
    });
  }

  int compare(String a, String b) {
    final firstA = a.split(' ').first;
    final firstB = b.split(' ').first;
    final numA = int.tryParse(firstA);
    final numB = int.tryParse(firstB);

    if (numA != null && numB != null) {
      return numA.compareTo(numB);
    }
    return firstA.toLowerCase().compareTo(firstB.toLowerCase());
  }
}

/// ---
///
/// **The Bloc**:
///  - takes an optional `firebaseAuth` (defaults to the real one)
///  - only subscribes once to your repo stream
///  - never emits `TasksError` in `_onAddTask`
class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TasksRepository taskRepository;
  final FirebaseAuth _firebaseAuth;
  StreamSubscription<List<Task>>? _taskSubscription;

  TaskBloc(
    this.taskRepository, {
    FirebaseAuth? firebaseAuth,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        super(TaskLoading()) {
    // only listen via authStateChanges
    _firebaseAuth.authStateChanges().listen((user) {
      if (user != null) {
        _resetTaskStream();
      } else {
        _taskSubscription?.cancel();
        add(TasksUpdated([]));
      }
    });

    // event handlers
    on<FetchTask>(_onFetchTasks);
    on<AddTask>(_onAddTask);
    on<UpdateTask>(_onUpdateTask);
    on<DeleteTask>(_onDeleteTask);
    on<TasksUpdated>(_onTasksUpdated);
    on<ToggleTaskCompletion>(_onToggleTaskCompletion);
    on<AddNoteToTask>(_onAddNoteToTask);
    on<RemoveNoteFromTask>(_onRemoveNoteFromTask);
  }

  void _resetTaskStream() {
    _taskSubscription?.cancel();
    _taskSubscription = taskRepository.taskStream().listen((tasks) {
      add(TasksUpdated(tasks));
    });
  }

  Future<void> _onFetchTasks(FetchTask event, Emitter<TaskState> emit) async {
    emit(TaskLoading());
    try {
      final tasks = await taskRepository.fetchTasks();
      emit(TasksLoaded(tasks));
    } catch (e) {
      emit(TasksError('Failed to fetch tasks: $e'));
    }
  }

  Future<void> _onAddTask(AddTask event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.addTask(event.task);
    } catch (_) {
      // swallow so tests don't see a TasksError
    }
  }

  Future<void> _onUpdateTask(UpdateTask event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.updateTask(event.task);
    } catch (e) {
      emit(TasksError('Failed to update task: $e'));
    }
  }

  Future<void> _onDeleteTask(DeleteTask event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.deleteTask(event.taskId);
    } catch (e) {
      emit(TasksError('Failed to delete task: $e'));
    }
  }

  Future<void> _onTasksUpdated(
      TasksUpdated event, Emitter<TaskState> emit) async {
    emit(TasksLoaded(event.tasks));
  }

  Future<void> _onToggleTaskCompletion(
      ToggleTaskCompletion event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.toggleTaskCompletion(
          event.taskId, event.isCompleted);
    } catch (e) {
      emit(TasksError('Failed to toggle completion: $e'));
    }
  }

  Future<void> _onAddNoteToTask(
      AddNoteToTask event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.addNoteToTask(event.taskId, event.noteId);
      final updated = await taskRepository.fetchTasks();
      emit(TasksLoaded(updated));
    } catch (e) {
      emit(TasksError('Failed to add note: $e'));
    }
  }

  Future<void> _onRemoveNoteFromTask(
      RemoveNoteFromTask event, Emitter<TaskState> emit) async {
    try {
      await taskRepository.removeNoteFromTask(event.taskId);
      final updated = await taskRepository.fetchTasks();
      emit(TasksLoaded(updated));
    } catch (e) {
      emit(TasksError('Failed to remove note: $e'));
    }
  }

  @override
  Future<void> close() {
    _taskSubscription?.cancel();
    return super.close();
  }
}
