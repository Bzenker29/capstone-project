import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:teamproj/services/note_management.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/widgets/add_note_dialog.dart';
import 'package:teamproj/models/note_class.dart';
import 'package:teamproj/screens/note_details.dart';
import 'package:teamproj/widgets/bottom_navigation_bar.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:invert_colors/invert_colors.dart';

class NotesScreen extends StatelessWidget {
  final NotesRepository notesRepository;

  // Constructor to initialize the NotesScreen with a NotesRepository
  const NotesScreen({super.key, required this.notesRepository});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Provide the NotesBloc and trigger the FetchNotes event
      create: (context) => NotesBloc(notesRepository)..add(FetchNotes()),
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.black
            : const Color(0xFFF2F2F2),
        appBar: AppBar(
          automaticallyImplyLeading: false, // Removes the back button
          title: Text(
            'Notes',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),
          centerTitle: true,
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.lightBlue
              : Colors.blue,
        ),
        body: BlocBuilder<NotesBloc, NoteState>(
          builder: (context, state) {
            if (state is NotesLoading) {
              // Show a loading indicator while notes are being fetched
              return const Center(child: CircularProgressIndicator());
            } else if (state is NotesLoaded) {
              if (state.notes.isEmpty) {
                // Display a message and image when no notes are available
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final bubbleColor =
                    isDark ? const Color(0xFF2C2C2C) : Colors.white;
                final textColor = isDark ? Colors.white : Colors.black;

                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Notebook Image in rounded container
                      Container(
                        height: 120,
                        width: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/notebook.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Speech Bubble Text
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        decoration: BoxDecoration(
                          color: bubbleColor,
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          // Message displayed when no notes are present
                          'No notes yet, jot something down!',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Display categorized notes if available
              return CategorizedNoteList(
                notes: state.notes,
                onEdit: (note) async {
                  // Navigate to the NoteDetailsScreen for editing
                  final updatedNote = await Navigator.push<Note>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NoteDetailsScreen(
                        note: note,
                        isDarkMode:
                            Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  );
                  if (updatedNote != null) {
                    // Trigger an update event if the note was modified
                    context.read<NotesBloc>().add(UpdateNote(updatedNote));
                  }
                },
                onDelete: (noteId) {
                  // Trigger a delete event for the selected note
                  context.read<NotesBloc>().add(DeleteNote(noteId));
                },
              );
            } else if (state is NotesError) {
              // Display an error message if something goes wrong
              return Center(child: Text(state.message));
            } else {
              // Fallback message when no notes are available
              return const Center(child: Text('No notes available.'));
            }
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            // Show the NoteDetailsScreen to create a new note
            final newNote = await showDialog<Note>(
              context: context,
              builder: (context) => NoteDetailsScreen(
                note: null,
                isDarkMode: Theme.of(context).brightness == Brightness.dark,
              ),
            );
            if (newNote != null) {
              // Trigger an add event for the new note
              context.read<NotesBloc>().add(AddNote(newNote));
            }
          },
          child: Icon(
            Icons.note_add_rounded,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        // Custom bottom navigation bar
        bottomNavigationBar: CustomBottomNavigationBar(currentIndex: 1),
      ),
    );
  }
}

class CategorizedNoteList extends StatelessWidget {
  final List<Note> notes;
  final Function(Note) onEdit;
  final Function(String) onDelete;

  const CategorizedNoteList({
    super.key,
    required this.notes,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    Map<String, List<Note>> categorizedNotes = {};

    // Group notes by their category (noteClassId)
    for (var note in notes) {
      categorizedNotes
          .putIfAbsent(note.noteClassId ?? 'other', () => [])
          .add(note);
    }

    return ListView(
      children: categorizedNotes.entries.map((entry) {
        // Find the category details or default to "Other"
        final category = builtInClasses(context).firstWhere(
          (element) => element.id == entry.key,
          orElse: () => NoteClass(
            id: 'other',
            name: 'Other',
            color: Colors.grey,
            textColor: Colors.black,
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display the category header
            Container(
              width: double.infinity,
              color: category.color,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: Text(
                category.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Display the list of notes under the category
            ...entry.value.map((note) => Dismissible(
                  key: Key(note.id),
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  secondaryBackground: Container(
                    color: Colors.blue,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.edit, color: Colors.white),
                  ),
                  confirmDismiss: (direction) async {
                    // Handle swipe actions for delete or edit
                    if (direction == DismissDirection.startToEnd) {
                      final confirmDelete =
                          await _showDeleteConfirmation(context);
                      if (confirmDelete == true) {
                        onDelete(note.id);
                      }
                      return confirmDelete;
                    } else if (direction == DismissDirection.endToStart) {
                      onEdit(note);
                      return false;
                    }
                    return false;
                  },
                  child: ListTile(
                    title: Text(note.title.isNotEmpty == true
                        ? '${note.title} - ${DateFormat('yyyy-MM-dd').format(note.date)}'
                        : note.isDrawing
                            ? 'Sketch - ${DateFormat('yyyy-MM-dd').format(note.date)}'
                            : '${note.content.split('\n').first} - ${DateFormat('yyyy-MM-dd').format(note.date)}'),
                    subtitle: note.isDrawing
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Display the drawing image if the note is a sketch
                              Theme.of(context).brightness == Brightness.dark
                                  ? InvertColors(
                                      child: Image.memory(
                                        base64Decode(note.imageData ?? ""),
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Image.memory(
                                      base64Decode(note.imageData ?? ""),
                                      fit: BoxFit.cover,
                                    ),
                            ],
                          )
                        // Show a preview of the note content if not a drawing
                        : Text(
                            note.content.split('\n').first.length > 40
                                ? '${note.content.split('\n').first.substring(0, 40)}...'
                                : note.content.split('\n').first,
                          ),
                    trailing: const Icon(Icons.arrow_forward),
                    isThreeLine: true,
                    onTap: () => onEdit(note),
                  ),
                ))
          ],
        );
      }).toList(),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
