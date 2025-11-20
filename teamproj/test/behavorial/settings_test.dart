import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:teamproj/screens/settings_screen.dart';
import 'package:teamproj/services/auth_service.dart';
import 'package:teamproj/services/event_management.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/services/project_service.dart';
import 'package:teamproj/widgets/themes.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ----------------------------
/// Mock Class Definitions
/// ----------------------------

class MockAuthService extends Mock implements AuthService {}

class MockThemeNotifier extends Mock implements ThemeNotifier {
  bool isDarkMode = false;

  @override
  void toggleTheme() {
    isDarkMode = !isDarkMode;
  }

  @override
  ThemeData get currentTheme =>
      isDarkMode ? ThemeData.dark() : ThemeData.light();
}

class MockEventsRepository extends Mock implements EventsRepository {}

class MockTasksRepository extends Mock implements TasksRepository {}

class MockProjectRepository extends Mock implements ProjectRepository {}

void main() {
  // Ensures widget tests have access to bindings like platform channels
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock instances
  late MockThemeNotifier mockThemeNotifier;
  late MockEventsRepository mockEventsRepo;
  late MockTasksRepository mockTasksRepo;
  late MockProjectRepository mockProjectRepo;

  // Common setup before each test
  setUp(() async {
    SharedPreferences.setMockInitialValues({}); // Clear local preferences
    mockThemeNotifier = MockThemeNotifier();
    mockEventsRepo = MockEventsRepository();
    mockTasksRepo = MockTasksRepository();
    mockProjectRepo = MockProjectRepository();
  });

  // Builds the SettingsScreen widget tree with mocked dependencies
  Widget createWidgetUnderTest() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeNotifier>.value(value: mockThemeNotifier),
      ],
      child: MaterialApp(
        home: SettingsScreen(
          eventsRepository: mockEventsRepo,
          tasksRepository: mockTasksRepo,
          projectRepository: mockProjectRepo,
        ),
      ),
    );
  }

  group('SettingsScreen Widget Tests', () {
    // Test that the settings screen UI loads correctly
    testWidgets('renders settings screen and dark mode toggle', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.textContaining('Background Mode'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    // Test that pressing "Delete All" triggers both notification clearing functions
    testWidgets('Delete Notifications button calls notiEmpty', (tester) async {
      when(() => mockTasksRepo.notiEmpty()).thenAnswer((_) async {});
      when(() => mockEventsRepo.notiEmpty()).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final button = find.text('Delete All');
      expect(button, findsOneWidget);

      await tester.tap(button);
      await tester.pumpAndSettle();

      verify(() => mockTasksRepo.notiEmpty()).called(1);
      verify(() => mockEventsRepo.notiEmpty()).called(1);
    });
  });
}
