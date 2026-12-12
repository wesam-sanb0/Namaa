import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/recycling_project.dart';
import '../theme/app_theme.dart';
import 'project_details_screen.dart';

/// ProjectsScreen — browse all projects by category
/// (Recycling, Reuse, Arts & Crafts) and open ProjectDetailsScreen.
class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  static const String _all = 'All';
  final List<String> _categories = [_all, ...ProjectType.all];

  List<RecyclingProject> _projects = [];
  Set<int> _favoriteIds = {};
  String _selectedCategory = _all;
  String _search = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    try {
      final projects = _selectedCategory == _all
          ? await _db.getAllProjects()
          : await _db.getProjectsByType(_selectedCategory);
      final favorites = await _db.getFavoriteProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _favoriteIds = favorites.map((p) => p.projectId!).toSet();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<RecyclingProject> get _visibleProjects {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return _projects;
    return _projects
        .where((p) =>
            p.title.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q))
        .toList();
  }

  void _selectCategory(String category) {
    if (category == _selectedCategory) return;
    setState(() {
      _selectedCategory = category;
      _isLoading = true;
    });
    _loadProjects();
  }

  Future<void> _toggleFavorite(RecyclingProject project) async {
    final isFav = await _db.toggleFavorite(project.projectId!);
    if (!mounted) return;
    setState(() {
      isFav
          ? _favoriteIds.add(project.projectId!)
          : _favoriteIds.remove(project.projectId!);
    });
  }

  Future<void> _openDetails(RecyclingProject project) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectDetailsScreen(projectId: project.projectId!),
      ),
    );
    // Favorite / start may have changed on the details screen.
    _loadProjects();
  }

  static IconData iconForType(String type) {
    switch (type) {
      case ProjectType.recycling:
        return AppIcons.recycling;
      case ProjectType.reuse:
        return AppIcons.reuse;
      case ProjectType.artsAndCrafts:
        return AppIcons.crafts;
      default:
        return AppIcons.projects;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final projects = _visibleProjects;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: true,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(AppIcons.back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.spa_rounded, color: AppColors.primary),
            SizedBox(width: 6),
            Text(
              'Namaa',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadProjects,
        child: CustomScrollView(
          slivers: [
            // Header
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenPadding, 8, AppSizes.screenPadding, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
  children: [
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explore Projects',
            style: textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Creative ideas to reuse your materials.',
            style: textTheme.bodyMedium
                ?.copyWith(color: AppColors.unselected),
          ),
        ],
      ),
    ),
    const SizedBox(width: 12),
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.asset(
        'assets/images/projects_banner.png',
        width: 110,
        height: 100,
        fit: BoxFit.cover,
      ),
    ),
  ],
),
                    const SizedBox(height: 16),

                    // Search
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        hintText: 'Search for a project...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.unselected),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.buttonRadius),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category chips
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final c = _categories[i];
                          final selected = c == _selectedCategory;
                          return ChoiceChip(
                            selected: selected,
                            onSelected: (_) => _selectCategory(c),
                            showCheckmark: false,
                            avatar: Icon(
                              c == _all ? Icons.apps_rounded : iconForType(c),
                              size: 18,
                              color: selected
                                  ? Colors.white
                                  : AppColors.primary,
                            ),
                            label: Text(c),
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : AppColors.text,
                              fontWeight: FontWeight.w600,
                            ),
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.selected,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Grid / states
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (projects.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_off_rounded,
                          size: 48, color: AppColors.secondary),
                      const SizedBox(height: 12),
                      Text(
                        _search.isEmpty
                            ? 'No projects in this category yet.'
                            : 'No projects match "$_search".',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.unselected),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppSizes.screenPadding, 0,
                    AppSizes.screenPadding, AppSizes.sectionSpacing),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSizes.cardSpacing,
                    crossAxisSpacing: AppSizes.cardSpacing,
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _ProjectCard(
                      project: projects[i],
                      isFavorite:
                          _favoriteIds.contains(projects[i].projectId),
                      onTap: () => _openDetails(projects[i]),
                      onFavorite: () => _toggleFavorite(projects[i]),
                    ),
                    childCount: projects.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final RecyclingProject project;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _ProjectCard({
    required this.project,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 2,
      shadowColor: Colors.black12,
      borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image + heart
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProjectImage(path: project.imagePath, type: project.projectType),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: onFavorite,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFavorite
                              ? AppIcons.favorite
                              : AppIcons.favoriteOutline,
                          size: 18,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TypeChip(type: project.projectType, small: true),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(AppIcons.time,
                            size: 14, color: AppColors.unselected),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            project.estimatedTimeText,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.unselected),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.arrow_forward_rounded,
                              size: 16, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Project image from assets, with an icon fallback if the file is missing.
/// Shared with ProjectDetailsScreen.
class ProjectImage extends StatelessWidget {
  final String path;
  final String type;
  final double iconSize;

  const ProjectImage({
    super.key,
    required this.path,
    required this.type,
    this.iconSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.selected,
      alignment: Alignment.center,
      child: Icon(_ProjectsScreenState.iconForType(type),
          size: iconSize, color: AppColors.primary),
    );
    if (path.isEmpty) return fallback;
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

/// Small rounded label showing the project type. Shared with details screen.
class TypeChip extends StatelessWidget {
  final String type;
  final bool small;

  const TypeChip({super.key, required this.type, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 10, vertical: small ? 3 : 5),
      decoration: BoxDecoration(
        color: AppColors.selected,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_ProjectsScreenState.iconForType(type),
              size: small ? 12 : 16, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              type,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: small ? 11 : 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
