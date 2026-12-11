import '../database/database_helper.dart';
import '../models/project_material.dart';
import '../models/user_project.dart';

class GreenPointsCalculator {
  // App reward weights per catalog unit. These are gamification values.
  static const pointsPerUnit = {
    'Plastic': 5,
    'Paper': 3,
    'Glass': 4,
    'Fabric': 4,
    'Metal': 4,
  };
  static const progressGoal = 20;

  int calculate(Iterable<ProjectMaterial> materials) {
    var points = 0.0;
    for (final material in materials) {
      final weight = pointsPerUnit[material.materialType];
      if (weight == null) {
        throw StateError('Missing reward weight for ${material.materialType}.');
      }
      points += material.requiredQuantity * weight;
    }
    return points.round();
  }

  Future<int> previewProjectPoints(int projectId) async {
    final materials =
        await DatabaseHelper.instance.getProjectMaterials(projectId);
    return calculate(materials);
  }

  Future<bool> completeProject(int projectId) async {
    final db = DatabaseHelper.instance;
    final project = await db.getUserProject(projectId);
    if (project?.status != ProjectStatus.inProgress) return false;

    final materials = await db.getProjectMaterials(projectId);
    if (materials.isEmpty) return false;
    return db.completeProject(projectId, calculate(materials));
  }

  Future<int> getTotalPoints() => DatabaseHelper.instance.getTotalGreenPoints();

  double progressFor(int totalPoints) =>
      (totalPoints / progressGoal).clamp(0.0, 1.0).toDouble();
}
