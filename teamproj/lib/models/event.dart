import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  // Event class properties

  final String id;

  final String? title;

  final DateTime date;

  final bool isRecurring;
  final bool isHoliday;
  final Set<String> recurringDays;
  final DateTime? endDate;

  // Add other properties as needed

  Event({
    required this.id,
    required this.title,
    required this.date,
    this.isRecurring = false,
    this.isHoliday = false,
    this.recurringDays = const {},
    this.endDate,
    // Initialize other properties
  });

  // Add fromJson method if not already present

  // Constructor to create an Event instance from JSON data
  factory Event.fromJson(Map<String, dynamic> json, String id) {
    DateTime date;
    if (json['date'] is Timestamp) {
      date = (json['date'] as Timestamp).toDate();
    } else if (json['date'] is String) {
      date = DateTime.parse(json['date']);
    } else {
      throw Exception('Invalid date format');
    }

    DateTime? endDate;
    if (json['endDate'] != null) {
      if (json['endDate'] is Timestamp) {
        endDate = (json['endDate'] as Timestamp).toDate();
      } else if (json['endDate'] is String) {
        endDate = DateTime.parse(json['endDate']);
      }
    }

    return Event(
      id: id,
      title: json['title'] ?? 'Untitled',
      date: date,
      isHoliday: json['isHoliday'] ?? false,
      isRecurring: json['isRecurring'] ?? false,
      recurringDays: (json['recurringDays'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          {},
      endDate: endDate,
    );
  }

  // Add toJson method

  // Storing in local storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'isRecurring': isRecurring,
      'isHoliday': isHoliday,
      'recurringDays': recurringDays,
      'endDate': endDate?.toIso8601String(),
    };
  }

  // Constructor to create an Event instance from Firestore document
  factory Event.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Event.fromJson(data, doc.id);
  }
}

// Bloc Events
abstract class EventEvent {
  const EventEvent();
}

class FetchsEvent extends EventEvent {}

class AddEvent extends EventEvent {
  final Event event;
  const AddEvent(this.event);
}

class UpdateEvent extends EventEvent {
  final Event event;
  const UpdateEvent(this.event);
}

class DeleteEvent extends EventEvent {
  final String eventId;
  const DeleteEvent(this.eventId);
}

class EventsUpdated extends EventEvent {
  final List<Event> events;
  const EventsUpdated(this.events);
}

// Bloc State
abstract class EventState {
  const EventState();
}

class EventsLoading extends EventState {}

class EventsLoaded extends EventState {
  final List<Event> events;
  const EventsLoaded(this.events);
}

class EventsError extends EventState {
  final String error;
  const EventsError(this.error);
}
