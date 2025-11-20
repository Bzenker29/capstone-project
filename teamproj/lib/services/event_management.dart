import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:teamproj/models/event.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/services/preferences_helper.dart';

// Will keep the BLoC clean and decoupled from the data source
class EventsRepository {
  final FirestoreService _firestoreService;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin;
  EventsRepository(
      this._firestoreService, this._flutterLocalNotificationsPlugin) {
    tz.initializeTimeZones();
  }

  void setUserId(String userId) {
    _firestoreService.setUserId(userId);
  }

  // Schedule a notification for an event
  Future<void> scheduleEventNotification(Event event) async {
    try {
      String userId = FirebaseAuth.instance.currentUser!.uid;
      String username = "User";
      if (userId.isEmpty) {
        throw Exception('User ID is empty');
      }
      final DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        // return {
        //   "name": data['name'] ?? "User",
        //   "profileImageUrl": data['profileImageUrl'] ?? defaultImageUrl,
        // };
        username = data['name'] ?? "User";
      }
      print(username);
      final scheduledDate = event.date;
      //print(scheduledDate);
      final tzdatetime = tz.TZDateTime.from(scheduledDate, tz.local);
      print(tzdatetime);
      print(event.id.hashCode);
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        event.id.hashCode,
        'Event Reminder for $username',
        'Reminder for event: ${event.title} on ${event.date}',
        tzdatetime.add(const Duration(seconds: 5)),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'channel_1',
            'Events Channel',
            channelDescription: 'Events Reminder Channel',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        payload: event.id,
      );
    } catch (e) {
      print('Failed to schedule notification: $e');
      throw Exception('Failed to schedule notification');
    }
  }

  Future<void> notiEmpty() async {
    // Empty function
    await _flutterLocalNotificationsPlugin.cancelAll();
    print("Cancelled all event notifications");
  }

  Future<void> notiFill() async {
    final events = await eventStream().first;
    for (var event in events) {
      await scheduleEventNotification(event);
    }
    print("Scheduled notifications for all events");
  }

  void onNotificationTapped(String? payload) {
    if (payload != null) {
      // Handle the task based on its ID
      print("Tapped on task with ID: $payload");
      // Navigate to the specific home screen
    }
  }

  Future<List<Event>> fetchEvents() async {
    print('EventsRepository: Fetching latest events from stream');
    final events = await eventStream().first;
    if (events.isEmpty) {
      return [];
    } else {
      return events;
    }
  }

  Future<void> addEvent(Event event) async {
    await _firestoreService.addEvent(event);
    await scheduleEventNotification(event);
  }

  Future<void> updateEvent(Event event) async {
    await _flutterLocalNotificationsPlugin.cancel(event.id.hashCode);
    await _firestoreService.updateEvent(event);
    await scheduleEventNotification(event);
    print("Scheduled notification for updated event");
  }

  Future<void> deleteEvent(String eventId) async {
    await _flutterLocalNotificationsPlugin.cancel(eventId.hashCode);
    await _firestoreService.deleteEvent(eventId);
  }

  /// Single stream for real-time updates
  Stream<List<Event>> eventStream() {
    print('EventsRepository: Subscribing to Firestore event stream');
    return _firestoreService.getEventStream();
  }
}

// BLoC Class implementing the EventEvent and EventState
class EventBloc extends Bloc<EventEvent, EventState> {
  void dispose() {
    // Dispose resources if needed
  }
  final EventsRepository eventsRepository;
  StreamSubscription<List<Event>>? _eventSubscription;

  EventBloc(this.eventsRepository) : super(EventsLoading()) {
    on<FetchsEvent>(_onFetchEvents);
    on<AddEvent>(_onAddEvents);
    on<UpdateEvent>(_onUpdateEvents);
    on<DeleteEvent>(_onDeleteEvents);
    on<EventsUpdated>(_onEventsUpdated);

    // Listen to the event stream for real-time updates
    _eventSubscription = eventsRepository.eventStream().listen((events) {
      print(
          'EventBloc: Dispatching EventsUpdated with ${events.length} events');
      add(EventsUpdated(events));
    });
  }

  Future<void> _onFetchEvents(
      FetchsEvent event, Emitter<EventState> emit) async {
    print('EventBloc: FetchEvents event received');
    emit(EventsLoading());
    try {
      final events = await eventsRepository.fetchEvents();
      emit(EventsLoaded(events));
    } catch (e) {
      emit(EventsError('Failed to fetch events: ${e.toString()}'));
    }
  }

  Future<void> _onAddEvents(AddEvent event, Emitter<EventState> emit) async {
    emit(EventsLoading());
    try {
      await eventsRepository.addEvent(event.event);
    } catch (e) {
      emit(const EventsError('Failed to add event'));
    }
  }

  Future<void> _onUpdateEvents(
      UpdateEvent event, Emitter<EventState> emit) async {
    emit(EventsLoading());
    try {
      await eventsRepository.updateEvent(event.event);
    } catch (e) {
      emit(const EventsError('Failed to update event'));
    }
  }

  Future<void> _onDeleteEvents(
      DeleteEvent event, Emitter<EventState> emit) async {
    emit(EventsLoading());
    try {
      await eventsRepository.deleteEvent(event.eventId);
    } catch (e) {
      emit(const EventsError('Failed to delete event'));
    }
  }

  Future<void> _onEventsUpdated(
      EventsUpdated event, Emitter<EventState> emit) async {
    emit(EventsLoaded(event.events)); // update state with new events
  }

  @override
  Future<void> close() {
    _eventSubscription?.cancel(); // Clean up the subscription
    return super.close();
  }
}
