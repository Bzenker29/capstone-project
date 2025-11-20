import 'dart:core';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/services/firestore_services.dart';

class ProjectRepository {
  final FirestoreService firestoreService;
  late String userId;

  ProjectRepository(this.firestoreService);

  void setUserId(String id) {
    userId = id;
  }

  CollectionReference get _projectsCollection => firestoreService.getUserDocument().collection('projects');

  // Stream for real-time updates
  Stream<List<Project>> projectStream() {
    return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
      if (user == null) {
        print("No authenticated user. Stopping Firestore query for projects.");
        return Stream.value([]); // Return an empty stream when user logs out
      }

      print("Fetching projects for user: ${user.uid}");
      setUserId(user.uid); 
      return _projectsCollection.snapshots().map((snapshot) {
        return snapshot.docs.map((doc) {
          return Project.fromJson(doc.data() as Map<String, dynamic>, doc.id);
        }).toList();
      });
    });

  }

  // Fetch projects once
  Future<List<Project>> fetchProjects() async {
    final snapshot = await _projectsCollection.get();
    return snapshot.docs.map((doc) {
      return Project.fromJson(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // Add a new project
  Future<void> addProject(Project project) async {
    final docRef = await _projectsCollection.add(project.toJson());
    await docRef.update({'id': docRef.id});
  }
  // delete project
  Future<void> deleteAllProjects() async {
  print("[DEBUG] Starting deleteAllProjects");

  final snapshot = await _projectsCollection.get();

  print("[DEBUG] Found ${snapshot.docs.length} projects");

  for (final doc in snapshot.docs) {
    print("[DEBUG] Deleting project: ${doc.id}");
    await doc.reference.delete();
  }

  print("[DEBUG] Finished deleting all projects");
}


  // Update an existing project
  Future<void> updateProject(Project project) async {
    await _projectsCollection.doc(project.id).update(project.toJson());
  }

  // Delete a project
  Future<void> deleteProject(String projectId) async {
    await _projectsCollection.doc(projectId).delete();
  }
}


// prject bloc
class ProjectBloc extends Bloc<ProjectEvent, ProjectState> {
  final ProjectRepository projectRepository;
  StreamSubscription<List<Project>>? _projectSubscription;

  ProjectBloc(this.projectRepository) : super(ProjectLoading()) {

    // Listen for auth changes and reload tasks
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        print(" User authenticated: ${user.uid}, starting Firestore query...");
        projectRepository.setUserId(user.uid);
        _resetProjectStream(); // Start fetching tasks when a user logs in
      } else {
        print("User signed out, stopping Firestore queries.");
        _projectSubscription?.cancel(); // Stop Firestore queries when user logs out
        add(ProjectsUpdated([])); // Clear tasks from state on logout
      }
    });

    _resetProjectStream();

    on<FetchProjects>(_onFetchProjects);
    on<AddProject>(_onAddProject);
    on<UpdateProject>(_onUpdateProject);
    on<DeleteProject>(_onDeleteProject);
    on<ProjectsUpdated>(_onProjectsUpdated);
  }

  void _resetProjectStream() {
    _projectSubscription?.cancel(); // Cancel old stream

    _projectSubscription = projectRepository.projectStream().listen((projects) {
      add(ProjectsUpdated(projects)); // Dispatch updated tasks for the new user
    });
  }
  // Fetch Projects
  Future<void> _onFetchProjects(FetchProjects event, Emitter<ProjectState> emit) async {
    emit(ProjectLoading());
    try {
      final projects = await projectRepository.fetchProjects();
      emit(ProjectsLoaded(projects));
    } catch (e) {
      emit(ProjectError('Failed to fetch projects: ${e.toString()}'));
    }
  }

  // Add a Project
  Future<void> _onAddProject(AddProject event, Emitter<ProjectState> emit) async {
    try {
      await projectRepository.addProject(event.project);
    } catch (e) {
      emit(ProjectError('Failed to add project: ${e.toString()}'));
    }
  }

  // Update a Project
  Future<void> _onUpdateProject(UpdateProject event, Emitter<ProjectState> emit) async {
    try {
      await projectRepository.updateProject(event.project);
    } catch (e) {
      emit(ProjectError('Failed to update project: ${e.toString()}'));
    }
  }

  // Delete a Project
  Future<void> _onDeleteProject(DeleteProject event, Emitter<ProjectState> emit) async {
    try {
      await projectRepository.deleteProject(event.projectId);
    } catch (e) {
      emit(ProjectError('Failed to delete project: ${e.toString()}'));
    }
  }

  // Handle real-time project updates
  Future<void> _onProjectsUpdated(ProjectsUpdated event, Emitter<ProjectState> emit) async {
    emit(ProjectsLoaded(event.projects));
  }

  // Cleanup when Bloc is closed
  @override
  Future<void> close() {
    _projectSubscription?.cancel();
    return super.close();
  }
}
