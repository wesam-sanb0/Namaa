/// ProjectStep Class (report section 2.1.2) — table `project_steps` (Table 6).
/// One brief instruction, shown in order in ProjectDetailsScreen.
class ProjectStep {
  final int? stepId;
  final int projectId;
  final int stepNumber; // 1, 2, 3 ... (unique within a project)
  final String stepDescription;

  const ProjectStep({
    this.stepId,
    required this.projectId,
    required this.stepNumber,
    required this.stepDescription,
  });

  factory ProjectStep.fromMap(Map<String, dynamic> map) {
    return ProjectStep(
      stepId: map['step_id'] as int?,
      projectId: map['project_id'] as int,
      stepNumber: map['step_number'] as int,
      stepDescription: map['step_description'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (stepId != null) 'step_id': stepId,
      'project_id': projectId,
      'step_number': stepNumber,
      'step_description': stepDescription,
    };
  }

  @override
  String toString() => 'ProjectStep($stepNumber: $stepDescription)';
}
