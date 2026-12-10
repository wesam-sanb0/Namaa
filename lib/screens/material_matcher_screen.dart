import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/material.dart' as model;
import '../models/project_material.dart';
import '../models/recycling_project.dart';

class MaterialMatcherScreen extends StatefulWidget {
  const MaterialMatcherScreen({super.key});

  @override
  State<MaterialMatcherScreen> createState() => _MaterialMatcherScreenState();
}

class _MaterialMatcherScreenState extends State<MaterialMatcherScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _isLoading = true;
  bool _hasSearched = false;

  final Map<String, _MatcherMaterialItem> _selectedItems = {
    'Plastic Bottles': const _MatcherMaterialItem(
      id: 1,
      name: 'Plastic Bottles',
      category: 'Bottle / PET',
      quantity: 4,
      icon: Icons.local_drink_outlined,
      imagePath: 'assets/images/plastic_bottles.jpg',
    ),
    'Cardboard': const _MatcherMaterialItem(
      id: 2,
      name: 'Cardboard',
      category: 'Box / Carton',
      quantity: 2,
      icon: Icons.inventory_2_outlined,
      imagePath: 'assets/images/cardboard_box.jpg',
    ),
  };

  final List<_MatcherMaterialItem> _catalog = const [
    _MatcherMaterialItem(
      id: 1,
      name: 'Plastic Bottles',
      category: 'Bottle / PET',
      quantity: 1,
      icon: Icons.local_drink_outlined,
      imagePath: 'assets/images/plastic_bottles.jpg',
    ),
    _MatcherMaterialItem(
      id: 2,
      name: 'Cardboard',
      category: 'Box / Carton',
      quantity: 1,
      icon: Icons.inventory_2_outlined,
      imagePath: 'assets/images/cardboard_box.jpg',
    ),
    _MatcherMaterialItem(
      id: 3,
      name: 'Glass Jars',
      category: 'Glass / Container',
      quantity: 1,
      icon: Icons.spa_outlined,
    ),
    _MatcherMaterialItem(
      id: 4,
      name: 'Tin Cans',
      category: 'Metal / Can',
      quantity: 1,
      icon: Icons.delete_outline,
    ),
  ];

  List<model.Material> _dbMaterials = [];
  List<ProjectMaterial> _dbProjectMaterials = [];
  List<RecyclingProject> _dbProjects = [];
  final Set<int> _favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    const t = Duration(seconds: 4);
    try {
      final materials = await _db.getAllMaterials().timeout(t);
      final pm = await _db.getAllProjectMaterials().timeout(t);
      final projects = await _db.getAllProjects().timeout(t);
      if (!mounted) return;
      setState(() {
        _dbMaterials = materials;
        _dbProjectMaterials = pm;
        _dbProjects = projects;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _updateQuantity(String key, int delta) {
    final item = _selectedItems[key];
    if (item == null) return;
    final nextQty = item.quantity + delta;
    setState(() {
      if (nextQty <= 0) {
        _selectedItems.remove(key);
      } else {
        _selectedItems[key] = item.copyWith(quantity: nextQty);
      }
      _hasSearched = false;
    });
  }

  void _removeMaterial(String key) {
    setState(() {
      _selectedItems.remove(key);
      _hasSearched = false;
    });
  }

  String? _resolveMaterialImage(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('bottle') || lower.contains('plastic')) {
      return 'assets/images/plastic_bottles.jpg';
    }
    if (lower.contains('cardboard') ||
        lower.contains('box') ||
        lower.contains('carton')) {
      return 'assets/images/cardboard_box.jpg';
    }
    return null;
  }

  String? _resolveProjectImage(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('desk') ||
        lower.contains('organizer') ||
        lower.contains('tray')) {
      return 'assets/images/desk_organizer.jpg';
    }
    if (lower.contains('planter')) {
      return 'assets/images/plastic_bottles.jpg';
    }
    if (lower.contains('lantern')) {
      return 'assets/images/cardboard_box.jpg';
    }
    return null;
  }

  Widget _buildSquareThumb({
    required double size,
    required double radius,
    required IconData fallbackIcon,
    String? imagePath,
    double iconSize = 24,
  }) {
    if (imagePath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: size,
          height: size,
          child: Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xFFE3E6D8),
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Icon(
                fallbackIcon,
                color: const Color(0xFF4F6636),
                size: iconSize,
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFE3E6D8),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        fallbackIcon,
        color: const Color(0xFF4F6636),
        size: iconSize,
      ),
    );
  }

  void _showAddMaterialSheet() {
    final extraDbItems = _dbMaterials
        .where(
          (m) => !_selectedItems.values.any(
            (s) => s.name.toLowerCase() == m.name.toLowerCase(),
      ),
    )
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFF7F4EB),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Material',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2815),
              ),
            ),
            const SizedBox(height: 12),
            ..._catalog
                .where((c) => !_selectedItems.containsKey(c.name))
                .map(
                  (c) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE3E6D8),
                  child: Icon(c.icon, color: const Color(0xFF4F6636)),
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2815),
                  ),
                ),
                subtitle: Text(c.category),
                trailing: const Icon(
                  Icons.add_circle,
                  color: Color(0xFF4F6636),
                ),
                onTap: () {
                  setState(() {
                    _selectedItems[c.name] = c.copyWith(quantity: 1);
                    _hasSearched = false;
                  });
                  Navigator.pop(ctx);
                },
              ),
            ),
            ...extraDbItems.map(
                  (m) => ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE3E6D8),
                  child: Icon(Icons.eco, color: Color(0xFF4F6636)),
                ),
                title: Text(
                  m.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2815),
                  ),
                ),
                subtitle: Text(m.type),
                trailing: const Icon(
                  Icons.add_circle,
                  color: Color(0xFF4F6636),
                ),
                onTap: () {
                  setState(() {
                    _selectedItems[m.name] = _MatcherMaterialItem(
                      id: m.materialId ?? (_selectedItems.length + 10),
                      name: m.name,
                      category: m.type,
                      quantity: 1,
                      icon: Icons.eco,
                      imagePath: _resolveMaterialImage(m.name),
                    );
                    _hasSearched = false;
                  });
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_RecommendedProjectItem> get _recommendedProjects {
    if (_selectedItems.isEmpty) return [];

    final selectedNames =
    _selectedItems.keys.map((e) => e.toLowerCase()).toSet();

    final dbMatchedIds = _dbProjectMaterials
        .where((pm) {
      final mat = _dbMaterials.where((m) => m.materialId == pm.materialId);
      if (mat.isEmpty) return false;
      return selectedNames.contains(mat.first.name.toLowerCase());
    })
        .map((pm) => pm.projectId)
        .toSet();

    final fromDb = _dbProjects
        .where((p) => p.projectId != null && dbMatchedIds.contains(p.projectId))
        .map(
          (p) => _RecommendedProjectItem(
        id: p.projectId!,
        title: p.title,
        materials: _selectedItems.keys.take(2).toList(),
        durationText: p.estimatedTimeText,
        difficulty: p.projectType,
        icon: Icons.eco,
        imagePath: _resolveProjectImage(p.title),
      ),
    )
        .toList();

    if (fromDb.isNotEmpty) return fromDb;

    const sampleProjects = <_RecommendedProjectItem>[
      _RecommendedProjectItem(
        id: 101,
        title: 'Desk Organizer',
        materials: ['Plastic Bottles', 'Cardboard'],
        durationText: '30 min',
        difficulty: 'Easy',
        icon: Icons.edit_note_outlined,
        imagePath: 'assets/images/desk_organizer.jpg',
      ),
      _RecommendedProjectItem(
        id: 102,
        title: 'Decorative Lantern',
        materials: ['Cardboard'],
        durationText: '45 min',
        difficulty: 'Medium',
        icon: Icons.lightbulb_outline,
        imagePath: 'assets/images/cardboard_box.jpg',
      ),
      _RecommendedProjectItem(
        id: 103,
        title: 'Self-Watering Planter',
        materials: ['Plastic Bottles'],
        durationText: '20 min',
        difficulty: 'Easy',
        icon: Icons.yard_outlined,
        imagePath: 'assets/images/plastic_bottles.jpg',
      ),
    ];

    final filtered = sampleProjects
        .where(
          (proj) => proj.materials.any(
            (mat) => selectedNames.contains(mat.toLowerCase()),
      ),
    )
        .toList();

    return filtered.isEmpty ? sampleProjects : filtered;
  }

  void _openProjectSheet(_RecommendedProjectItem proj) {
    // TODO (Team): Navigate directly to ProjectDetailsScreen passing the selected project
    // instead of opening this temporary preview sheet.
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFF7F4EB),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildSquareThumb(
                  size: 64,
                  radius: 14,
                  fallbackIcon: proj.icon,
                  imagePath: proj.imagePath,
                  iconSize: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    proj.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2815),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Duration: ${proj.durationText} • Level: ${proj.difficulty}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4F6636),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Materials: ${proj.materials.join(' • ')}',
              style: const TextStyle(fontSize: 14, color: Color(0xFF474F3E)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F6636),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leafShape({
    required Color color,
    required double width,
    required double height,
    required double angle,
  }) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(width),
              bottomRight: Radius.circular(width),
              topRight: Radius.circular(width * 0.25),
              bottomLeft: Radius.circular(width * 0.25),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSelected = _selectedItems.length;
    final projects = _recommendedProjects;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4EB),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFECE6D8),
                      const Color(0xFFF7F4EB).withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.35],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -26,
            top: -18,
            child: _leafShape(
              color: const Color(0xFF9EB386).withValues(alpha: 0.34),
              width: 115,
              height: 75,
              angle: 0.55,
            ),
          ),
          Positioned(
            right: -24,
            top: 26,
            child: _leafShape(
              color: const Color(0xFF8DA870).withValues(alpha: 0.30),
              width: 110,
              height: 62,
              angle: -0.45,
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Material(
                      color: const Color(0xFFECE9DF),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(
                            Icons.arrow_back,
                            color: Color(0xFF28331B),
                          ),
                        ),
                      ),
                    ),
                    const Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.eco,
                              color: Color(0xFF435D2B),
                              size: 24,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Namaa',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF28331B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Recycle • Create • Sustain',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF555E4B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 86,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE7DA),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 34,
                            color: Color(0xFF9C7248),
                          ),
                          Icon(
                            Icons.recycling,
                            size: 20,
                            color: Color(0xFF4F6636),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Material Matcher',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1F2815),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Select the materials you have and their quantities to find suitable creative projects.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: Color(0xFF474F3E),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 96,
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFF9EB386),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECEBE1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE0DDD0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.layers_outlined,
                                color: Color(0xFF6B7B4E),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Your Materials',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1F2815),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDE3D1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'Materials selected: $totalSelected',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF3E4A30),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedItems.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'No materials selected yet. Tap below to add.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF474F3E),
                            ),
                          ),
                        )
                      else
                        ..._selectedItems.entries.map((entry) {
                          final item = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F7F1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                _buildSquareThumb(
                                  size: 44,
                                  radius: 10,
                                  fallbackIcon: item.icon,
                                  imagePath: item.imagePath ??
                                      _resolveMaterialImage(item.name),
                                  iconSize: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1F2815),
                                        ),
                                      ),
                                      Text(
                                        '(${item.category})',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF555E4B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      _updateQuantity(entry.key, -1),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3E6D8),
                                      borderRadius:
                                      BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.remove,
                                      size: 16,
                                      color: Color(0xFF3E4A30),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 32,
                                  child: Text(
                                    '${item.quantity}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1F2815),
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      _updateQuantity(entry.key, 1),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3E6D8),
                                      borderRadius:
                                      BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      size: 16,
                                      color: Color(0xFF3E4A30),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => _removeMaterial(entry.key),
                                  child: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                    color: Color(0xFF9C7248),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      const SizedBox(height: 2),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF28331B),
                            side: const BorderSide(
                              color: Color(0xFFD5D0C3),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                          onPressed: _showAddMaterialSheet,
                          icon: const Icon(
                            Icons.add_circle_outline,
                            size: 18,
                          ),
                          label: const Text(
                            'Add another material',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5A7341),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    onPressed: () {
                      setState(() => _hasSearched = true);
                    },
                    icon: const Icon(Icons.recycling, size: 22),
                    label: const Text(
                      'Find Projects',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.eco,
                          color: Color(0xFF435D2B),
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Recommended Projects',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F2815),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDE3D1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${projects.length} Projects Found',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3E4A30),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (projects.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE4D7),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Add materials above and tap Find Projects to see recommendations.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF474F3E),
                      ),
                    ),
                  )
                else
                  ...projects.map((proj) {
                    final isFav = _favoriteIds.contains(proj.id);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: _hasSearched
                            ? const Color(0xFFFAF8F2)
                            : const Color(0xFFF6F3EA),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _hasSearched
                              ? const Color(0xFF9EB386)
                              : const Color(0xFFE5E1D5),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _openProjectSheet(proj),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              _buildSquareThumb(
                                size: 64,
                                radius: 14,
                                fallbackIcon: proj.icon,
                                imagePath: proj.imagePath,
                                iconSize: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      proj.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1F2815),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: proj.materials
                                          .map(
                                            (m) => Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFFE7EAE0,
                                            ),
                                            borderRadius:
                                            BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Text(
                                            m,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(
                                                0xFF3E4A30,
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                          .toList(),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${proj.durationText}  •  ${proj.difficulty}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF555E4B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  InkWell(
                                    onTap: () {
                                      // TODO (Team): Sync favorite toggle with SQLite / MyProjectsScreen Favorites tab.
                                      setState(() {
                                        if (isFav) {
                                          _favoriteIds.remove(proj.id);
                                        } else {
                                          _favoriteIds.add(proj.id);
                                        }
                                      });
                                    },
                                    child: Icon(
                                      isFav
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: const Color(0xFF9C7248),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF5A7341),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.chevron_right,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MatcherMaterialItem {
  final int id;
  final String name;
  final String category;
  final int quantity;
  final IconData icon;
  final String? imagePath;

  const _MatcherMaterialItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.icon,
    this.imagePath,
  });

  _MatcherMaterialItem copyWith({
    int? id,
    String? name,
    String? category,
    int? quantity,
    IconData? icon,
    String? imagePath,
  }) {
    return _MatcherMaterialItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      icon: icon ?? this.icon,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}

class _RecommendedProjectItem {
  final int id;
  final String title;
  final List<String> materials;
  final String durationText;
  final String difficulty;
  final IconData icon;
  final String? imagePath;

  const _RecommendedProjectItem({
    required this.id,
    required this.title,
    required this.materials,
    required this.durationText,
    required this.difficulty,
    required this.icon,
    this.imagePath,
  });
}