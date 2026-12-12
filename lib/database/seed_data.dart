import '../models/material.dart' as model;
import '../models/project_material.dart';
import '../models/project_step.dart';
import '../models/recycling_project.dart';
import 'database_helper.dart';

/// Initial content of Namaa: materials, projects, required quantities,
/// steps, YouTube tutorials and environmental information.
///
/// Inserted once, on the first launch (when the projects table is empty).
/// Images: put the files in assets/images/ with the names used below.
/// If an image is missing, the screens show an icon instead.
class SeedData {
  static Future<void> ensureLoaded() async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final projects = await txn.query(
        DatabaseHelper.tableProjects,
        columns: ['project_id'],
        limit: 1,
      );
      if (projects.isNotEmpty) return;

      final ids = <String, int>{};
      for (final material in _materials) {
        final existing = await txn.query(
          DatabaseHelper.tableMaterials,
          columns: ['material_id'],
          where: 'name = ? AND type = ? AND measurement_unit = ?',
          whereArgs: [material.name, material.type, material.measurementUnit],
          limit: 1,
        );
        ids[material.name] = existing.isEmpty
            ? await txn.insert(DatabaseHelper.tableMaterials, material.toMap())
            : existing.first['material_id'] as int;
      }

      final batch = txn.batch();
      for (final impact in _impacts) {
        final values = {
          'environmental_harm': impact.harm,
          'environmental_benefits': impact.benefits,
          'statistics': impact.statistics,
          'source_url': impact.sourceUrl,
        };
        final materialId = ids[impact.material]!;
        final updated = await txn.update(
          DatabaseHelper.tableEnvironmentalImpact,
          values,
          where: 'material_id = ?',
          whereArgs: [materialId],
        );
        if (updated == 0) {
          batch.insert(DatabaseHelper.tableEnvironmentalImpact, {
            'material_id': materialId,
            ...values,
          });
        }
      }

      for (final seed in _projects) {
        final projectId = await txn.insert(
          DatabaseHelper.tableProjects,
          seed.project.toMap(),
        );
        for (final entry in seed.materials.entries) {
          batch.insert(
            DatabaseHelper.tableProjectMaterials,
            ProjectMaterial(
              projectId: projectId,
              materialId: ids[entry.key]!,
              requiredQuantity: entry.value,
            ).toMap(),
          );
        }
        for (final (index, step) in seed.steps.indexed) {
          batch.insert(
            DatabaseHelper.tableProjectSteps,
            ProjectStep(
              projectId: projectId,
              stepNumber: index + 1,
              stepDescription: step,
            ).toMap(),
          );
        }
      }
      await batch.commit(noResult: true);
    });
  }

  // ===========================================================================
  // Materials
  // ===========================================================================
  static const _materials = <model.Material>[
    model.Material(name: 'Plastic Bottle', type: 'Plastic', measurementUnit: 'piece'),
    model.Material(name: 'Plastic Container', type: 'Plastic', measurementUnit: 'piece'),
    model.Material(name: 'Glass Jar', type: 'Glass', measurementUnit: 'piece'),
    model.Material(name: 'Cardboard Box', type: 'Paper', measurementUnit: 'piece'),
    model.Material(name: 'Toilet Paper Roll', type: 'Paper', measurementUnit: 'piece'),
    model.Material(name: 'Newspaper', type: 'Paper', measurementUnit: 'sheet'),
    model.Material(name: 'Old Jeans', type: 'Fabric', measurementUnit: 'piece'),
    model.Material(name: 'Tin Can', type: 'Metal', measurementUnit: 'piece'),
  ];

  // ===========================================================================
  // Environmental impact (one row per material)
  // ===========================================================================
  static const _impacts = <_Impact>[
    _Impact(
      'Plastic Bottle',
      'Plastic bottles can take hundreds of years to break down. They end up in landfills and oceans, where they break into microplastics that harm wildlife.',
      'Reusing a bottle keeps it out of landfills and the sea, and reduces the demand for new plastic made from oil.',
      'Plastic waste is projected to nearly triple by 2060 if current trends continue.',
      'https://www.unep.org/interactives/beat-plastic-pollution/',
    ),
    _Impact(
      'Plastic Container',
      'Plastic containers are often single-use and many are not recycled. In landfills they persist for centuries and can release chemicals into soil and water.',
      'Giving a container a second use delays it becoming waste and saves the energy and resources needed to make a new one.',
      'Plastic waste is projected to nearly triple by 2060 if current trends continue.',
      'https://www.unep.org/interactives/beat-plastic-pollution/',
    ),
    _Impact(
      'Glass Jar',
      'Glass does not biodegrade. A jar sent to landfill can stay there practically forever and takes up space.',
      'Reusing jars saves the high energy needed to melt and produce new glass, which also means fewer emissions.',
      'Glass can be recycled endlessly without any loss in quality or purity.',
      'https://www.gpi.org/facts-about-glass-recycling',
    ),
    _Impact(
      'Cardboard Box',
      'Cardboard in landfills produces methane, a strong greenhouse gas, as it breaks down without oxygen. Making new boxes uses trees, water and energy.',
      'Reusing cardboard keeps it out of landfills and reduces the need to cut trees for new paper products.',
      'Paper and paperboard are the largest category of municipal solid waste in the United States, at about 23% of the total.',
      'https://www.epa.gov/facts-and-figures-about-materials-waste-and-recycling/paper-and-paperboard-material-specific-data',
    ),
    _Impact(
      'Toilet Paper Roll',
      'Paper rolls are usually thrown away with general waste, adding to landfill volume and methane emissions.',
      'Turning rolls into useful items gives them a second life and reduces demand for new paper and plastic products.',
      'Paper and paperboard are the largest category of municipal solid waste in the United States, at about 23% of the total.',
      'https://www.epa.gov/facts-and-figures-about-materials-waste-and-recycling/paper-and-paperboard-material-specific-data',
    ),
    _Impact(
      'Newspaper',
      'Discarded newspapers add to landfill volume and release methane as they decompose.',
      'Reusing newspaper for crafts extends its life and reduces the need for new paper and plastic materials.',
      'Paper and paperboard are the largest category of municipal solid waste in the United States, at about 23% of the total.',
      'https://www.epa.gov/facts-and-figures-about-materials-waste-and-recycling/paper-and-paperboard-material-specific-data',
    ),
    _Impact(
      'Old Jeans',
      'Textile production uses large amounts of water and energy, and most discarded clothes end up in landfills or are burned.',
      'Reusing old jeans keeps textiles out of landfills and saves the water and energy needed to make a new product.',
      'About 17 million tons of textile waste were generated in the U.S. in 2018, and only about 15% was recycled.',
      'https://www.epa.gov/facts-and-figures-about-materials-waste-and-recycling/textiles-material-specific-data',
    ),
    _Impact(
      'Tin Can',
      'Producing metal from raw ore requires mining and a lot of energy. Cans thrown away waste a material that could be used again and again.',
      'Reusing cans saves raw materials and the energy needed to produce new metal.',
      'About 71% of steel cans were recycled in the U.S. in 2018.',
      'https://www.epa.gov/facts-and-figures-about-materials-waste-and-recycling/ferrous-metals-material-specific-data',
    ),
  ];

  // ===========================================================================
  // Projects
  // ===========================================================================
  static final _projects = <_SeedProject>[
    _SeedProject(
      RecyclingProject(
        title: 'Hanging Planter',
        description: 'Turn two plastic bottles into hanging planters.',
        imagePath: 'assets/images/hanging_planter.jpg',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 30,
        videoUrl: 'https://www.youtube.com/watch?v=nMjNSSKDMyU',
      ),
      {'Plastic Bottle': 2},
      [
        'Wash the bottles and remove the labels.',
        'Cut a planting opening in each bottle and add drainage holes.',
        'Add soil and a small plant, then attach string and hang the bottles.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Desk Organizer',
        description: 'Make a cardboard organizer for pencils and stationery.',
        imagePath: 'assets/images/desk_organizer.jpg',
        projectType: ProjectType.recycling,
        estimatedTimeMinutes: 20,
        videoUrl: 'https://www.youtube.com/watch?v=ogZyPG_6zto',
      ),
      {'Cardboard Box': 1, 'Toilet Paper Roll': 3},
      [
        'Cut the cardboard into a base and dividers.',
        'Trim and glue the paper rolls inside as pen compartments.',
        'Cover rough edges with paper and decorate the organizer.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Upcycled Jar Lantern',
        description: 'Decorate a glass jar with twine and battery-powered lights.',
        imagePath: 'assets/images/jar_lantern.jpg',
        projectType: ProjectType.artsAndCrafts,
        estimatedTimeMinutes: 30,
        videoUrl: 'https://www.youtube.com/watch?v=G3LvvX1pLAk',
      ),
      {'Glass Jar': 1},
      [
        'Wash and dry the jar.',
        'Wrap twine around the outside and tie it securely.',
        'Place a battery-powered LED string inside the jar.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Upcycled Tote Bag',
        description: 'Sew a reusable tote from an old pair of jeans.',
        imagePath: 'assets/images/denim_tote.jpg',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 60,
        videoUrl: 'https://www.youtube.com/watch?v=u0pZnL9LVdQ',
      ),
      {'Old Jeans': 1},
      [
        'Cut two matching denim panels and two handle strips.',
        'Sew the panels together along the sides and bottom.',
        'Hem the top opening and sew the handles securely in place.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Decorative Lantern',
        description: 'Make a cardboard house lantern with a battery-powered light.',
        imagePath: 'assets/images/decorative_lantern.jpg',
        projectType: ProjectType.artsAndCrafts,
        estimatedTimeMinutes: 45,
        videoUrl: 'https://www.youtube.com/watch?v=fzb4opVDjNs',
      ),
      {'Cardboard Box': 1},
      [
        'Draw and cut the house walls, roof and window openings.',
        'Glue the walls together and attach the roof.',
        'Place a battery-powered LED tea light inside the house.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Self-Watering Planter',
        description: 'Make a planter with a reservoir from a plastic bottle.',
        imagePath: 'assets/images/self_watering_planter.jpg',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 20,
        videoUrl: 'https://www.youtube.com/watch?v=4JCQ1q96HnQ',
      ),
      {'Plastic Bottle': 1},
      [
        'Wash and cut the bottle in half, then cover the cut edges with tape.',
        'Thread a cloth wick through the bottle neck and invert the top into the bottom.',
        'Add water to the reservoir and soil and a plant to the upper half.',
      ],
    ),
  ];
}

class _Impact {
  final String material;
  final String harm;
  final String benefits;
  final String statistics;
  final String sourceUrl;

  const _Impact(
      this.material, this.harm, this.benefits, this.statistics, this.sourceUrl);
}

class _SeedProject {
  final RecyclingProject project;
  final Map<String, double> materials; // material name -> required quantity
  final List<String> steps;

  _SeedProject(this.project, Map<String, num> materials, this.steps)
      : materials = materials.map((k, v) => MapEntry(k, v.toDouble()));
}
