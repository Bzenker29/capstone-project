import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/services/firestore_services.dart';
import 'package:teamproj/services/project_service.dart'; // adjust to your path

// Mocks & fakes
class MockFirestoreService extends Mock implements FirestoreService {}
class MockUserDocRef extends Mock implements DocumentReference<Map<String, dynamic>> {}
class MockCollectionRef extends Mock implements CollectionReference<Map<String, dynamic>> {}
class MockDocRef extends Mock implements DocumentReference<Map<String, dynamic>> {}
class FakeProject extends Fake implements Project {}

void main() {
  late MockFirestoreService mockFs;
  late MockUserDocRef     mockUserDoc;
  late MockCollectionRef  mockProjectsCol;
  late MockDocRef         mockNewDoc;
  late ProjectRepository  repo;

  setUpAll(() {
    registerFallbackValue(FakeProject());
  });

  setUp(() {
    mockFs          = MockFirestoreService();
    mockUserDoc     = MockUserDocRef();
    mockProjectsCol = MockCollectionRef();
    mockNewDoc      = MockDocRef();
    repo            = ProjectRepository(mockFs);

    // getUserDocument().collection('projects') => our mock collection
    when(() => mockFs.getUserDocument()).thenReturn(mockUserDoc);
    when(() => mockUserDoc.collection('projects'))
      .thenReturn(mockProjectsCol);
  });

  test('addProject calls add(...) and then updates the new doc ID', () async {
    // <-- add a deadline here to satisfy the constructor:
    final project = Project(
      id:          '',
      name:        'My Test Project',
      deadline:    DateTime(2026, 1, 1), 
    );

    // stub .add(...) to return our mockNewDoc
    when(() => mockProjectsCol.add(project.toJson()))
      .thenAnswer((_) async => mockNewDoc);

    // stub the generated ID
    when(() => mockNewDoc.id).thenReturn('generated-id-123');

    // stub the update(...) call
    when(() => mockNewDoc.update({'id': 'generated-id-123'}))
      .thenAnswer((_) async {});

    // ACT
    await repo.addProject(project);

    // VERIFY
    verify(() => mockProjectsCol.add(project.toJson())).called(1);
    verify(() => mockNewDoc.update({'id': 'generated-id-123'})).called(1);
  });
}
