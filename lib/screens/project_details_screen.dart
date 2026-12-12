import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_helper.dart';
import '../models/project_material.dart';
import '../models/project_step.dart';
import '../models/recycling_project.dart';
import '../models/user_project.dart';
import '../services/green_points_calculator.dart';
import '../theme/app_theme.dart';
import 'projects_screen.dart' show ProjectImage, TypeChip;

/// ProjectDetailsScreen — image, description, type, estimated time,
/// required materials and quantities, Watch Tutorial (YouTube, external),
/// brief steps, Start Project and Favorite.
///
/// Open it with:
///   Navigator.push(context, MaterialPageRoute(
///     builder: (_) => ProjectDetailsScreen(projectId: project.projectId!)));
class ProjectDetailsScreen extends StatefulWidget {
  final int projectId;

  const ProjectDetailsScreen({super.key, required this.projectId});

  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  RecyclingProject? _project;
  UserProject? _userProject;
  int? _points;
  bool _isLoading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final project = await _db.getProjectWithDetails(widget.projectId);
      final userProject = await _db.getUserProject(widget.projectId);
      int? points;
      try {
        points = await GreenPointsCalculator()
            .previewProjectPoints(widget.projectId);
      } catch (_) {
        points = null; // a material type without a reward weight
      }
      if (!mounted) return;
      setState(() {
        _project = project;
        _userProject = userProject;
        _points = points;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  bool get _isFavorite => _userProject?.isFavorite ?? false;
  String get _status => _userProject?.status ?? ProjectStatus.notStarted;

  Future<void> _toggleFavorite() async {
    final isFav = await _db.toggleFavorite(widget.projectId);
    await _refreshUserProject();
    _showMessage(isFav ? 'Added to Favorites' : 'Removed from Favorites');
  }

  Future<void> _startProject() async {
    setState(() => _busy = true);
    await _db.startProject(widget.projectId);
    await _refreshUserProject();
    if (!mounted) return;
    setState(() => _busy = false);
    _showMessage('Project started! Find it in My Projects → In Progress.');
  }

  Future<void> _refreshUserProject() async {
    final up = await _db.getUserProject(widget.projectId);
    if (!mounted) return;
    setState(() => _userProject = up);
  }

  Future<void> _openTutorial() async {
    final url = _project?.videoUrl ?? '';
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) {
      _showMessage('No tutorial video for this project.');
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) _showMessage('Could not open YouTube.');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _project == null
              ? const Center(child: Text('Project not found.'))
              : _buildContent(_project!),
    );
  }

  Widget _buildContent(RecyclingProject p) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.screenPadding, 4,
          AppSizes.screenPadding, AppSizes.sectionSpacing),
      children: [
        // Image
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: ProjectImage(
                path: p.imagePath, type: p.projectType, iconSize: 64),
          ),
        ),
        const SizedBox(height: 16),

        // Title, type, description
        Text(
          p.title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TypeChip(type: p.projectType),
        ),
        const SizedBox(height: 10),
        Text(
          p.description,
          style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.text),
        ),
        const SizedBox(height: 14),

        // Stats
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          ),
          child: Row(
            children: [
              _stat(AppIcons.time, '~ ${p.estimatedTimeText}', 'Estimated Time'),
              _divider(),
              _stat(AppIcons.greenPoints,
                  _points == null ? '—' : '+$_points', 'Green Points'),
              _divider(),
              _stat(Icons.inventory_2_outlined, '${p.materials.length}',
                  'Materials'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Favorite + Start
        Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: _toggleFavorite,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                  minimumSize: const Size(0, AppSizes.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
                  ),
                ),
                icon: Icon(
                    _isFavorite ? AppIcons.favorite : AppIcons.favoriteOutline),
                label: Text(_isFavorite ? 'Saved' : 'Favorite'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 3, child: _startButton()),
          ],
        ),
        const SizedBox(height: AppSizes.sectionSpacing),

        // Required materials
        _sectionCard(
          icon: Icons.layers_outlined,
          title: 'Required Materials',
          trailing: _countBadge('Total: ${p.materials.length}'),
          child: p.materials.isEmpty
              ? const Text('No materials listed.')
              : SizedBox(
                  height: 116,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: p.materials.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => _materialTile(p.materials[i]),
                  ),
                ),
        ),
        const SizedBox(height: AppSizes.cardSpacing),

        // Watch Tutorial — above the steps, per the User Flow
        ElevatedButton.icon(
          onPressed: _openTutorial,
          // Same look as AppTheme.tutorialButton (defined here because
          // app_theme.dart uses material_ui types).
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.text,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, AppSizes.buttonHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
            ),
          ),
          icon: const Icon(AppIcons.tutorial, color: Colors.white),
          label: const Text('Watch Tutorial on YouTube'),
        ),
        const SizedBox(height: AppSizes.cardSpacing),

        // Steps
        _sectionCard(
          icon: Icons.assignment_outlined,
          title: 'Steps to Make',
          child: p.steps.isEmpty
              ? const Text('No steps listed.')
              : Column(
                  children: [
                    for (var i = 0; i < p.steps.length; i++)
                      _stepTile(p.steps[i], isLast: i == p.steps.length - 1, showImage: p.title == 'Jar Candle Lantern'),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _startButton() {
    if (_status == ProjectStatus.completed) {
      return FilledButton.icon(
        onPressed: null,
        icon: const Icon(AppIcons.completed),
        label: const Text('Completed'),
      );
    }
    if (_status == ProjectStatus.inProgress) {
      return FilledButton.icon(
        onPressed: null,
        icon: const Icon(AppIcons.inProgress),
        label: const Text('In Progress'),
      );
    }
    return FilledButton.icon(
      onPressed: _busy ? null : _startProject,
      icon: const Icon(Icons.play_arrow_rounded),
      label: const Text('Start Project'),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(label,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.unselected)),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 32, color: AppColors.selected);

  Widget _countBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text)),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _materialTile(ProjectMaterial m) {
    const images = {
      'Plastic Bottle': 'plastic_bottles.png',
      'Cardboard Box': 'cardboard.png',
      'Glass Jar': 'glass_jar.png',
    };
    final image = images[m.materialName];
    return Container(
      width: 96,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (image != null)
            Image.asset('assets/images/$image',
                width: 65, height: 45, fit: BoxFit.contain)
          else
            const Icon(Icons.recycling_rounded,
                size: 28, color: AppColors.primary),
          Text(
            m.materialName ?? 'Material',
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.text),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '×${m.quantityText}'
              '${m.measurementUnit != null && m.measurementUnit != 'piece' ? ' ${m.measurementUnit}' : ''}',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepTile(ProjectStep s, {required bool isLast, bool showImage = false}) {
    const images = [
      'step_prepare.png',
      'step_wrap.png',
      'step_design.png',
      'step_lights.png',
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: Text('${s.stepNumber}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.accent),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.selected,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(s.stepDescription,
                        style: const TextStyle(fontSize: 13, color: AppColors.text)),
                  ),
                  if (showImage && s.stepNumber >= 1 && s.stepNumber <= 4) ...[
                    const SizedBox(width: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/${images[s.stepNumber - 1]}',
                        width: 65,
                        height: 65,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
