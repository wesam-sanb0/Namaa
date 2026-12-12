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
    final db = DatabaseHelper.instance;
    if (!await db.isEmpty()) return;

    // ---------------------------------------------------------------- materials
    final ids = <String, int>{};
    for (final m in _materials) {
      ids[m.name] = await db.insertMaterial(m);
    }

    // ----------------------------------------------------- environmental impact
    for (final e in _impacts) {
      await db.insertEnvironmentalImpact(
        materialId: ids[e.material]!,
        environmentalHarm: e.harm,
        environmentalBenefits: e.benefits,
        statistics: e.statistics,
        sourceUrl: e.sourceUrl,
      );
    }

    // --------------------------------------------- projects, materials, steps
    for (final p in _projects) {
      final projectId = await db.insertProject(p.project);
      for (final entry in p.materials.entries) {
        await db.insertProjectMaterial(ProjectMaterial(
          projectId: projectId,
          materialId: ids[entry.key]!,
          requiredQuantity: entry.value,
        ));
      }
      for (var i = 0; i < p.steps.length; i++) {
        await db.insertProjectStep(ProjectStep(
          projectId: projectId,
          stepNumber: i + 1,
          stepDescription: p.steps[i],
        ));
      }
    }
  }

  static String _youtube(String query) =>
      'https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent(query)}';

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
    model.Material(name: 'Old T-Shirt', type: 'Fabric', measurementUnit: 'piece'),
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
      'Old T-Shirt',
      'Textile production uses large amounts of water and energy, and most discarded clothes end up in landfills or are burned.',
      'Reusing an old T-shirt keeps textiles out of landfills and saves the water and energy needed to make a new product.',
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
        title: 'Hanging Bottle Planter',
        description:
            'Turn empty plastic bottles into hanging planters for herbs or small plants.',
        imagePath: 'assets/images/hanging_planter.png',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 30,
        videoUrl: _youtube('DIY hanging plastic bottle planter'),
      ),
      {'Plastic Bottle': 2},
      [
        'Clean the bottles and remove the labels.',
        'Cut an opening on the side of each bottle.',
        'Make small drainage holes in the bottom and two holes at the top for the string.',
        'Add soil and plants, then hang the bottles with string.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Bottle Bird Feeder',
        description:
            'Make a simple bird feeder from a plastic bottle and hang it in your garden or balcony.',
        imagePath: 'assets/images/bird_feeder.jpg',
        projectType: ProjectType.recycling,
        estimatedTimeMinutes: 25,
        videoUrl: _youtube('DIY plastic bottle bird feeder'),
      ),
      {'Plastic Bottle': 1},
      [
        'Clean and dry the bottle.',
        'Cut two small holes on opposite sides near the bottom.',
        'Push a wooden spoon or stick through the holes as a perch.',
        'Fill the bottle with bird seed, close it and hang it outside.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Cardboard Desk Organizer',
        description:
            'Build a desk organizer for pens and tools from a cardboard box and paper rolls.',
        imagePath: 'assets/images/cardboard_organizer.png',
        projectType: ProjectType.recycling,
        estimatedTimeMinutes: 40,
        videoUrl: _youtube('DIY cardboard desk organizer'),
      ),
      {'Cardboard Box': 1, 'Toilet Paper Roll': 3},
      [
        'Cut the cardboard box to make a low base.',
        'Cut the paper rolls to different heights.',
        'Glue the rolls inside the base to make compartments.',
        'Decorate the organizer with paint or paper.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Jar Candle Lantern',
        description:
            'Turn a used glass jar into a beautiful lantern for your room or garden.',
        imagePath: 'assets/images/jar_lantern.png',
        projectType: ProjectType.artsAndCrafts,
        estimatedTimeMinutes: 30,
        videoUrl: _youtube('DIY mason jar lantern'),
      ),
      {'Glass Jar': 1},
      [
        'Clean the jar and remove the label.',
        'Wrap rope or twine around the jar and secure it with glue.',
        'Make a simple net or pattern with the rope for decoration.',
        'Place a candle or LED lights inside the jar.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'No-Sew T-Shirt Tote Bag',
        description:
            'Turn an old T-shirt into a reusable shopping bag without sewing.',
        imagePath: 'assets/images/tshirt_tote.jpg',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 20,
        videoUrl: _youtube('no sew t-shirt tote bag'),
      ),
      {'Old T-Shirt': 1},
      [
        'Cut off the sleeves of the T-shirt.',
        'Cut a wider neck opening to make the bag handles.',
        'Cut short strips along the bottom edge.',
        'Tie the front and back strips together to close the bottom.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Tin Can Herb Pots',
        description:
            'Reuse tin cans as small pots for growing herbs in the kitchen.',
        imagePath: 'assets/images/tin_can_pots.jpg',
        projectType: ProjectType.reuse,
        estimatedTimeMinutes: 35,
        videoUrl: _youtube('DIY tin can herb planters'),
      ),
      {'Tin Can': 3},
      [
        'Wash the cans and remove the labels carefully.',
        'Make drainage holes in the bottom of each can.',
        'Paint or decorate the outside of the cans.',
        'Fill with soil and plant the herbs.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Paper Roll Pencil Holder',
        description:
            'Make a colorful pencil holder from empty toilet paper rolls.',
        imagePath: 'assets/images/pencil_holder.jpg',
        projectType: ProjectType.artsAndCrafts,
        estimatedTimeMinutes: 25,
        videoUrl: _youtube('toilet paper roll pencil holder DIY'),
      ),
      {'Toilet Paper Roll': 4, 'Cardboard Box': 1},
      [
        'Cut a square base from the cardboard box.',
        'Paint or cover the paper rolls with colored paper.',
        'Glue the rolls standing up on the base.',
        'Let it dry, then add your pens and pencils.',
      ],
    ),
    _SeedProject(
      RecyclingProject(
        title: 'Woven Newspaper Basket',
        description:
            'Roll and weave old newspapers into a strong storage basket.',
        imagePath: 'assets/images/newspaper_basket.jpg',
        projectType: ProjectType.artsAndCrafts,
        estimatedTimeMinutes: 90,
        videoUrl: _youtube('DIY newspaper basket weaving'),
      ),
      {'Newspaper': 20, 'Cardboard Box': 1},
      [
        'Roll the newspaper sheets tightly into thin tubes and glue the ends.',
        'Cut a base from the cardboard and glue tubes around its edge.',
        'Weave more tubes in and out of the standing tubes.',
        'Fold the ends inside and coat the basket with glue or paint.',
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

