import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:teamproj/models/notes.dart';
import 'package:teamproj/services/note_management.dart';

/// Mock implementation of the NotesRepository
class MockNotesRepository extends Mock implements NotesRepository {}

/// Fake Note class used for type registration in bloc_test
class FakeNote extends Fake implements Note {}

void main() {
  late NotesBloc notesBloc;
  late MockNotesRepository mockNotesRepository;

  // Register the fallback type once for all tests
  setUpAll(() {
    registerFallbackValue(FakeNote());
  });

  // Create a fresh instance of NotesBloc and the mock repo before each test
  setUp(() {
    mockNotesRepository = MockNotesRepository();

    // Stub default stream to prevent automatic emissions
    when(() => mockNotesRepository.noteStream())
        .thenAnswer((_) => Stream.fromIterable([[]]));

    notesBloc = NotesBloc(mockNotesRepository);
  });

  // Ensure bloc is properly closed after each test
  tearDown(() {
    notesBloc.close();
  });

  /// Verifies the initial state of the NotesBloc
  test('Initial state is NotesLoading', () {
    expect(notesBloc.state, isA<NotesLoading>());
  });

  /// Tests that adding a note triggers a NotesLoaded state with updated data
  blocTest<NotesBloc, NoteState>(
    'Emits [NotesLoading, NotesLoaded, NotesLoaded] when a note is added',
    build: () {
      // Stub addNote to complete normally
      when(() => mockNotesRepository.addNote(any()))
          .thenAnswer((_) async => Future.value());

      // Simulate stream emissions (initial empty, then updated with one note)
      when(() => mockNotesRepository.noteStream()).thenAnswer(
        (_) => Stream.fromIterable([
          [],
          [
            Note(
              id: '1',
              title: 'Test Note',
              content: 'Testing note addition',
              date: DateTime.now(),
            ),
          ]
        ]),
      );

      return NotesBloc(mockNotesRepository);
    },
    act: (bloc) => bloc.add(AddNote(Note(
      id: '1',
      title: 'Test Note',
      content: 'Testing note addition',
      date: DateTime.now(),
    ))),
    expect: () => [
      isA<NotesLoading>(),
      isA<NotesLoaded>(),
      isA<NotesLoaded>(),
    ],
    verify: (_) {
      verify(() => mockNotesRepository.addNote(any())).called(1);
    },
  );
}
