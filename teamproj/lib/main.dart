import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

import 'models/event.dart';
import 'models/notes.dart';
import 'models/task.dart';
import 'models/project.dart';

import 'services/firebase_setup.dart';
import 'services/firestore_services.dart';
import 'services/auth_service.dart';
import 'services/note_management.dart';
import 'services/task_service.dart';
import 'services/project_service.dart';
import 'services/event_management.dart';
import 'services/notification_service.dart';

import 'screens/opening_screen.dart';
import 'screens/home_screen.dart';
import 'widgets/themes.dart';
import 'screens/greeting_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseSetup.initializeFirebase();

  await NotificationService.initNotifications();

  FirebaseAuth.instance.authStateChanges().first.then((user) {
    final firestoreService = FirestoreService();
    if (user != null) {
      firestoreService.setUserId(user.uid);
    } else {
      print('User ID is null. No user logged in.');
    }

    final tasksRepository =
        TasksRepository(firestoreService, NotificationService().noti());
    final notesRepository = NotesRepository(firestoreService);
    final projectRepository = ProjectRepository(firestoreService);
    final eventsRepository =
        EventsRepository(firestoreService, NotificationService().noti());

    runApp(
      MultiBlocProvider(
        providers: [
          Provider<FirestoreService>.value(value: firestoreService),
          Provider<TasksRepository>.value(value: tasksRepository),
          Provider<NotesRepository>.value(value: notesRepository),
          Provider<ProjectRepository>.value(value: projectRepository),
          Provider<EventsRepository>.value(value: eventsRepository),
          BlocProvider<NotesBloc>(
            create: (_) => NotesBloc(notesRepository)..add(FetchNotes()),
          ),
          BlocProvider<TaskBloc>(
            create: (_) => TaskBloc(tasksRepository)..add(FetchTask()),
          ),
          BlocProvider<ProjectBloc>(
            create: (_) => ProjectBloc(projectRepository)..add(FetchProjects()),
          ),
          BlocProvider<EventBloc>(
            create: (_) => EventBloc(eventsRepository)..add(FetchsEvent()),
          ),
        ],
        child: ChangeNotifierProvider(
          create: (_) => ThemeNotifier(), // Ensure theme state management
          child: const MainApp(),
        ),
      ),
    );
  });
}

Future<void> _setupNotifications() async {
  final FirebaseMessaging messaging = FirebaseMessaging.instance;

  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    print('User granted notification permissions');
  } else {
    print('User denied or did not grant notifications');
  }

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  final InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    if (message.notification != null) {
      _showNotification(
        message.notification!.title,
        message.notification!.body,
      );
    }
  });
}

Future<void> _showNotification(String? title, String? body) async {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'your_channel_id',
    'your_channel_name',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: false,
  );
  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);
  await flutterLocalNotificationsPlugin.show(
    0,
    title,
    body,
    platformChannelSpecifics,
    payload: 'item_x',
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          User? user = snapshot.data;

          return Consumer<ThemeNotifier>(
            builder: (context, themeNotifier, _) {
              return MaterialApp(
                title: 'Custom Themes',
                theme: themeNotifier.currentTheme, // Apply theme dynamically
                home: user != null
                    ? const GreetingScreen()
                    : const OpeningScreen(),
                routes: {
                  '/home': (context) => const HomeScreen(),
                },
              );
            },
          );
        }
        return const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}
