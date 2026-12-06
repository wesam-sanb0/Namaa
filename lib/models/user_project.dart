/// Values stored in `user_projects.status`.
class ProjectStatus {
  static const String notStarted = 'Not Started';
  static const String inProgress = 'In Progress';
  static const String completed = 'Completed';
}

/// UserProject Class (report section 2.1.2) — table `user_projects` (Table 7).
/// A project the user has started, completed or marked as favorite.
/// One row per project at most (no accounts — single local user).
class UserProject {
  final int? userProjectId;
  final int projectId;
  final String status; // one of ProjectStatus
  final bool isFavorite;

  const UserProject({
    this.userProjectId,
    required this.projectId,
    this.status = ProjectStatus.notStarted,
    this.isFavorite = false,
  });

  bool get isNotStarted => status == ProjectStatus.notStarted;
  bool get isInProgress => status == ProjectStatus.inProgress;
  bool get isCompleted => status == ProjectStatus.completed;

  factory UserProject.fromMap(Map<String, dynamic> map) {
    return UserProject(
      userProjectId: map['user_project_id'] as int?,
      projectId: map['project_id'] as int,
      status: map['status'] as String,
      isFavorite: (map['is_favorite'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (userProjectId != null) 'user_project_id': userProjectId,
      'project_id': projectId,
      'status': status,
      'is_favorite': isFavorite ? 1 : 0,
    };
  }

  UserProject copyWith({String? status, bool? isFavorite}) {
    return UserProject(
      userProjectId: userProjectId,
      projectId: projectId,
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  String toString() =>
      'UserProject(project: $projectId, status: $status, favorite: $isFavorite)';
}
