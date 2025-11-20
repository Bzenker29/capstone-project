import 'package:flutter_test/flutter_test.dart';
import 'package:teamproj/models/event.dart';
import 'package:teamproj/services/event_management.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

// ---------------------------------------------------------------------------
// Mock FirestoreService implementation that simulates in-memory event storage
// ---------------------------------------------------------------------------
class MockFirestoreService implements FirestoreService {
  final List<Event> _mockEvents = [];
  String userId = 'testUser';

  @override
  Future<void> ensureAuthenticatedUser() async {
    userId = 'testUser';
  }

  @override
  void setUserId(String id) {
    userId = id;
  }

  @override
  Future<void> addEvent(Event event) async {
    _mockEvents.add(event);
  }

  @override
  Future<void> deleteEvent(String id) async {
    _mockEvents.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> updateEvent(Event event) async {
    final index = _mockEvents.indexWhere((e) => e.id == event.id);
    if (index != -1) _mockEvents[index] = event;
  }

  @override
  Stream<List<Event>> getEventStream() {
    return Stream.value(_mockEvents);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ---------------------------------------------------------------------------
// Mock notification plugin that stubs scheduling methods for test safety
// ---------------------------------------------------------------------------
class MockFlutterLocalNotificationsPlugin
    implements FlutterLocalNotificationsPlugin {
  @override
  Future<void> cancel(int id, {String? tag}) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> zonedSchedule(
    int id,
    String? title,
    String? body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails, {
    required UILocalNotificationDateInterpretation
        uiLocalNotificationDateInterpretation,
    AndroidScheduleMode androidScheduleMode = AndroidScheduleMode.alarmClock,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {}

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ---------------------------------------------------------------------------
// Test-safe EventsRepository that disables notification logic
// ---------------------------------------------------------------------------
class TestEventsRepository extends EventsRepository {
  TestEventsRepository()
      : super(MockFirestoreService(), MockFlutterLocalNotificationsPlugin());

  @override
  Future<void> scheduleEventNotification(Event event) async {
    // Disabled during unit testing
  }
}

// ---------------------------------------------------------------------------
// EventBloc Tests
// ---------------------------------------------------------------------------
void main() {
  group('EventBloc', () {
    late EventBloc eventBloc;
    late EventsRepository mockRepository;

    setUp(() {
      mockRepository = TestEventsRepository();
      eventBloc = EventBloc(mockRepository);
    });

    tearDown(() {
      eventBloc.close();
    });

    test('initial state is EventsLoading', () {
      expect(eventBloc.state, isA<EventsLoading>());
    });

    blocTest<EventBloc, EventState>(
      'emits [EventsLoading, EventsLoaded] when FetchsEvent is added',
      build: () => eventBloc,
      act: (bloc) => bloc.add(FetchsEvent()),
      expect: () => [
        isA<EventsLoading>(),
        isA<EventsLoaded>(),
      ],
    );

    blocTest<EventBloc, EventState>(
      'adds new event and emits updated EventsLoaded state',
      build: () => eventBloc,
      act: (bloc) async {
        final event = Event(id: '2', title: 'New Event', date: DateTime.now());
        bloc.add(AddEvent(event));

        // Simulate Firestore event stream update
        await Future.delayed(Duration.zero);
        bloc.add(EventsUpdated([event]));
      },
      expect: () => [
        isA<EventsLoading>(),
        isA<EventsLoaded>().having(
          (state) => state.events.any((e) => e.title == 'New Event'),
          'contains new event',
          true,
        ),
      ],
    );
  });
}
