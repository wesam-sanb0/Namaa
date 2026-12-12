import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/material.dart';
import '../models/project_material.dart';
import '../models/project_step.dart';
import '../models/recycling_project.dart';
import '../models/user_project.dart';

/// DatabaseHelper Class (report section 2.1.3).
/// Manages Namaa's local SQLite database: creation, insert, retrieve,
/// update and delete.
///
/// Usage anywhere in the app:
///   final db = DatabaseHelper.instance;
///   final projects = await db.getAllProjects();
///
/// The seven tables (report section 2.3, Tables 3–9):
///   projects, materials, project_materials, project_steps,
///   user_projects, green_points, environmental_impact
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'namaa.db';
  static const int _dbVersion = 3;

  /// Set in tests to `inMemoryDatabasePath`.
  static String? pathOverride;

  // Table names
  static const String tableProjects = 'projects';
  static const String tableMaterials = 'materials';
  static const String tableProjectMaterials = 'project_materials';
  static const String tableProjectSteps = 'project_steps';
  static const String tableUserProjects = 'user_projects';
  static const String tableGreenPoints = 'green_points';
  static const String tableEnvironmentalImpact = 'environmental_impact';

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<String> _dbPath() async =>
      pathOverride ?? join(await getDatabasesPath(), _dbName);

  Future<Database> _initDatabase() async {
    return openDatabase(
      await _dbPath(),
      version: _dbVersion,
      onConfigure: (db) async {
        // SQLite only enforces foreign keys when this is on.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          const images = {
            'hanging_planter.jpg': 'hanging_planter.png',
            'desk_organizer.jpg': 'cardboard_organizer.png',
            'desk_organizer.png': 'cardboard_organizer.png',
            'jar_lantern.jpg': 'jar_lantern.png',
            'tote_bag.png': 'tshirt_tote.jpg',
          };
          for (final entry in images.entries) {
            await db.update(
              tableProjects,
              {'image_path': 'assets/images/${entry.value}'},
              where: 'image_path = ?',
              whereArgs: ['assets/images/${entry.key}'],
            );
          }
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // Table 3: projects
    batch.execute('''
      CREATE TABLE $tableProjects (
        project_id             INTEGER PRIMARY KEY AUTOINCREMENT,
        title                  TEXT    NOT NULL,
        description            TEXT    NOT NULL,
        image_path             TEXT    NOT NULL,
        project_type           TEXT    NOT NULL,
        estimated_time_minutes INTEGER NOT NULL,
        video_url              TEXT    NOT NULL
      )
    ''');

    // Table 4: materials
    batch.execute('''
      CREATE TABLE $tableMaterials (
        material_id      INTEGER PRIMARY KEY AUTOINCREMENT,
        name             TEXT NOT NULL,
        type             TEXT NOT NULL,
        measurement_unit TEXT NOT NULL
      )
    ''');

    // Table 5: project_materials
    batch.execute('''
      CREATE TABLE $tableProjectMaterials (
        project_id        INTEGER NOT NULL,
        material_id       INTEGER NOT NULL,
        required_quantity REAL    NOT NULL CHECK (required_quantity > 0),
        PRIMARY KEY (project_id, material_id),
        FOREIGN KEY (project_id)  REFERENCES $tableProjects(project_id)   ON DELETE CASCADE,
        FOREIGN KEY (material_id) REFERENCES $tableMaterials(material_id) ON DELETE CASCADE
      )
    ''');

    // Table 6: project_steps
    batch.execute('''
      CREATE TABLE $tableProjectSteps (
        step_id          INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id       INTEGER NOT NULL,
        step_number      INTEGER NOT NULL,
        step_description TEXT    NOT NULL,
        UNIQUE (project_id, step_number),
        FOREIGN KEY (project_id) REFERENCES $tableProjects(project_id) ON DELETE CASCADE
      )
    ''');

    // Table 7: user_projects
    batch.execute('''
      CREATE TABLE $tableUserProjects (
        user_project_id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id      INTEGER NOT NULL UNIQUE,
        status          TEXT    NOT NULL DEFAULT 'Not Started',
        is_favorite     INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
        FOREIGN KEY (project_id) REFERENCES $tableProjects(project_id) ON DELETE CASCADE
      )
    ''');

    // Table 8: green_points
    batch.execute('''
      CREATE TABLE $tableGreenPoints (
        project_id    INTEGER PRIMARY KEY,
        points_earned INTEGER NOT NULL CHECK (points_earned >= 0),
        FOREIGN KEY (project_id) REFERENCES $tableProjects(project_id) ON DELETE CASCADE
      )
    ''');

    // Table 9: environmental_impact
    batch.execute('''
      CREATE TABLE $tableEnvironmentalImpact (
        impact_id              INTEGER PRIMARY KEY AUTOINCREMENT,
        material_id            INTEGER NOT NULL UNIQUE,
        environmental_harm     TEXT    NOT NULL,
        environmental_benefits TEXT    NOT NULL,
        statistics             TEXT    NOT NULL,
        source_url             TEXT    NOT NULL,
        FOREIGN KEY (material_id) REFERENCES $tableMaterials(material_id) ON DELETE CASCADE
      )
    ''');

    await batch.commit(noResult: true);
  }

  // ===========================================================================
  // projects
  // ===========================================================================

  Future<int> insertProject(RecyclingProject project) async {
    final db = await database;
    return db.insert(tableProjects, project.toMap());
  }

  Future<List<RecyclingProject>> getAllProjects() async {
    final db = await database;
    final rows = await db.query(tableProjects, orderBy: 'title');
    return rows.map(RecyclingProject.fromMap).toList();
  }

  /// projectType: 'Recycling', 'Reuse' or 'Arts & Crafts' (see ProjectType).
  Future<List<RecyclingProject>> getProjectsByType(String projectType) async {
    final db = await database;
    final rows = await db.query(tableProjects,
        where: 'project_type = ?', whereArgs: [projectType], orderBy: 'title');
    return rows.map(RecyclingProject.fromMap).toList();
  }

  Future<RecyclingProject?> getProjectById(int projectId) async {
    final db = await database;
    final rows = await db.query(tableProjects,
        where: 'project_id = ?', whereArgs: [projectId], limit: 1);
    return rows.isEmpty ? null : RecyclingProject.fromMap(rows.first);
  }

  /// Project with its materials and steps filled in — for ProjectDetailsScreen.
  Future<RecyclingProject?> getProjectWithDetails(int projectId) async {
    final project = await getProjectById(projectId);
    if (project == null) return null;
    return project.copyWith(
      materials: await getProjectMaterials(projectId),
      steps: await getProjectSteps(projectId),
    );
  }

  Future<List<RecyclingProject>> getProjectsByIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    final rows = await db.query(tableProjects,
        where: 'project_id IN ($placeholders)', whereArgs: ids);
    return rows.map(RecyclingProject.fromMap).toList();
  }

  Future<int> updateProject(RecyclingProject project) async {
    final db = await database;
    return db.update(tableProjects, project.toMap(),
        where: 'project_id = ?', whereArgs: [project.projectId]);
  }

  /// Also deletes the project's materials, steps, user_projects row and
  /// green_points row (ON DELETE CASCADE).
  Future<int> deleteProject(int projectId) async {
    final db = await database;
    return db.delete(tableProjects,
        where: 'project_id = ?', whereArgs: [projectId]);
  }

  // ===========================================================================
  // materials
  // ===========================================================================

  Future<int> insertMaterial(Material material) async {
    final db = await database;
    return db.insert(tableMaterials, material.toMap());
  }

  Future<List<Material>> getAllMaterials() async {
    final db = await database;
    final rows = await db.query(tableMaterials, orderBy: 'type, name');
    return rows.map(Material.fromMap).toList();
  }

  /// type: e.g. 'Plastic', 'Glass', 'Paper'.
  Future<List<Material>> getMaterialsByType(String type) async {
    final db = await database;
    final rows = await db.query(tableMaterials,
        where: 'type = ?', whereArgs: [type], orderBy: 'name');
    return rows.map(Material.fromMap).toList();
  }

  /// Distinct material types — useful for grouping in MaterialMatcherScreen.
  Future<List<String>> getMaterialTypes() async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT DISTINCT type FROM $tableMaterials ORDER BY type');
    return rows.map((r) => r['type'] as String).toList();
  }

  Future<Material?> getMaterialById(int materialId) async {
    final db = await database;
    final rows = await db.query(tableMaterials,
        where: 'material_id = ?', whereArgs: [materialId], limit: 1);
    return rows.isEmpty ? null : Material.fromMap(rows.first);
  }

  Future<int> updateMaterial(Material material) async {
    final db = await database;
    return db.update(tableMaterials, material.toMap(),
        where: 'material_id = ?', whereArgs: [material.materialId]);
  }

  Future<int> deleteMaterial(int materialId) async {
    final db = await database;
    return db.delete(tableMaterials,
        where: 'material_id = ?', whereArgs: [materialId]);
  }

  // ===========================================================================
  // project_materials
  // ===========================================================================

  /// Inserts, or updates the quantity if the pair already exists.
  Future<void> insertProjectMaterial(ProjectMaterial pm) async {
    final db = await database;
    await db.insert(tableProjectMaterials, pm.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Materials a project needs, with material name, type and unit (JOIN).
  Future<List<ProjectMaterial>> getProjectMaterials(int projectId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT pm.project_id, pm.material_id, pm.required_quantity,
             m.name, m.type, m.measurement_unit
      FROM $tableProjectMaterials pm
      JOIN $tableMaterials m ON m.material_id = pm.material_id
      WHERE pm.project_id = ?
      ORDER BY m.name
    ''', [projectId]);
    return rows.map(ProjectMaterial.fromMap).toList();
  }

  /// Every project-material row — used by MaterialMatcher.
  Future<List<ProjectMaterial>> getAllProjectMaterials() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT pm.project_id, pm.material_id, pm.required_quantity,
             m.name, m.type, m.measurement_unit
      FROM $tableProjectMaterials pm
      JOIN $tableMaterials m ON m.material_id = pm.material_id
    ''');
    return rows.map(ProjectMaterial.fromMap).toList();
  }

  Future<int> updateProjectMaterialQuantity(
      int projectId, int materialId, double requiredQuantity) async {
    final db = await database;
    return db.update(
      tableProjectMaterials,
      {'required_quantity': requiredQuantity},
      where: 'project_id = ? AND material_id = ?',
      whereArgs: [projectId, materialId],
    );
  }

  Future<int> deleteProjectMaterial(int projectId, int materialId) async {
    final db = await database;
    return db.delete(tableProjectMaterials,
        where: 'project_id = ? AND material_id = ?',
        whereArgs: [projectId, materialId]);
  }

  // ===========================================================================
  // project_steps
  // ===========================================================================

  Future<int> insertProjectStep(ProjectStep step) async {
    final db = await database;
    return db.insert(tableProjectSteps, step.toMap());
  }

  /// Steps of a project, in order.
  Future<List<ProjectStep>> getProjectSteps(int projectId) async {
    final db = await database;
    final rows = await db.query(tableProjectSteps,
        where: 'project_id = ?',
        whereArgs: [projectId],
        orderBy: 'step_number');
    return rows.map(ProjectStep.fromMap).toList();
  }

  Future<int> updateProjectStep(ProjectStep step) async {
    final db = await database;
    return db.update(tableProjectSteps, step.toMap(),
        where: 'step_id = ?', whereArgs: [step.stepId]);
  }

  Future<int> deleteProjectStep(int stepId) async {
    final db = await database;
    return db.delete(tableProjectSteps,
        where: 'step_id = ?', whereArgs: [stepId]);
  }

  // ===========================================================================
  // user_projects (In Progress / Completed / Favorites)
  // ===========================================================================

  Future<UserProject?> getUserProject(int projectId) async {
    final db = await database;
    final rows = await db.query(tableUserProjects,
        where: 'project_id = ?', whereArgs: [projectId], limit: 1);
    return rows.isEmpty ? null : UserProject.fromMap(rows.first);
  }

  /// Makes sure a user_projects row exists (status 'Not Started').
  Future<void> _ensureUserProject(DatabaseExecutor db, int projectId) async {
    await db.insert(
      tableUserProjects,
      {'project_id': projectId},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// "Start Project" button: Not Started -> In Progress.
  /// Does nothing if already In Progress or Completed.
  Future<void> startProject(int projectId) async {
    final db = await database;
    await _ensureUserProject(db, projectId);
    await db.update(
      tableUserProjects,
      {'status': ProjectStatus.inProgress},
      where: 'project_id = ? AND status = ?',
      whereArgs: [projectId, ProjectStatus.notStarted],
    );
  }

  /// Any status change (e.g. "update project progress" in MyProjectsScreen).
  /// To complete a project use completeProject() so points are saved too.
  Future<void> updateProjectStatus(int projectId, String status) async {
    final db = await database;
    await _ensureUserProject(db, projectId);
    await db.update(tableUserProjects, {'status': status},
        where: 'project_id = ?', whereArgs: [projectId]);
  }

  /// "Complete" button: sets status to Completed and stores the earned
  /// points in green_points.
  ///
  /// [pointsEarned] comes from GreenPointsCalculator.
  /// Returns false (and changes nothing) if the project was already
  /// completed, so points are never added twice.
  Future<bool> completeProject(int projectId, int pointsEarned) async {
    final db = await database;
    return db.transaction<bool>((txn) async {
      final rows = await txn.query(tableUserProjects,
          where: 'project_id = ?', whereArgs: [projectId], limit: 1);
      if (rows.isNotEmpty && rows.first['status'] == ProjectStatus.completed) {
        return false;
      }
      await _ensureUserProject(txn, projectId);
      await txn.update(tableUserProjects, {'status': ProjectStatus.completed},
          where: 'project_id = ?', whereArgs: [projectId]);
      await txn.insert(
        tableGreenPoints,
        {'project_id': projectId, 'points_earned': pointsEarned},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    });
  }

  /// Heart button. Returns the new favorite state.
  Future<bool> toggleFavorite(int projectId) async {
    final current = await getUserProject(projectId);
    final newValue = !(current?.isFavorite ?? false);
    await setFavorite(projectId, newValue);
    return newValue;
  }

  Future<void> setFavorite(int projectId, bool isFavorite) async {
    final db = await database;
    await _ensureUserProject(db, projectId);
    await db.update(tableUserProjects, {'is_favorite': isFavorite ? 1 : 0},
        where: 'project_id = ?', whereArgs: [projectId]);
  }

  Future<bool> isFavorite(int projectId) async =>
      (await getUserProject(projectId))?.isFavorite ?? false;

  /// In Progress tab.
  Future<List<RecyclingProject>> getInProgressProjects() =>
      _projectsWhere('u.status = ?', [ProjectStatus.inProgress]);

  /// Completed tab.
  Future<List<RecyclingProject>> getCompletedProjects() =>
      _projectsWhere('u.status = ?', [ProjectStatus.completed]);

  /// Favorites tab.
  Future<List<RecyclingProject>> getFavoriteProjects() =>
      _projectsWhere('u.is_favorite = 1', []);

  Future<List<RecyclingProject>> _projectsWhere(
      String where, List<Object?> args) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT p.*
      FROM $tableProjects p
      JOIN $tableUserProjects u ON u.project_id = p.project_id
      WHERE $where
      ORDER BY u.user_project_id DESC
    ''', args);
    return rows.map(RecyclingProject.fromMap).toList();
  }

  // ===========================================================================
  // green_points
  // ===========================================================================

  /// Total Green Points = sum of points earned from completed projects.
  Future<int> getTotalGreenPoints() async {
    final db = await database;
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(points_earned), 0) AS total FROM $tableGreenPoints');
    return (r.first['total'] as num).toInt();
  }

  /// Points earned from one project (0 if not completed).
  Future<int> getProjectPoints(int projectId) async {
    final db = await database;
    final rows = await db.query(tableGreenPoints,
        where: 'project_id = ?', whereArgs: [projectId], limit: 1);
    return rows.isEmpty ? 0 : rows.first['points_earned'] as int;
  }

  // ===========================================================================
  // environmental_impact
  // ===========================================================================
  // Map keys: impact_id, material_id, environmental_harm,
  //           environmental_benefits, statistics, source_url

  /// One row per material (inserting again for the same material updates it).
  Future<void> insertEnvironmentalImpact({
    required int materialId,
    required String environmentalHarm,
    required String environmentalBenefits,
    required String statistics,
    required String sourceUrl,
  }) async {
    final db = await database;
    final values = {
      'material_id': materialId,
      'environmental_harm': environmentalHarm,
      'environmental_benefits': environmentalBenefits,
      'statistics': statistics,
      'source_url': sourceUrl,
    };
    final updated = await db.update(tableEnvironmentalImpact, values,
        where: 'material_id = ?', whereArgs: [materialId]);
    if (updated == 0) await db.insert(tableEnvironmentalImpact, values);
  }

  Future<Map<String, dynamic>?> getEnvironmentalImpactByMaterial(
      int materialId) async {
    final db = await database;
    final rows = await db.query(tableEnvironmentalImpact,
        where: 'material_id = ?', whereArgs: [materialId], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getAllEnvironmentalImpacts() async {
    final db = await database;
    return db.query(tableEnvironmentalImpact, orderBy: 'impact_id');
  }

  /// For EnvironmentalImpactScreen: every material used in the project with
  /// its quantity and environmental information.
  /// Keys: material_id, name, type, measurement_unit, required_quantity,
  ///       environmental_harm, environmental_benefits, statistics, source_url
  /// (the last four are null if no impact row exists for that material).
  Future<List<Map<String, dynamic>>> getProjectEnvironmentalImpact(
      int projectId) async {
    final db = await database;
    return db.rawQuery('''
      SELECT m.material_id, m.name, m.type, m.measurement_unit,
             pm.required_quantity,
             e.environmental_harm, e.environmental_benefits,
             e.statistics, e.source_url
      FROM $tableProjectMaterials pm
      JOIN $tableMaterials m ON m.material_id = pm.material_id
      LEFT JOIN $tableEnvironmentalImpact e ON e.material_id = m.material_id
      WHERE pm.project_id = ?
      ORDER BY m.name
    ''', [projectId]);
  }

  Future<int> deleteEnvironmentalImpact(int impactId) async {
    final db = await database;
    return db.delete(tableEnvironmentalImpact,
        where: 'impact_id = ?', whereArgs: [impactId]);
  }

  // ===========================================================================
  // Utilities
  // ===========================================================================

  /// True if no projects exist yet — use it to insert the data only once.
  Future<bool> isEmpty() async {
    final db = await database;
    final r = await db.rawQuery('SELECT COUNT(*) AS c FROM $tableProjects');
    return (r.first['c'] as int) == 0;
  }

  /// Clears the user's progress (statuses, favorites, points), keeps content.
  Future<void> resetUserProgress() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableGreenPoints);
      await txn.delete(tableUserProjects);
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  /// Deletes the whole database (for development and testing).
  Future<void> deleteDatabaseFile() async {
    final path = await _dbPath();
    await close();
    await deleteDatabase(path);
  }
}
