// object for the notes
class Note {
  final String id;
  final String title;
  final String content;
  final DateTime date;
  final String? taskId;
  final String? noteClassId;
  final String? imageData;
  bool isDrawing;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.date,
    this.taskId,
    this.noteClassId,
    this.imageData,
    this.isDrawing = false,
  });

  // Storing in local storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date.toIso8601String(),
      'taskId': taskId,
      'noteClassId': noteClassId,
      'imageData': imageData,
      'isDrawing': isDrawing,
    };
  }

  // constructor to create a Note intanse from JSON data
  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      date: DateTime.parse(json['date']),
      taskId: json['taskId'],
      noteClassId: json['noteClassId'],
      imageData: json['imageData'],
      isDrawing: json['isDrawing'] ?? false,
    );
  }
}

// class for note events
abstract class NoteEvent {
  const NoteEvent();
}

class FetchNotes extends NoteEvent {}

class AddNote extends NoteEvent {
  final Note note;
  const AddNote(this.note);
}

class UpdateNote extends NoteEvent {
  final Note note;
  const UpdateNote(this.note);
}

class DeleteNote extends NoteEvent {
  final String noteId;
  const DeleteNote(this.noteId);
}

class NotesUpdated extends NoteEvent {
  final List<Note> notes;
  NotesUpdated(this.notes);
}

abstract class NoteState {
  const NoteState();
}

class NotesLoading extends NoteState {}

class NotesLoaded extends NoteState {
  final List<Note> notes;
  const NotesLoaded(this.notes);
}

class NotesError extends NoteState {
  final String message;
  const NotesError(this.message);
}
