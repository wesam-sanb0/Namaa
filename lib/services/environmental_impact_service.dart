import '../database/database_helper.dart';
import '../models/user_project.dart';

class EnvironmentalImpactService {
  Future<List<Map<String, dynamic>>> forCompletedProject(int projectId) async {
    final db = DatabaseHelper.instance;
    final project = await db.getUserProject(projectId);
    if (project?.status != ProjectStatus.completed) return [];

    return db.getProjectEnvironmentalImpact(projectId);
  }
}
