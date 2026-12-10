import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/recycling_project.dart';
import 'material_matcher_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _isLoading = true;
  int _navIndex = 0;
  int _points = 0;
  List<RecyclingProject> _inProgress = [];
  List<RecyclingProject> _completed = [];

  static const String _heroImagePath = 'assets/images/hero_banner.jpg';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    const t = Duration(seconds: 4);
    try {
      final pts = await _db.getTotalGreenPoints().timeout(t);
      final prog = await _db.getInProgressProjects().timeout(t);
      final done = await _db.getCompletedProjects().timeout(t);
      if (!mounted) return;
      setState(() {
        _points = pts;
        _inProgress = prog;
        _completed = done;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openMatcher() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MaterialMatcherScreen()),
    );
    if (!mounted) return;
    setState(() => _navIndex = 0);
    await _loadData();
  }

  void _openSectionSheet({
    required String title,
    required String description,
    required IconData icon,
    required Color accent,
    List<String> details = const [],
    bool openMatcherAfter = false,
  }) {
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
                CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.16),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2815),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFF474F3E),
              ),
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...details.map(
                    (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, size: 16, color: accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF28331B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  if (openMatcherAfter) {
                    _openMatcher();
                  }
                },
                child: Text(
                  openMatcherAfter ? 'Go to Material Matcher' : 'Done',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _navIndex = 0);
        _loadData();
      }
    });
  }

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    if (index == 0) {
      _loadData();
      return;
    }
    if (index == 1) {
      // TODO (Team): Replace with Navigator.push to ProjectsScreen (Recycling, Reuse, Arts & Crafts)
      // instead of routing to MaterialMatcherScreen.
      _openSectionSheet(
        title: 'Explore Projects',
        description:
        'Browse creative ideas by category: Recycling, Reuse, Arts & Crafts.',
        icon: Icons.lightbulb_outline,
        accent: const Color(0xFF6B7B4E),
        details: const [
          'Pending team integration: ProjectsScreen',
          'Temporary fallback: open Material Matcher',
        ],
        openMatcherAfter: true,
      );
    } else if (index == 2) {
      // TODO (Team): Replace with Navigator.push to MyProjectsScreen (In Progress, Completed, Favorites)
      // and call await _loadData() upon return.
      _openSectionSheet(
        title: 'My Projects',
        description: 'Track your active and completed recycling builds.',
        icon: Icons.folder_special_outlined,
        accent: const Color(0xFF9C7248),
        details: [
          'In progress projects: ${_inProgress.length}',
          'Completed projects: ${_completed.length}',
        ],
      );
    } else if (index == 3) {
      // Per User Flow: EnvironmentalImpactScreen opens from "View Impact" on completed projects.
      _openSectionSheet(
        title: 'Environmental Impact',
        description: 'See how your reuse supports sustainability.',
        icon: Icons.eco_outlined,
        accent: const Color(0xFF647849),
        details: [
          'Total Green Points earned: $_points',
          'Completed projects contributing: ${_completed.length}',
        ],
      );
    }
  }

  Widget _leafCorner(Color color, {double size = 64}) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: -0.35,
        child: Icon(
          Icons.eco,
          size: size,
          color: color,
        ),
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String sub,
    required Color bg,
    required Color accent,
    required Color leafColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: SizedBox(
        height: 176,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(22),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Positioned(
                  right: -10,
                  top: -8,
                  child: _leafCorner(leafColor, size: 78),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 16, 15, 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(icon, color: accent, size: 38),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  height: 1.15,
                                  letterSpacing: -0.2,
                                  color: Color(0xFF1F2815),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: accent,
                              child: const Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF474F3E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final labels = ['Home', 'Projects', 'My Projects', 'Impact'];
    final icons = [
      Icons.home,
      Icons.view_in_ar,
      Icons.folder,
      Icons.eco,
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F3EA),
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
              final sel = _navIndex == i;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => _onNavTap(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFF4F6636) : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icons[i],
                          size: 23,
                          color: sel ? Colors.white : const Color(0xFF2B3322),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: -0.15,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? Colors.white : const Color(0xFF2B3322),
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final progressFraction = ((_points % 200) / 200.0).clamp(0.0, 1.0);
    final pct = (progressFraction * 100).round();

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
                    stops: const [0.0, 0.38],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -18,
            top: -10,
            child: _leafCorner(
              const Color(0xFF8DA870).withValues(alpha: 0.22),
              size: 96,
            ),
          ),
          SafeArea(
            bottom: false,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Material(
                      color: const Color(0xFFECE9DF),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openSectionSheet(
                          title: 'Profile',
                          description: 'Namaa Eco Creator Account',
                          icon: Icons.person_outline,
                          accent: const Color(0xFF435D2B),
                          details: ['Current Green Points: $_points'],
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(
                            Icons.person_outline,
                            size: 24,
                            color: Color(0xFF3E4C2D),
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
                              size: 28,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Namaa',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.25,
                                color: Color(0xFF28331B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Recycle • Create • Sustain',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF555E4B),
                          ),
                        ),
                      ],
                    ),
                    Material(
                      color: const Color(0xFFECE9DF),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openSectionSheet(
                          title: 'Notifications',
                          description:
                          'Recent updates from your projects.',
                          icon: Icons.notifications_none,
                          accent: const Color(0xFFC86D3B),
                          details: const [
                            'Match your available materials to unlock new ideas.',
                          ],
                        ),
                        child: Stack(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.notifications_none,
                                size: 24,
                                color: Color(0xFF3E4C2D),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFC86D3B),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Turn your\nwaste into\ncreative projects',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: -0.35,
                              color: Color(0xFF1F2815),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 112,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFF9EB386),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        _heroImagePath,
                        width: 138,
                        height: 128,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 138,
                          height: 128,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE7DA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.eco,
                            size: 44,
                            color: Color(0xFF4F6636),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Material(
                  color: const Color(0xFFECEBE1),
                  borderRadius: BorderRadius.circular(20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        Positioned(
                          right: 18,
                          top: -4,
                          child: _leafCorner(
                            const Color(0xFF9EB386).withValues(alpha: 0.24),
                            size: 74,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openSectionSheet(
                            title: 'Green Points & Level',
                            description:
                            'Earn points by completing upcycling and recycling projects.',
                            icon: Icons.eco,
                            accent: const Color(0xFF435D2B),
                            details: [
                              'Current points: $_points',
                              'Progress to next level: $pct%',
                            ],
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFE0DDD0),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.eco,
                                      color: Color(0xFF435D2B),
                                      size: 38,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Green Points',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF3E4A30),
                                            ),
                                          ),
                                          Text(
                                            '$_points',
                                            style: const TextStyle(
                                              fontSize: 27,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.3,
                                              color: Color(0xFF1A2212),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 25,
                                      color: Color(0xFF3A4231),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius:
                                        BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: progressFraction,
                                          minHeight: 10,
                                          backgroundColor: Colors.white,
                                          valueColor:
                                          const AlwaysStoppedAnimation<
                                              Color>(
                                            Color(0xFF4F6636),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '$pct% to next level',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF3A4231),
                                      ),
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
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _card(
                      icon: Icons.recycling,
                      title: 'Match my\nmaterials',
                      sub: 'Find projects using what you already have.',
                      bg: const Color(0xFFE3E6D8),
                      accent: const Color(0xFF53693B),
                      leafColor: const Color(0xFF9EB386)
                          .withValues(alpha: 0.26),
                      onTap: _openMatcher,
                    ),
                    const SizedBox(width: 12),
                    _card(
                      icon: Icons.lightbulb_outline,
                      title: 'Explore\nprojects',
                      sub: 'Browse creative recycling ideas.',
                      bg: const Color(0xFFEDE4D7),
                      accent: const Color(0xFF6B7B4E),
                      leafColor: const Color(0xFFCBB294)
                          .withValues(alpha: 0.26),
                      onTap: () => _onNavTap(1),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _card(
                      icon: Icons.folder_special_outlined,
                      title: 'My\nprojects',
                      sub: 'Track your progress and favorites.',
                      bg: const Color(0xFFF0E4DA),
                      accent: const Color(0xFF9C7248),
                      leafColor: const Color(0xFFD2A982)
                          .withValues(alpha: 0.26),
                      onTap: () => _onNavTap(2),
                    ),
                    const SizedBox(width: 12),
                    _card(
                      icon: Icons.eco_outlined,
                      title: 'Environmental\nimpact',
                      sub: 'See the positive effect of your reuse.',
                      bg: const Color(0xFFE3E7D8),
                      accent: const Color(0xFF647849),
                      leafColor: const Color(0xFF9EB386)
                          .withValues(alpha: 0.26),
                      onTap: () => _onNavTap(3),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }
}