import '../database/database_helper.dart';
import '../models/project_material.dart';
import '../models/recycling_project.dart';

class MaterialMatcher {
  Future<List<RecyclingProject>> findProjects(
    Map<int, double> availableQuantities,
  ) async {
    if (availableQuantities.isEmpty) return [];
    if (availableQuantities.values.any((q) => !q.isFinite || q < 0)) {
      throw ArgumentError('Material quantities must be finite and nonnegative.');
    }

    final db = DatabaseHelper.instance;
    final requirementsByProject = <int, List<ProjectMaterial>>{};
    for (final material in await db.getAllProjectMaterials()) {
      requirementsByProject
          .putIfAbsent(material.projectId, () => [])
          .add(material);
    }

    final matchingIds = <int>[];
    for (final entry in requirementsByProject.entries) {
      final matches = entry.value.every((material) =>
          (availableQuantities[material.materialId] ?? 0) >=
          material.requiredQuantity);
      if (matches) matchingIds.add(entry.key);
    }
    return db.getProjectsByIds(matchingIds);
  }
}
