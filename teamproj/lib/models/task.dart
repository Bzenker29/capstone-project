import 'dart:core';
import 'package:teamproj/models/project.dart';
import 'package:equatable/equatable.dart';

class Task extends Equatable {
  String id;
  String title;
  String description;
  DateTime dueDate;
  bool completed; 
  bool wasCounted; // checks if project completion has already been counted for project tracking
  String? projectId; // Nullable: only set for project-linked tasks
  String? noteId; // Nullable: only set for note-linked tasks

  Task({
    this.id = '',
    required this.title,
    required this.description,
    required DateTime dueDate,
    this.completed = false, // Default to false
    this.wasCounted = false, // Default to false
    this.projectId, // Null for standalone tasks
    this.noteId, // Null for standalone notes
  }) : this.dueDate =
            dueDate.copyWith(hour: 23, minute: 59, second: 0, millisecond: 0);

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    bool? completed,
    bool? wasCounted,
    String? noteId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      completed: completed ?? this.completed,
      wasCounted: wasCounted ?? this.wasCounted,
      noteId: noteId ?? this.noteId,
    );
  }

  // Convert Task to Firestore format
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'completed': completed,
      'wasCounted': wasCounted,
      'projectId': projectId,
      'noteId': noteId,
    };
  }

  // Convert Firestore data to Task object
  factory Task.fromJson(Map<String, dynamic> map, String documentId) {
    return Task(
      id: documentId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      dueDate: DateTime.parse(map['dueDate']),
      completed: map['completed'] ?? false, // Default to false if missing
      wasCounted: map['wasCounted'] ?? false, // Default to false if missing
      projectId: map['projectId'],
      noteId: map['noteId'],
    );
  }

  @override
  List<Object?> get props =>
      [id, title, description, dueDate, completed, wasCounted, projectId, noteId];
}


// class for task events for BLoC
abstract class TaskEvent {
  const TaskEvent();
}

class FetchTask extends TaskEvent {}

class AddTask extends TaskEvent {
  final Task task;
  const AddTask(this.task);
}

class UpdateTask extends TaskEvent {
  final Task task;
  const UpdateTask(this.task);
}

class DeleteTask extends TaskEvent {
  final String taskId;
  const DeleteTask(this.taskId);
}

class TasksUpdated extends TaskEvent {
  final List<Task> tasks;
  TasksUpdated(this.tasks);
}

abstract class TaskState {
  const TaskState();
}

// project events

class AddToProject extends TaskEvent {
  final Project project;
  const AddToProject(this.project);
}

class FetchProject extends TaskEvent {
  final String projectId;
  FetchProject(this.projectId);
}

class FetchNote extends TaskEvent {
  final String noteId;
  FetchNote(this.noteId);
}

class ToggleTaskCompletion extends TaskEvent {
  final String taskId;
  final bool isCompleted;

  const ToggleTaskCompletion(this.taskId, this.isCompleted);
}

class AddNoteToTask extends TaskEvent {
  final String taskId;
  final String noteId;

  AddNoteToTask(this.taskId, this.noteId);
}

class RemoveNoteFromTask extends TaskEvent {
  final String taskId;

  RemoveNoteFromTask(this.taskId);
}

class TaskInitial extends TaskState {}

class TaskLoading extends TaskState {}

class TasksLoaded extends TaskState {
  final List<Task> tasks;
  final Project? project;

  const TasksLoaded(this.tasks, {this.project});

  @override
  List<Object?> get props => [tasks, project];
}

class TasksError extends TaskState {
  final String message;
  const TasksError(this.message);
}
