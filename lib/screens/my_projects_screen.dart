import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/recycling_project.dart';
import '../services/green_points_calculator.dart';
import '../theme/app_theme.dart';
import 'environmental_impact_screen.dart';
import 'home_screen.dart';
import 'project_details_screen.dart';
import 'projects_screen.dart' show ProjectImage, ProjectsScreen;

/// MyProjectsScreen (report 2.1.1 #5, 3.5) — the user's saved activities in
/// three categories within one screen: In Progress, Completed and Favorites.
///
/// - In Progress: "Mark as Completed" records the project as completed and
///   awards Green Points (GreenPointsCalculator.completeProject).
/// - Completed: shows the points earned and a "View Impact" action that opens
///   EnvironmentalImpactScreen for that project.
/// - Favorites: open a project's details or remove it from Favorites.
///   Changing the favorite indicator never changes the project's status.
/// Data is reloaded after every change and when returning from another screen.
class MyProjectsScreen extends StatefulWidget {
  /// 0 = In Progress, 1 = Completed, 2 = Favorites.
  final int initialTab;

  const MyProjectsScreen({super.key, this.initialTab = 0});

  @override
  State<MyProjectsScreen> createState() => _MyProjectsScreenState();
}

class _MyProjectsScreenState extends State<MyProjectsScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final GreenPointsCalculator _calculator = GreenPointsCalculator();

  // main.dart does not apply AppTheme, so buttons get the app colors here
  // (same approach as ProjectDetailsScreen).
  static final ButtonStyle _filledStyle = FilledButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    minimumSize: const Size(0, AppSizes.buttonHeight),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
    ),
  );
  static final ButtonStyle _outlinedStyle = OutlinedButton.styleFrom(
    foregroundColor: AppColors.primary,
    minimumSize: const Size(0, AppSizes.buttonHeight),
    side: const BorderSide(color: AppColors.primary),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
    ),
  );
  static final ButtonStyle _textStyle =
      TextButton.styleFrom(foregroundColor: AppColors.primary);

  late final TabController _tabController;

  List<RecyclingProject> _inProgress = [];
  List<RecyclingProject> _completed = [];
  List<RecyclingProject> _favorites = [];
  Set<int> _favoriteIds = {};
  Set<int> _completedIds = {};

  /// project_id -> Green Points (earned if completed, otherwise the preview).
  Map<int, int> _projectPoints = {};

  bool _isLoading = true;
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2).toInt(),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) setState(() {});
    });
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final inProgress = await _db.getInProgressProjects();
      final completed = await _db.getCompletedProjects();
      final favorites = await _db.getFavoriteProjects();
      final completedIds = completed.map((p) => p.projectId!).toSet();

      final points = <int, int>{};
      for (final p in completed) {
        points[p.projectId!] = await _db.getProjectPoints(p.projectId!);
      }
      for (final p in [...inProgress, ...favorites]) {
        final id = p.projectId!;
        if (points.containsKey(id)) continue;
        try {
          points[id] = await _calculator.previewProjectPoints(id);
        } catch (_) {
          // A material type without a reward weight — show no points.
        }
      }

      if (!mounted) return;
      setState(() {
        _inProgress = inProgress;
        _completed = completed;
        _favorites = favorites;
        _favoriteIds = favorites.map((p) => p.projectId!).toSet();
        _completedIds = completedIds;
        _projectPoints = points;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  // ---------------------------------------------------------------- actions

  Future<void> _openDetails(RecyclingProject project) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectDetailsScreen(projectId: project.projectId!),
      ),
    );
    _loadData(); // status / favorite may have changed
  }

  Future<void> _openImpact(RecyclingProject project) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EnvironmentalImpactScreen(projectId: project.projectId),
      ),
    );
  }

  Future<void> _openBrowse() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProjectsScreen()),
    );
    _loadData();
  }

  Future<void> _openOverallImpact() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EnvironmentalImpactScreen()),
    );
    _loadData();
  }

  Future<void> _toggleFavorite(RecyclingProject project) async {
    final isFav = await _db.toggleFavorite(project.projectId!);
    await _loadData();
    _showMessage(isFav ? 'Added to Favorites' : 'Removed from Favorites');
  }

  Future<void> _completeProject(RecyclingProject project) async {
    final id = project.projectId!;
    final preview = _projectPoints[id];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.dialogRadius),
        ),
        title: const Text('Complete project?'),
        content: Text(
          preview == null
              ? 'Mark "${project.title}" as completed?'
              : 'Mark "${project.title}" as completed and earn '
                  '$preview Green Points?',
        ),
        actions: [
          TextButton(
            style: _textStyle,
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: _filledStyle,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(id));
    bool ok;
    try {
      ok = await _calculator.completeProject(id);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busyIds.remove(id));

    if (!ok) {
      _showMessage('Could not complete this project.');
      return;
    }
    await _loadData();
    if (!mounted) return;
    _tabController.animateTo(1); // the project now appears under Completed
    _showCompletedSheet(project, _projectPoints[id] ?? preview ?? 0);
  }

  void _showCompletedSheet(RecyclingProject project, int earned) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSizes.dialogRadius)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.selected,
              child:
                  Icon(AppIcons.completed, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            const Text(
              'Project completed!',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text),
            ),
            const SizedBox(height: 6),
            Text(
              '"${project.title}" was moved to Completed.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.text),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(AppIcons.greenPoints, color: AppColors.accent),
                const SizedBox(width: 6),
                Text(
                  '+$earned Green Points',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: _filledStyle,
                onPressed: () {
                  Navigator.pop(ctx);
                  _openImpact(project);
                },
                icon: const Icon(AppIcons.impact),
                label: const Text('View Impact'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                style: _textStyle,
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _onNavTap(int index) {
    switch (index) {
      case 0: // Home
        if (Navigator.canPop(context)) {
          // Normal flow: My Projects was opened from Home.
          Navigator.popUntil(context, (route) => route.isFirst);
        } else {
          // My Projects is the first screen (e.g. while testing).
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
        break;
      case 1: // Projects
        _openBrowse();
        break;
      case 2: // My Projects (this screen)
        break;
      case 3: // Impact
        _openOverallImpact();
        break;
    }
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 68,
        leading: Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(AppIcons.back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const _NamaaTitle(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding, 4, AppSizes.screenPadding, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.folder_outlined,
                        size: 32, color: AppColors.text),
                    SizedBox(width: 10),
                    Text(
                      'My Projects',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Track your progress, completed projects, and favorites.',
                  style: TextStyle(fontSize: 14, color: AppColors.unselected),
                ),
                const SizedBox(height: 16),
                _tabBar(),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _projectList(
                        title: 'In Progress Projects',
                        projects: _inProgress,
                        emptyIcon: AppIcons.inProgress,
                        emptyText: 'You have no projects in progress.\n'
                            'Browse projects and tap Start Project to begin.',
                        builder: _inProgressCard,
                      ),
                      _projectList(
                        title: 'Completed Projects',
                        projects: _completed,
                        emptyIcon: AppIcons.completed,
                        emptyText: 'No completed projects yet.\n'
                            'Finish a project to earn Green Points.',
                        builder: _completedCard,
                      ),
                      _projectList(
                        title: 'Favorite Projects',
                        projects: _favorites,
                        emptyIcon: AppIcons.favoriteOutline,
                        emptyText: 'No favorites yet.\n'
                            'Tap the heart on a project to save it for later.',
                        builder: _favoriteCard,
                      ),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  Widget _tabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.selected.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(28),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.text,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        tabs: [
          _tab(Icons.timelapse_rounded, 'In Progress (${_inProgress.length})'),
          _tab(Icons.check_circle_outline_rounded,
              'Completed (${_completed.length})'),
          _tab(AppIcons.favoriteOutline, 'Favorites (${_favorites.length})'),
        ],
      ),
    );
  }

  Tab _tab(IconData icon, String text) {
    return Tab(
      height: 44,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 4),
            Text(text),
          ],
        ),
      ),
    );
  }

  Widget _projectList({
    required String title,
    required List<RecyclingProject> projects,
    required IconData emptyIcon,
    required String emptyText,
    required Widget Function(RecyclingProject) builder,
  }) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSizes.screenPadding, 20,
            AppSizes.screenPadding, AppSizes.sectionSpacing),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                '${projects.length} '
                '${projects.length == 1 ? 'Project' : 'Projects'}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.cardSpacing),
          if (projects.isEmpty)
            _emptyState(emptyIcon, emptyText)
          else
            for (final p in projects) ...[
              builder(p),
              const SizedBox(height: AppSizes.cardSpacing),
            ],
        ],
      ),
    );
  }

  Widget _emptyState(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 52, color: AppColors.secondary),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14, height: 1.4, color: AppColors.unselected),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: _outlinedStyle,
            onPressed: _openBrowse,
            icon: const Icon(AppIcons.projects),
            label: const Text('Browse Projects'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ cards

  Widget _inProgressCard(RecyclingProject p) {
    final busy = _busyIds.contains(p.projectId);
    return _ProjectCard(
      project: p,
      points: _projectPoints[p.projectId],
      pointsLabel: 'Green Points',
      isFavorite: _favoriteIds.contains(p.projectId),
      onTap: () => _openDetails(p),
      onFavorite: () => _toggleFavorite(p),
      action: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: _filledStyle,
          onPressed: busy ? null : () => _completeProject(p),
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(AppIcons.completed),
          label: const Text('Mark as Completed'),
        ),
      ),
    );
  }

  Widget _completedCard(RecyclingProject p) {
    return _ProjectCard(
      project: p,
      points: _projectPoints[p.projectId] ?? 0,
      pointsLabel: 'Green Points earned',
      isFavorite: _favoriteIds.contains(p.projectId),
      onTap: () => _openDetails(p),
      onFavorite: () => _toggleFavorite(p),
      badge: const _StatusBadge(
          icon: AppIcons.completed, text: 'Completed', color: AppColors.primary),
      action: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: _outlinedStyle,
          onPressed: () => _openImpact(p),
          icon: const Icon(AppIcons.impact),
          label: const Text('View Impact'),
        ),
      ),
    );
  }

  Widget _favoriteCard(RecyclingProject p) {
    final isCompleted = _completedIds.contains(p.projectId);
    final isInProgress = _inProgress.any((x) => x.projectId == p.projectId);
    return _ProjectCard(
      project: p,
      points: _projectPoints[p.projectId],
      pointsLabel: isCompleted ? 'Green Points earned' : 'Green Points',
      isFavorite: true,
      onTap: () => _openDetails(p),
      onFavorite: () => _toggleFavorite(p),
      badge: isCompleted
          ? const _StatusBadge(
              icon: AppIcons.completed,
              text: 'Completed',
              color: AppColors.primary)
          : isInProgress
              ? const _StatusBadge(
                  icon: AppIcons.inProgress,
                  text: 'In Progress',
                  color: AppColors.accent)
              : null,
    );
  }

  // ------------------------------------------------------------- bottom nav

  Widget _bottomNav() {
    const labels = ['Home', 'Projects', 'My Projects', 'Impact'];
    const icons = [
      Icons.home_outlined,
      Icons.view_in_ar_outlined,
      Icons.folder_outlined,
      Icons.eco_outlined,
    ];
    const selectedIndex = 2;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: List.generate(4, (i) {
              final sel = i == selectedIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: sel,
                  label: labels[i],
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => _onNavTap(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icons[i],
                              size: 23,
                              color: sel ? Colors.white : AppColors.text),
                          const SizedBox(height: 2),
                          Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  sel ? FontWeight.w700 : FontWeight.w500,
                              color: sel ? Colors.white : AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// "Namaa" logo and "Recycle • Create • Sustain" tagline for the app bar.
class _NamaaTitle extends StatelessWidget {
  const _NamaaTitle();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_rounded, color: AppColors.primary, size: 26),
            SizedBox(width: 6),
            Text(
              'Namaa',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        Text(
          'Recycle • Create • Sustain',
          style: TextStyle(fontSize: 11, color: AppColors.unselected),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StatusBadge(
      {required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(text,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// One project card (design: MyProjectsScreen): image, title, type,
/// favorite heart, estimated time | Green Points, optional action button.
class _ProjectCard extends StatelessWidget {
  final RecyclingProject project;
  final int? points;
  final String pointsLabel;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final Widget? badge;
  final Widget? action;

  const _ProjectCard({
    required this.project,
    required this.points,
    required this.pointsLabel,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    this.badge,
    this.action,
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
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 100,
                      height: 100,
                      child: ProjectImage(
                          path: project.imagePath, type: project.projectType),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                project.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                            Material(
                              color: AppColors.background,
                              shape: const CircleBorder(),
                              child: IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: isFavorite
                                    ? 'Remove from Favorites'
                                    : 'Add to Favorites',
                                onPressed: onFavorite,
                                icon: Icon(
                                  isFavorite
                                      ? AppIcons.favorite
                                      : AppIcons.favoriteOutline,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.eco_rounded,
                                size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                project.projectType,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.text),
                              ),
                            ),
                          ],
                        ),
                        if (badge != null) ...[
                          const SizedBox(height: 6),
                          badge!,
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(AppIcons.time,
                                    size: 16, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  '~ ${project.estimatedTimeText}',
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.text),
                                ),
                              ],
                            ),
                            if (points != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.bar_chart_rounded,
                                      size: 16, color: AppColors.accent),
                                  const SizedBox(width: 4),
                                  Text(
                                    '+$points $pointsLabel',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (action != null) ...[
                const SizedBox(height: 12),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
