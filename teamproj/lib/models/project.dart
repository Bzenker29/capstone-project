import 'package:equatable/equatable.dart';

class Project extends Equatable {
  final String id;
  final String name;
  final DateTime deadline;
  final String? imageUrl;
  final List<String> subtasks;

  const Project({
    required this.id,
    required this.name,
    required this.deadline,
    this.imageUrl,
    this.subtasks = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'deadline': deadline.toIso8601String(),
      'imageUrl': imageUrl,
      'subtasks': subtasks,
    };
  }

  factory Project.fromJson(Map<String, dynamic> map, String documentId) {
    return Project(
      id: documentId,
      name: map['name'],
      deadline: DateTime.parse(map['deadline']),
      imageUrl: map['imageUrl'] as String?,
      subtasks: (map['subtasks'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
    );
  }

  @override
  List<Object?> get props => [id, name, deadline];
}

// project events for bloc

abstract class ProjectEvent {
  const ProjectEvent();
}

class FetchProjects extends ProjectEvent {}

class AddProject extends ProjectEvent {
  final Project project;
  const AddProject(this.project);
}

class UpdateProject extends ProjectEvent {
  final Project project;
  const UpdateProject(this.project);
}

class DeleteProject extends ProjectEvent {
  final String projectId;
  const DeleteProject(this.projectId);
}

class ProjectsUpdated extends ProjectEvent {
  final List<Project> projects;
  const ProjectsUpdated(this.projects);
}

// States for ProjectBloc
abstract class ProjectState {
  const ProjectState();
}

class ProjectInitial extends ProjectState {}

class ProjectLoading extends ProjectState {}

class ProjectsLoaded extends ProjectState {
  final List<Project> projects;
  const ProjectsLoaded(this.projects);
}

class ProjectError extends ProjectState {
  final String message;
  const ProjectError(this.message);
}
