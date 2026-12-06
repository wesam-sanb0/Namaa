// Run with:  flutter test test/database_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:namaa/database/database_helper.dart';
import 'package:namaa/models/material.dart' as model;
import 'package:namaa/models/project_material.dart';
import 'package:namaa/models/project_step.dart';
import 'package:namaa/models/recycling_project.dart';
import 'package:namaa/models/user_project.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    DatabaseHelper.pathOverride = inMemoryDatabasePath;
  });

  setUp(() async => db.deleteDatabaseFile()); // fresh database per test
  tearDownAll(() async => db.close());

  /// 2 materials (+ impact for one), 1 project with materials and 2 steps.
  Future<int> seed() async {
    final bottle = await db.insertMaterial(const model.Material(
        name: 'Plastic Bottle', type: 'Plastic', measurementUnit: 'piece'));
    final jar = await db.insertMaterial(const model.Material(
        name: 'Glass Jar', type: 'Glass', measurementUnit: 'jar'));
    await db.insertEnvironmentalImpact(
      materialId: bottle,
      environmentalHarm: 'Takes hundreds of years to decompose.',
      environmentalBenefits: 'Keeps plastic out of landfills.',
      statistics: 'Example statistic',
      sourceUrl: 'https://www.unep.org',
    );
    final id = await db.insertProject(const RecyclingProject(
      title: 'Bottle Planter',
      description: 'Turn a bottle into a small planter.',
      imagePath: 'assets/images/bottle_planter.png',
      projectType: ProjectType.reuse,
      estimatedTimeMinutes: 30,
      videoUrl: 'https://www.youtube.com/watch?v=example',
    ));
    await db.insertProjectMaterial(
        ProjectMaterial(projectId: id, materialId: bottle, requiredQuantity: 2));
    await db.insertProjectMaterial(
        ProjectMaterial(projectId: id, materialId: jar, requiredQuantity: 1));
    await db.insertProjectStep(
        ProjectStep(projectId: id, stepNumber: 2, stepDescription: 'Add soil.'));
    await db.insertProjectStep(ProjectStep(
        projectId: id, stepNumber: 1, stepDescription: 'Cut the bottle.'));
    return id;
  }

  test('the 7 report tables are created', () async {
    final d = await db.database;
    final rows = await d.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'android_%'");
    expect(rows.map((r) => r['name']).toSet(), {
      'projects',
      'materials',
      'project_materials',
      'project_steps',
      'user_projects',
      'green_points',
      'environmental_impact',
    });
    expect(await db.isEmpty(), isTrue);
    expect(await db.getTotalGreenPoints(), 0);
  });

  test('insert and retrieve projects, materials, quantities and steps',
      () async {
    final id = await seed();
    expect((await db.getAllMaterials()).length, 2);
    expect(await db.getMaterialTypes(), ['Glass', 'Plastic']);
    expect((await db.getProjectsByType(ProjectType.reuse)).length, 1);
    expect(await db.getProjectsByType(ProjectType.recycling), isEmpty);

    final p = (await db.getProjectWithDetails(id))!;
    expect(p.title, 'Bottle Planter');
    expect(p.materials.length, 2);
    expect(
        p.materials.firstWhere((m) => m.materialName == 'Plastic Bottle')
            .requiredQuantity,
        2);
    expect(p.steps.map((s) => s.stepNumber), [1, 2]); // ordered
  });

  test('update project, material and quantity', () async {
    final id = await seed();
    final p = (await db.getProjectById(id))!;
    await db.updateProject(p.copyWith(estimatedTimeMinutes: 45));
    expect((await db.getProjectById(id))!.estimatedTimeMinutes, 45);

    final m = (await db.getAllMaterials()).first;
    await db.updateMaterial(m.copyWith(measurementUnit: 'item'));
    expect((await db.getMaterialById(m.materialId!))!.measurementUnit, 'item');

    await db.updateProjectMaterialQuantity(id, m.materialId!, 3.5);
    final pm = (await db.getProjectMaterials(id))
        .firstWhere((x) => x.materialId == m.materialId);
    expect(pm.requiredQuantity, 3.5);
  });

  test('start -> complete saves green points only once', () async {
    final id = await seed();

    await db.startProject(id);
    expect((await db.getUserProject(id))!.status, ProjectStatus.inProgress);
    expect((await db.getInProgressProjects()).length, 1);

    expect(await db.completeProject(id, 25), isTrue);
    expect(await db.getInProgressProjects(), isEmpty);
    expect((await db.getCompletedProjects()).length, 1);
    expect(await db.getProjectPoints(id), 25);
    expect(await db.getTotalGreenPoints(), 25);

    expect(await db.completeProject(id, 25), isFalse); // no double points
    expect(await db.getTotalGreenPoints(), 25);
  });

  test('favorites: toggle and keep after starting', () async {
    final id = await seed();
    expect(await db.toggleFavorite(id), isTrue);
    expect((await db.getUserProject(id))!.status, ProjectStatus.notStarted);
    expect((await db.getFavoriteProjects()).length, 1);

    await db.startProject(id);
    expect(await db.isFavorite(id), isTrue);

    expect(await db.toggleFavorite(id), isFalse);
    expect(await db.getFavoriteProjects(), isEmpty);
    expect((await db.getInProgressProjects()).length, 1);
  });

  test('environmental impact for a project', () async {
    final id = await seed();
    final rows = await db.getProjectEnvironmentalImpact(id);
    expect(rows.length, 2);
    final bottle = rows.firstWhere((r) => r['name'] == 'Plastic Bottle');
    expect(bottle['required_quantity'], 2);
    expect(bottle['environmental_benefits'], contains('landfills'));
    final jar = rows.firstWhere((r) => r['name'] == 'Glass Jar');
    expect(jar['environmental_harm'], isNull); // no impact row yet
  });

  test('deleting a project cascades', () async {
    final id = await seed();
    await db.completeProject(id, 10);
    await db.deleteProject(id);
    expect(await db.getProjectMaterials(id), isEmpty);
    expect(await db.getProjectSteps(id), isEmpty);
    expect(await db.getUserProject(id), isNull);
    expect(await db.getTotalGreenPoints(), 0);
  });

  test('reset user progress keeps content', () async {
    final id = await seed();
    await db.completeProject(id, 10);
    await db.setFavorite(id, true);
    await db.resetUserProgress();
    expect(await db.getTotalGreenPoints(), 0);
    expect(await db.getFavoriteProjects(), isEmpty);
    expect((await db.getAllProjects()).length, 1);
  });
}
