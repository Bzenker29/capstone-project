import 'dart:core';
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/services/firestore_services.dart';

// Will keep the BLoC clean and decoupled from the data source
class NotesRepository {
  final FirestoreService _firestoreService;

  NotesRepository(this._firestoreService);

  void setUserId(String userId) {
    _firestoreService.setUserId(userId);
  }

  Future<List<Note>> fetchNotes() async {
    print('NoteRepository: Fetching latest tasks from stream');
    return noteStream().first;
  }

  Future<void> addNote(Note note) async {
    await _firestoreService.addNote(note);
  }

  Future<void> updateNote(Note note) async {
    await _firestoreService.updateNote(note);
  }

  Future<void> deleteNote(String noteId) async {
    await _firestoreService.deleteNote(noteId);
  }

  /// Single stream for real-time updates
  Stream<List<Note>> noteStream() {
    print('NoteRepository: Subscribing to Firestore task stream');
    return _firestoreService.getNotes();
  }

  Stream<List<Note>> taskNoteStream(String taskId) {
    print('NoteRepository: Subscribing to notes for task $taskId');
    return _firestoreService.getNotes(taskId: taskId);
  }
}

// BLoC Class implementing the NoteEvent and NoteState
class NotesBloc extends Bloc<NoteEvent, NoteState> {
  void dispose() {
    // Dispose resources if needed
  }
  final NotesRepository notesRepository;
  StreamSubscription<List<Note>>? _noteSubscription;

  NotesBloc(this.notesRepository) : super(NotesLoading()) {
    on<FetchNotes>(_onFetchNotes);
    on<AddNote>(_onAddNotes);
    on<UpdateNote>(_onUpdateNotes);
    on<DeleteNote>(_onDeleteNotes);
    on<NotesUpdated>(_onNotesUpdated);

    // Listen to the task stream for real-time updates
    _noteSubscription = notesRepository.noteStream().listen((notes) {
      print('NoteBloc: Dispatching NotessUpdated with ${notes.length} tasks');
      add(NotesUpdated(notes));
    });
  }

  Future<void> _onFetchNotes(FetchNotes event, Emitter<NoteState> emit) async {
    print('NoteBloc: FetchNote event received');
    emit(NotesLoading());
    try {
      final tasks = await notesRepository.fetchNotes();
      emit(NotesLoaded(tasks));
    } catch (e) {
      emit(NotesError('Failed to fetch notes: ${e.toString()}'));
    }
  }

  Future<void> _onAddNotes(AddNote event, Emitter<NoteState> emit) async {
    emit(NotesLoading());
    try {
      await notesRepository.addNote(event.note);
    } catch (e) {
      emit(const NotesError('Failed to add notes'));
    }
  }

  Future<void> _onUpdateNotes(UpdateNote event, Emitter<NoteState> emit) async {
    emit(NotesLoading());
    try {
      await notesRepository.updateNote(event.note);
    } catch (e) {
      emit(const NotesError('Failed to update notes'));
    }
  }

  Future<void> _onDeleteNotes(DeleteNote event, Emitter<NoteState> emit) async {
    emit(NotesLoading());
    try {
      await notesRepository.deleteNote(event.noteId);
    } catch (e) {
      emit(const NotesError('Failed to load notes'));
    }
  }

  Future<void> _onNotesUpdated(
      NotesUpdated event, Emitter<NoteState> emit) async {
    emit(NotesLoaded(event.notes)); // update state with new notes
  }

  @override
  Future<void> close() {
    _noteSubscription?.cancel(); // Clean up the subscription
    return super.close();
  }
}
