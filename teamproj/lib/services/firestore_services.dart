import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/models/event.dart';

class FirestoreService {
  // Singleton to prevent duplicate FirestoreServices
  FirestoreService._privateConstructor();
  static final FirestoreService _instance =
      FirestoreService._privateConstructor();
  factory FirestoreService() => _instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String userId = '';
  Stream<List<Task>>? _cachedTaskStream;
  Stream<List<Project>>? _cachedProjectStream;

  // method to clear cache
  void clearCache() {
    print("FirestoreService: Clearing cached task stream.");
    _cachedTaskStream = null;
    _cachedProjectStream = null;
    userId = '';
  }

  Future<void> updateProjectSubtasks(
      String projectId, List<String> subtasks) async {
    try {
      await _db.collection('projects').doc(projectId).update({
        'subtasks': subtasks,
      });
    } catch (e) {
      print('Error updating subtasks: $e');
      throw Exception('Failed to update subtasks.');
    }
  }

  // Set the user ID for Firestore operations
  void setUserId(String id) {
    if (userId != id) {
      userId = id;
      print('FirestoreService: User ID set to $userId');
      _cachedTaskStream = null;
      _cachedProjectStream = null; // Reset cached stream if user changes
    } else {
      print('FirestoreService: User ID already set to $userId');
    }
  }

  // Ensure the user is authenticated and reload the user
  Future<void> ensureAuthenticatedUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('No authenticated user. Please sign in to continue.');
      return;
    }
    if (user.uid != userId) {
      setUserId(user.uid);
    }
  }

  // Get a reference to the user's document
  DocumentReference getUserDocument() {
    if (userId.isEmpty) {
      throw Exception('User ID is not set. Please set the user ID first.');
    }
    print('FirestoreService: Getting user document for user ID: $userId');
    return _firestore.collection('users').doc(userId);
  }

  // Get a reference to the notes collection
  CollectionReference getNotesCollection() {
    print('FirestoreService: Getting notes collection for user ID: $userId');
    return getUserDocument().collection('notes');
  }

  // Get a reference to the tasks collection
  CollectionReference getTasksCollection() {
    print('FirestoreService: Getting tasks collection for user ID: $userId');
    return getUserDocument().collection('tasks');
  }

  // Get reference to the projects collection
  CollectionReference getProjectsCollection() {
    print('FirestoreService: Getting projects collection for user ID: $userId');
    return getUserDocument().collection('projects');
  }

  CollectionReference getEventsCollection() {
    print('FirestoreService: Getting events collection for user ID: $userId');
    return getUserDocument().collection('events');
  }

  // NOTES

  Stream<List<Note>> getNotes({String? taskId}) async* {
    await ensureAuthenticatedUser();

    Query notesQuery = getNotesCollection();
    if (taskId != null) {
      notesQuery = notesQuery.where('taskId', isEqualTo: taskId);
    }

    yield* notesQuery.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Note(
          id: doc.id,
          title: data['title'],
          content: data['content'],
          date: DateTime.parse(data['date']),
          isDrawing: data['isDrawing'] ?? false,
          noteClassId: data['noteClassId'] ?? 'other',
          imageData: data['imageData'] ?? '',
          taskId: data['taskId'], // Make sure your Note model has this
        );
      }).toList();
    });
  }

  Future<void> addNote(Note note) async {
    try {
      await ensureAuthenticatedUser();
      print('FirestoreService: Adding note for user ID: $userId');
      await getNotesCollection().add({
        'title': note.title,
        'content': note.content,
        'date': note.date.toIso8601String(),
        'isDrawing': note.isDrawing,
        'noteClassId': note.noteClassId ?? 'other',
        'imageData': note.imageData ?? '',
        if (note.taskId != null)
          'taskId': note.taskId, // include taskId if linked
        'id': note.id,
      });
      print('FirestoreService: Note added successfully');
    } catch (e) {
      print('FirestoreService: Failed to add note: $e');
      rethrow;
    }
  }

  Future<void> updateNote(Note note) async {
    await ensureAuthenticatedUser();
    await getNotesCollection().doc(note.id).update({
      'title': note.title,
      'content': note.content,
      'date': note.date.toIso8601String(),
      'isDrawing': note.isDrawing,
      'imageData': note.imageData ?? '',
      'noteClassId': note.noteClassId ?? 'other', // Add this line
    });
  }

  Future<void> deleteNote(String noteId) async {
    await ensureAuthenticatedUser();
    await getNotesCollection().doc(noteId).delete();
  }

  // TASKS

  // Stream for real-time updates to tasks
  Stream<List<Task>> getTasks() async* {
    await ensureAuthenticatedUser();

    String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      print(" No authenticated user. Returning empty task list.");
      _cachedTaskStream = null; // Clear cached stream when user logs out
      yield [];
      return;
    }

    // Reset the stream if a new user logs in
    if (_cachedTaskStream == null || currentUserId != userId) {
      print(
          'FirestoreService: Resetting task stream for new user ID: $currentUserId');

      userId = currentUserId;
      _cachedTaskStream = getTasksCollection().snapshots().map((snapshot) {
        print(
            ' FirestoreService: Received ${snapshot.docs.length} tasks for user $currentUserId');
        return snapshot.docs.map((doc) {
          return Task.fromJson(doc.data() as Map<String, dynamic>, doc.id);
        }).toList();
      }).asBroadcastStream(); // Allow multiple listeners
    }

    yield* _cachedTaskStream!;
  }

  // Add a new task
  Future<void> addTask(Task task) async {
    try {
      await ensureAuthenticatedUser();
      await getTasksCollection().add(task.toJson());
      print('FirestoreService: Task added successfully');
    } catch (e) {
      print('FirestoreService: Failed to add task: $e');
      rethrow;
    }
  }

  // Update an existing task
  Future<void> updateTask(Task task) async {
    await ensureAuthenticatedUser();
    await getTasksCollection().doc(task.id).update(task.toJson());
  }

  // Delete a task by ID
  Future<void> deleteTask(String taskId) async {
    await ensureAuthenticatedUser();
    await getTasksCollection().doc(taskId).delete();
  }

  Future<void> updateTaskCompletion(String taskId, bool isCompleted) async {
    await ensureAuthenticatedUser();
    final taskRef = getTasksCollection().doc(taskId);

    // Fetch current state
    final taskDoc = await taskRef.get();
    if (!taskDoc.exists) {
      print('Task not found: $taskId');
      return;
    }

    final currentCompleted = taskDoc['completed'] ?? false;
    final wasCounted = taskDoc['wasCounted'] ?? false;

    // Update completion status
    await taskRef.update({'completed': isCompleted});
    print('Toggled $taskId to $isCompleted');

    // Only increment if it was previously not completed and now is completed
    if (!currentCompleted && isCompleted && !wasCounted) {
      await incrementUserField('totalCompletedTasks');
      await taskRef.update({'wasCounted': true}); // Mark as counted
    }
  }

  // add/remove a note to a task
  Future<void> updateNoteToTask(String taskId, String? noteId) async {
    await getTasksCollection().doc(taskId).update({'noteId': noteId});
  }

  // EVENTS

  // Add a new event
  Future<void> addEvent(Event event) async {
    try {
      await ensureAuthenticatedUser();
      await getEventsCollection().add(event.toJson());
      print('FirestoreService: Event added successfully');
      await incrementUserField('totalEventsLogged'); // Increment event count for user
    } catch (e) {
      print('FirestoreService: Failed to add event: $e');
      rethrow;
    }
  }

  // Update an existing event
  Future<void> updateEvent(Event event) async {
    try {
      await ensureAuthenticatedUser();
      await getEventsCollection().doc(event.id).update(event.toJson());
      print('FirestoreService: Event updated successfully');
    } catch (e) {
      print('FirestoreService: Failed to update event: $e');
      rethrow;
    }
  }

  // Delete an existing event
  Future<void> deleteEvent(String eventId) async {
    try {
      await ensureAuthenticatedUser();
      await getEventsCollection().doc(eventId).delete();
      print('FirestoreService: Event deleted successfully');
    } catch (e) {
      print('FirestoreService: Failed to delete event: $e');
      rethrow;
    }
  }

  // Stream for events
  Stream<List<Event>> getEventStream() {
    return getEventsCollection().snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) {
            try {
              // Validate the document fields
              final data = doc.data() as Map<String, dynamic>;
              if (data['title'] == null || data['date'] == null) {
                throw Exception('Missing required fields: ${doc.id}');
              }
              // Parse the document into an Event
              return Event.fromJson(data, doc.id);
            } catch (e) {
              // Log the error and skip the invalid document
              print('Error parsing event ${doc.id}: $e');
              print('Document data: ${doc.data()}');
              return null; // Return null for invalid documents
            }
          })
          .whereType<Event>()
          .toList(); // Filter out invalid documents
    });
  }
  // PROJECTS

  // Stream for real-time updates to projects
  Stream<List<Project>> getProjects() async* {
    await ensureAuthenticatedUser();
    String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      print(" No authenticated user. Returning empty task list.");
      _cachedProjectStream = null; // Clear cached stream when user logs out
      yield [];
      return;
    }

    if (_cachedProjectStream == null || currentUserId != userId) {
      print(
          'FirestoreService: Resetting project stream for new user ID: $currentUserId');
      userId = currentUserId;
      _cachedProjectStream =
          getProjectsCollection().snapshots().map((snapshot) {
        print(
            ' FirestoreService: Received ${snapshot.docs.length} projects for user $currentUserId');
        return snapshot.docs.map((doc) {
          return Project.fromJson(doc.data() as Map<String, dynamic>, doc.id);
        }).toList();
      }).asBroadcastStream(); // Allow multiple listeners
    }

    yield* _cachedProjectStream!;
  }

  // Add a new project
  Future<void> addProject(Project project) async {
    try {
      await ensureAuthenticatedUser();
      await getProjectsCollection().add(project.toJson());
      print('FirestoreService: Project added successfully');
    } catch (e) {
      print('FirestoreService: Failed to add project: $e');
      rethrow;
    }
  }

  // Update an existing project
  Future<void> updateProject(Project project) async {
    await ensureAuthenticatedUser();
    await getProjectsCollection().doc(project.id).update(project.toJson());
  }

// Delete a project and all linked tasks
  Future<void> deleteProject(String projectId) async {
    await ensureAuthenticatedUser();
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    // Get tasks linked to the project
    final tasksQuery = await getTasksCollection()
        .where('projectId', isEqualTo: projectId)
        .get();
    // Add them to batch
    for (var doc in tasksQuery.docs) {
      batch.delete(doc.reference);
    }

    // Delete the project by ID
    final projectRef = getProjectsCollection().doc(projectId);
    batch.delete(projectRef);

    await batch.commit();

    print('Project and all associated tasks deleted successfully');
  }

  // get tasks for a specific project by matching projectId
  Stream<List<Task>> getTasksForProject(String projectId) async* {
    await ensureAuthenticatedUser();
    yield* getTasksCollection()
        .where('projectId', isEqualTo: projectId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Task.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

    // increment task completion, project creation, events logged for progress tracking
    Future<void> incrementUserField(String fieldName) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
    await userRef.update({fieldName: FieldValue.increment(1)});
  }
}
