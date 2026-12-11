import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_helper.dart';
import '../models/recycling_project.dart';
import '../services/environmental_impact_service.dart';
import '../services/green_points_calculator.dart';
import '../theme/app_theme.dart';

/// EnvironmentalImpactScreen (report 2.1.1 #6, 3.6) — opened with
/// "View Impact" for a completed project. It identifies the project and shows:
///   1. Reused Materials: types and quantities reused in the project.
///   2. Harms & Benefits: each material's environmental harm and the
///      benefits of reusing it.
///   3. General Statistics: published figures about each material. These are
///      general facts, NOT savings measured from this project (report 3.6).
///   4. Sources: links to the references.
///   5. Green Points and the Green Progress Bar (FR8).
///
///   EnvironmentalImpactScreen(projectId: id)  -> one completed project
///   EnvironmentalImpactScreen()               -> all completed projects
///                                                (Impact item in the nav bar)
/// Data comes from EnvironmentalImpactService.forCompletedProject, which
/// returns nothing for projects that are not completed.
class EnvironmentalImpactScreen extends StatefulWidget {
  final int? projectId;

  const EnvironmentalImpactScreen({super.key, this.projectId});

  @override
  State<EnvironmentalImpactScreen> createState() =>
      _EnvironmentalImpactScreenState();
}

class _EnvironmentalImpactScreenState extends State<EnvironmentalImpactScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final EnvironmentalImpactService _service = EnvironmentalImpactService();
  final GreenPointsCalculator _calculator = GreenPointsCalculator();

  RecyclingProject? _project; // only when opened for one project
  List<_MaterialImpact> _impacts = [];
  int _projectPoints = 0; // points earned from this project
  int _totalPoints = 0; // accumulated Green Points
  int _completedCount = 0;
  bool _isLoading = true;

  bool get _isSingleProject => widget.projectId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final total = await _calculator.getTotalPoints();
      if (_isSingleProject) {
        final id = widget.projectId!;
        final project = await _db.getProjectById(id);
        final rows = await _service.forCompletedProject(id);
        final points = await _db.getProjectPoints(id);
        if (!mounted) return;
        setState(() {
          _project = project;
          _impacts = _merge([rows]);
          _projectPoints = points;
          _totalPoints = total;
          _completedCount = rows.isEmpty ? 0 : 1;
          _isLoading = false;
        });
      } else {
        final completed = await _db.getCompletedProjects();
        final allRows = <List<Map<String, dynamic>>>[];
        for (final p in completed) {
          allRows.add(await _service.forCompletedProject(p.projectId!));
        }
        if (!mounted) return;
        setState(() {
          _impacts = _merge(allRows);
          _projectPoints = total;
          _totalPoints = total;
          _completedCount = completed.length;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  /// One entry per material; quantities from several projects are added up.
  List<_MaterialImpact> _merge(List<List<Map<String, dynamic>>> projects) {
    final byMaterial = <int, _MaterialImpact>{};
    for (final rows in projects) {
      for (final row in rows) {
        final id = row['material_id'] as int;
        final qty = (row['required_quantity'] as num?)?.toDouble() ?? 0;
        final existing = byMaterial[id];
        if (existing != null) {
          existing.quantity += qty;
        } else {
          byMaterial[id] = _MaterialImpact.fromRow(row, qty);
        }
      }
    }
    return byMaterial.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  double get _totalItems => _impacts.fold(0.0, (sum, m) => sum + m.quantity);

  List<_MaterialImpact> get _withInfo =>
      _impacts.where((m) => m.hasInfo).toList();

  /// Unique source URLs, in material order.
  List<String> get _sources {
    final seen = <String>{};
    final list = <String>[];
    for (final m in _impacts) {
      final url = m.sourceUrl ?? '';
      if (url.isNotEmpty && seen.add(url)) list.add(url);
    }
    return list;
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not open the source.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ));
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
                icon: const Icon(Icons.chevron_left_rounded, size: 30),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const Column(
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
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(AppSizes.screenPadding, 4,
                    AppSizes.screenPadding, AppSizes.sectionSpacing),
                children: [
                  _header(),
                  const SizedBox(height: 16),
                  if (_impacts.isEmpty)
                    _emptyState()
                  else ...[
                    _reusedMaterialsCard(),
                    const SizedBox(height: AppSizes.cardSpacing),
                    if (_withInfo.isNotEmpty) ...[
                      _harmsBenefitsCard(),
                      const SizedBox(height: AppSizes.cardSpacing),
                      _statisticsCard(),
                      const SizedBox(height: AppSizes.cardSpacing),
                    ],
                    if (_sources.isNotEmpty) ...[
                      _sourcesCard(),
                      const SizedBox(height: AppSizes.cardSpacing),
                    ],
                  ],
                  _pointsCard(),
                ],
              ),
            ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(AppIcons.impact, size: 30, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Environmental Impact',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'See the positive effect of your reuse and how it helps the '
          'environment.',
          style: TextStyle(fontSize: 14, color: AppColors.text),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.selected,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_isSingleProject ? AppIcons.completed : AppIcons.myProjects,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _isSingleProject
                      ? 'Project: ${_project?.title ?? 'Unknown'}'
                      : 'All completed projects ($_completedCount)',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.selected,
            child: Icon(AppIcons.impact, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            _isSingleProject
                ? 'Complete this project to see its environmental impact.'
                : 'No completed projects yet.\n'
                    'Complete a project to see the impact of your reuse.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14, height: 1.4, color: AppColors.unselected),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- 1. Reused Materials

  Widget _reusedMaterialsCard() {
    return _SectionCard(
      color: AppColors.selected.withValues(alpha: 0.7),
      icon: Icons.layers_outlined,
      title: 'Reused Materials',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'Total: ${_formatQty(_totalItems)} '
          '${_totalItems == 1 ? 'item' : 'items'}',
          style: const TextStyle(fontSize: 12, color: AppColors.text),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _impacts.length; i++) ...[
                if (i > 0)
                  Container(width: 1, height: 44, color: AppColors.selected),
                _materialChip(_impacts[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _materialChip(_MaterialImpact m) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.selected,
            child: Icon(_iconForType(m.type), color: AppColors.primary),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.name,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text),
              ),
              Text(
                '${_formatQty(m.quantity)} ${_unitLabel(m)}',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.unselected),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------- 2. Harms & Benefits

  Widget _harmsBenefitsCard() {
    final items = _withInfo;
    return _SectionCard(
      color: AppColors.surface,
      icon: AppIcons.impact,
      title: 'Harms & Benefits',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: AppColors.selected),
              ),
            Row(
              children: [
                Icon(_iconForType(items[i].type),
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  items[i].name,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _infoRow(
              icon: Icons.warning_amber_rounded,
              color: AppColors.accent,
              title: 'Environmental harm',
              text: items[i].harm!,
            ),
            const SizedBox(height: 8),
            _infoRow(
              icon: AppIcons.recycling,
              color: AppColors.primary,
              title: 'Benefits of reusing',
              text: items[i].benefits!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color color,
    required String title,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 2),
              Text(text,
                  style: const TextStyle(
                      fontSize: 13, height: 1.4, color: AppColors.text)),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------- 3. General Statistics

  Widget _statisticsCard() {
    final items =
        _withInfo.where((m) => (m.statistics ?? '').isNotEmpty).toList();
    return _SectionCard(
      color: AppColors.background,
      border: true,
      icon: Icons.bar_chart_rounded,
      title: 'General Statistics',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Report 3.6: general statistics must be distinguished from the
          // project's own quantities.
          const Text(
            'General figures from published sources, not savings measured '
            'from your project.',
            style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.unselected),
          ),
          const SizedBox(height: 10),
          for (final m in items) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.selected,
                    child: Icon(_iconForType(m.type),
                        size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text)),
                        const SizedBox(height: 2),
                        Text(m.statistics!,
                            style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.text)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // -------------------------------------------------------------- 4. Sources

  Widget _sourcesCard() {
    return _SectionCard(
      color: AppColors.surface,
      icon: Icons.menu_book_rounded,
      title: 'Sources',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'The environmental information is based on these sources:',
            style: TextStyle(fontSize: 12, color: AppColors.text),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final url in _sources)
                ActionChip(
                  onPressed: () => _openSource(url),
                  tooltip: 'Open $url',
                  backgroundColor: AppColors.background,
                  side: const BorderSide(color: AppColors.selected),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  avatar: const Icon(Icons.open_in_new_rounded,
                      size: 16, color: AppColors.primary),
                  label: Text(
                    _sourceLabel(url),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------ 5. Green Points (FR8)

  Widget _pointsCard() {
    final progress = _calculator.progressFor(_totalPoints);
    final pct = (progress * 100).round();
    const goal = GreenPointsCalculator.progressGoal;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Row(
                    children: [
                      Icon(AppIcons.greenPoints, color: Colors.white, size: 20),
                      SizedBox(width: 6),
                      Text('Green Points',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_totalPoints',
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  if (_isSingleProject && _projectPoints > 0)
                    Text(
                      '+$_projectPoints from this project',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.85)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSizes.cardSpacing),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.selected.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Your Progress',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                  const SizedBox(height: 10),
                  Semantics(
                    label: 'Green Progress Bar',
                    value: '$pct percent',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: AppSizes.progressHeight,
                        backgroundColor: AppColors.surface,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    progress >= 1
                        ? 'Goal reached ($goal points)'
                        : '$pct% of $goal points',
                    style: const TextStyle(fontSize: 12, color: AppColors.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- helpers

  static IconData _iconForType(String type) {
    switch (type) {
      case 'Plastic':
        return Icons.local_drink_rounded;
      case 'Glass':
        return Icons.wine_bar_rounded;
      case 'Paper':
        return Icons.inventory_2_rounded;
      case 'Fabric':
        return Icons.checkroom_rounded;
      case 'Metal':
        return Icons.build_rounded;
      default:
        return AppIcons.recycling;
    }
  }

  /// "2" instead of "2.0", but keeps "1.5".
  static String _formatQty(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);

  static String _unitLabel(_MaterialImpact m) {
    final unit = m.unit.isEmpty ? 'piece' : m.unit;
    return m.quantity == 1 ? unit : '${unit}s';
  }

  static String _sourceLabel(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return url;
    final h = host.startsWith('www.') ? host.substring(4) : host;
    switch (h) {
      case 'epa.gov':
        return 'EPA';
      case 'unep.org':
        return 'UNEP';
      case 'gpi.org':
        return 'Glass Packaging Institute';
      default:
        return h;
    }
  }
}

/// Rounded section with an icon + title header (design: EnvironmentalImpactScreen).
class _SectionCard extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final Widget? trailing;
  final Widget child;
  final bool border;

  const _SectionCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
    this.border = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: border ? Border.all(color: AppColors.selected) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// One material's environmental information plus how much of it was reused.
class _MaterialImpact {
  final String name;
  final String type;
  final String unit;
  double quantity;
  final String? harm;
  final String? benefits;
  final String? statistics;
  final String? sourceUrl;

  _MaterialImpact({
    required this.name,
    required this.type,
    required this.unit,
    required this.quantity,
    this.harm,
    this.benefits,
    this.statistics,
    this.sourceUrl,
  });

  /// Row keys from DatabaseHelper.getProjectEnvironmentalImpact.
  factory _MaterialImpact.fromRow(Map<String, dynamic> row, double quantity) {
    return _MaterialImpact(
      name: row['name'] as String? ?? 'Material',
      type: row['type'] as String? ?? '',
      unit: row['measurement_unit'] as String? ?? 'piece',
      quantity: quantity,
      harm: row['environmental_harm'] as String?,
      benefits: row['environmental_benefits'] as String?,
      statistics: row['statistics'] as String?,
      sourceUrl: row['source_url'] as String?,
    );
  }

  bool get hasInfo => harm != null && benefits != null;
}
