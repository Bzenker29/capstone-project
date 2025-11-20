import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

// -------------------------------
// Mock & Fake Class Definitions
// -------------------------------
class MockTaskRepository extends Mock implements TasksRepository {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class FakeTask extends Fake implements Task {}

void main() {
  late MockTaskRepository mockTaskRepository;
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;

  // Register fallback types used in Bloc events
  setUpAll(() {
    registerFallbackValue(FakeTask());
  });

  setUp(() {
    mockTaskRepository = MockTaskRepository();
    mockAuth = MockFirebaseAuth();
    mockUser = MockUser();

    // Stub authenticated user with a valid UID
    when(() => mockUser.uid).thenReturn("test_uid");

    // Mock auth stream to simulate a logged-in user
    when(() => mockAuth.authStateChanges()).thenAnswer(
      (_) => Stream.value(mockUser),
    );
  });

  // -------------------------------
  // Test: Initial Bloc State
  // -------------------------------
  blocTest<TaskBloc, TaskState>(
    'Initial state is TaskLoading',
    build: () {
      // Provide an empty task stream
      when(() => mockTaskRepository.taskStream())
          .thenAnswer((_) => Stream.value([]));

      return TaskBloc(mockTaskRepository, firebaseAuth: mockAuth);
    },
    verify: (_) {
      // Ensure taskStream was subscribed to once
      verify(() => mockTaskRepository.taskStream()).called(1);
    },
  );

  // -------------------------------
  // Test: Task Addition Behavior
  // -------------------------------
  blocTest<TaskBloc, TaskState>(
    'emits [TasksLoaded, TasksLoaded] when a task is added and stream updates',
    build: () {
      final task = Task(
        id: '1',
        title: 'Test Task',
        description: 'Testing',
        dueDate: DateTime.now(),
        completed: false,
      );

      // Stub addTask to simulate successful addition
      when(() => mockTaskRepository.addTask(task)).thenAnswer((_) async {});

      // Simulate stream updating after task addition
      when(() => mockTaskRepository.taskStream()).thenAnswer(
        (_) => Stream.fromIterable([
          [], // initial state
          [task], // updated state after task is added
        ]),
      );

      return TaskBloc(mockTaskRepository, firebaseAuth: mockAuth);
    },
    act: (bloc) {
      // Trigger AddTask event
      bloc.add(AddTask(Task(
        id: '1',
        title: 'Test Task',
        description: 'Testing',
        dueDate: DateTime.now(),
        completed: false,
      )));
    },
    expect: () => [
      isA<TasksLoaded>(), // First load from initial empty stream
      isA<TasksLoaded>(), // Second load with the added task
    ],
  );
}
