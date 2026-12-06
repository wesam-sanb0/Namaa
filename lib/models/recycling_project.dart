import 'project_material.dart';
import 'project_step.dart';

/// Values stored in `projects.project_type`.
class ProjectType {
  static const String recycling = 'Recycling';
  static const String reuse = 'Reuse';
  static const String artsAndCrafts = 'Arts & Crafts';

  static const List<String> all = [recycling, reuse, artsAndCrafts];
}

/// RecyclingProject Class (report section 2.1.2) — table `projects` (Table 3).
///
/// `materials` and `steps` are not table columns. They are filled only by
/// DatabaseHelper.getProjectWithDetails() so ProjectDetailsScreen gets
/// everything in one call.
class RecyclingProject {
  final int? projectId;
  final String title;
  final String description;
  final String imagePath; // e.g. "assets/images/bottle_planter.png"
  final String projectType; // one of ProjectType.all
  final int estimatedTimeMinutes;
  final String videoUrl; // YouTube tutorial URL

  final List<ProjectMaterial> materials;
  final List<ProjectStep> steps;

  const RecyclingProject({
    this.projectId,
    required this.title,
    required this.description,
    required this.imagePath,
    required this.projectType,
    required this.estimatedTimeMinutes,
    required this.videoUrl,
    this.materials = const [],
    this.steps = const [],
  });

  factory RecyclingProject.fromMap(Map<String, dynamic> map) {
    return RecyclingProject(
      projectId: map['project_id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String,
      imagePath: map['image_path'] as String,
      projectType: map['project_type'] as String,
      estimatedTimeMinutes: map['estimated_time_minutes'] as int,
      videoUrl: map['video_url'] as String,
    );
  }

  /// Table columns only (materials and steps live in their own tables).
  Map<String, dynamic> toMap() {
    return {
      if (projectId != null) 'project_id': projectId,
      'title': title,
      'description': description,
      'image_path': imagePath,
      'project_type': projectType,
      'estimated_time_minutes': estimatedTimeMinutes,
      'video_url': videoUrl,
    };
  }

  /// "45 min" / "1 h 30 min" — ready for the UI.
  String get estimatedTimeText {
    if (estimatedTimeMinutes < 60) return '$estimatedTimeMinutes min';
    final h = estimatedTimeMinutes ~/ 60;
    final m = estimatedTimeMinutes % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  RecyclingProject copyWith({
    int? projectId,
    String? title,
    String? description,
    String? imagePath,
    String? projectType,
    int? estimatedTimeMinutes,
    String? videoUrl,
    List<ProjectMaterial>? materials,
    List<ProjectStep>? steps,
  }) {
    return RecyclingProject(
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      projectType: projectType ?? this.projectType,
      estimatedTimeMinutes: estimatedTimeMinutes ?? this.estimatedTimeMinutes,
      videoUrl: videoUrl ?? this.videoUrl,
      materials: materials ?? this.materials,
      steps: steps ?? this.steps,
    );
  }

  @override
  String toString() => 'RecyclingProject($projectId, $title)';
}
