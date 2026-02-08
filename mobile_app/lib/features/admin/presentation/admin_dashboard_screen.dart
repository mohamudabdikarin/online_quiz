import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_provider.dart';
import 'user_management_screen.dart';
import 'class_management_screen.dart';
import 'reports_screen.dart';
import 'subject_management_screen.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_drawer.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminProvider.notifier).fetchStats();
    });
  }


  void _onBottomNavTapped(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Stats are fetched in initState, but we watch them here if needed for global stats, 
    // though child screens might fetch their own. 
    // _AdminHomeView will watch stats itself.
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const AppDrawer(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _AdminHomeView(onNavigateToTab: _onBottomNavTapped),
          const UserManagementScreen(isBottomTab: true),
          const ClassManagementScreen(isBottomTab: true),
          const ReportsScreen(isBottomTab: true),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BottomNavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: _selectedIndex == 0,
                onTap: () => _onBottomNavTapped(0),
              ),
              _BottomNavItem(
                icon: Icons.people_alt_rounded,
                label: 'Users',
                isSelected: _selectedIndex == 1,
                onTap: () => _onBottomNavTapped(1),
              ),
              _BottomNavItem(
                icon: Icons.settings_suggest_rounded,
                label: 'Classes',
                isSelected: _selectedIndex == 2,
                onTap: () => _onBottomNavTapped(2),
              ),
              _BottomNavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Reports',
                isSelected: _selectedIndex == 3,
                onTap: () => _onBottomNavTapped(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF10B981);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? themeColor.withValues(alpha: 0.1) : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isSelected ? themeColor : const Color(0xFF94A3B8),
              size: 26,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? themeColor : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizActivityChart extends ConsumerWidget {
  const _QuizActivityChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    final activityTrendList = (stats['activity_trend'] as List?) ?? [];
    
    // Process data from backend
    final List<Map<String, dynamic>> chartData = activityTrendList.map((a) => {
      'label': (a['month'] as String?) ?? '',
      'count': (a['count'] as num?)?.toDouble() ?? 0.0,
    }).toList();

    // Fallback data if DB is empty for visual consistency
    final List<Map<String, dynamic>> displayData = chartData.isNotEmpty 
      ? chartData 
      : [
          {'label': 'Jan', 'count': 35.0},
          {'label': 'Feb', 'count': 52.0},
          {'label': 'Mar', 'count': 48.0},
          {'label': 'Apr', 'count': 60.0},
          {'label': 'May', 'count': 55.0},
          {'label': 'Jun', 'count': 68.0},
        ];

    // Find max value for scaling
    double maxCount = displayData.isNotEmpty 
        ? displayData.fold(0.0, (max, e) => e['count'] > max ? e['count'] : max)
        : 1.0;
    if (maxCount == 0) maxCount = 1.0;

    const double maxChartHeight = 120.0;
    const double minBarHeight = 16.0; // Ensures bars are never too flat

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: displayData.asMap().entries.map((entry) {
        final int index = entry.key;
        final Map<String, dynamic> data = entry.value;
        final double count = data['count'] as double;
        // Calculate height with a minimum to prevent "flattened" look
        final double barHeight = (count / maxCount * maxChartHeight).clamp(minBarHeight, maxChartHeight);
        
        return Padding(
          padding: EdgeInsets.only(right: index == displayData.length - 1 ? 0 : 24),
          child: Column(
            children: [
              Container(
                width: 38,
                height: barHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                data['label'] as String,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _PerformanceDonutChart extends ConsumerWidget {
  const _PerformanceDonutChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    final dist = stats['performance_distribution'] as Map<String, dynamic>?;

    final excellentCount = dist?['excellent'] ?? 0;
    final goodCount = dist?['good'] ?? 0;
    final averageCount = dist?['average'] ?? 0;
    final belowAvgCount = dist?['below_avg'] ?? 0;

    final total = excellentCount + goodCount + averageCount + belowAvgCount;
    
    // Use real data proportions based on student count
    final double exVal = total > 0 ? excellentCount / total : 0.0;
    final double gdVal = total > 0 ? goodCount / total : 0.0;
    final double avVal = total > 0 ? averageCount / total : 0.0;
    final double blVal = total > 0 ? belowAvgCount / total : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(140, 140),
                painter: _DonutPainter(
                  ex: exVal,
                  gd: gdVal,
                  av: avVal,
                  bl: blVal,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${stats['total_students'] ?? 0}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                      height: 1,
                    ),
                  ),
                  const Text(
                    'Students',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 32),
        Expanded(
          child: Column(
            children: [
              _LegendItem(label: 'Excellent', percentage: '${(exVal * 100).toInt()}%', color: const Color(0xFF10B981)),
              _LegendItem(label: 'Good', percentage: '${(gdVal * 100).toInt()}%', color: const Color(0xFF3B82F6)),
              _LegendItem(label: 'Average', percentage: '${(avVal * 100).toInt()}%', color: const Color(0xFFF59E0B)),
              _LegendItem(label: 'Below Avg', percentage: '${(blVal * 100).toInt()}%', color: const Color(0xFFEF4444)),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double ex;
  final double gd;
  final double av;
  final double bl;

  _DonutPainter({required this.ex, required this.gd, required this.av, required this.bl});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeWidth = 20.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double startAngle = -1.57; // Start at top

    // Excellent
    if (ex > 0) {
      paint.color = const Color(0xFF10B981);
      double sweepAngle = ex * 6.28;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
          startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle + 0.05;
    }

    // Good
    if (gd > 0) {
      paint.color = const Color(0xFF3B82F6);
      double sweepAngle = gd * 6.28;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
          startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle + 0.05;
    }

    // Average
    if (av > 0) {
      paint.color = const Color(0xFFF59E0B);
      double sweepAngle = av * 6.28;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
          startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle + 0.05;
    }

    // Below Avg
    if (bl > 0) {
      paint.color = const Color(0xFFEF4444);
      double sweepAngle = bl * 6.28;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
          startAngle, sweepAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _LegendItem extends StatelessWidget {
  final String label;
  final String percentage;
  final Color color;

  const _LegendItem({
    required this.label,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Text(
            percentage,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }
}

class _RecentActivityList extends ConsumerWidget {
  const _RecentActivityList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    final activities = (stats['recent_activities'] as List?) ?? [];

    if (activities.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'No recent activity',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: activities.length,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        final activity = activities[index];
        final type = activity['type'] as String;
        final color = type == 'USER_REGISTERED' ? const Color(0xFF3B82F6) : const Color(0xFF10B981);
        final icon = activity['icon'] == 'people' ? Icons.people_rounded : (activity['icon'] == 'school' ? Icons.school_rounded : Icons.auto_graph_rounded);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity['title'] ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimestamp(activity['timestamp']),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return 'now';
    try {
      final date = DateTime.parse(timestamp);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hours ago';
      return '${diff.inDays} days ago';
    } catch (e) {
      return 'recent';
    }
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String trend;
  final IconData icon;
  final Color iconColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.trend,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(Responsive.isMobile(context) ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                trend,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF34D399), // Emerald 400
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickLink({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.28,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF6366F1), size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertPill extends StatelessWidget {
  final String message;
  final String type;
  final String action;
  final Function(int)? onNavigateToTab;

  const _AlertPill({
    required this.message,
    required this.type,
    required this.action,
    this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    Color bgColor;
    IconData icon;

    switch (type) {
      case 'warning':
        color = const Color(0xFFEF4444);
        bgColor = const Color(0xFFFEF2F2);
        icon = Icons.warning_amber_rounded;
        break;
      case 'info':
        color = const Color(0xFF3B82F6);
        bgColor = const Color(0xFFEFF6FF);
        icon = Icons.info_outline_rounded;
        break;
      case 'success':
        color = const Color(0xFF10B981);
        bgColor = const Color(0xFFECFDF5);
        icon = Icons.check_circle_outline_rounded;
        break;
      default:
        color = const Color(0xFF64748B);
        bgColor = const Color(0xFFF8FAFC);
        icon = Icons.notifications_none_rounded;
    }

    return InkWell(
      onTap: () {
        if (action == 'USERS') {
          onNavigateToTab?.call(1);
        } else if (action == 'RESULTS') {
          onNavigateToTab?.call(3);
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.1), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 4),
                ],
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: color.withValues(alpha: 0.9),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (action != 'NONE')
              Icon(Icons.chevron_right_rounded, color: color.withValues(alpha: 0.4), size: 20),
          ],
        ),
      ),
    );
  }
}

class _AdminHomeView extends ConsumerWidget {
  final Function(int) onNavigateToTab;

  const _AdminHomeView({required this.onNavigateToTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              // Emerald Header with Cards
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 16,
                  bottom: 40,
                  left: 24,
                  right: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(builder: (context) {
                          return GestureDetector(
                            onTap: () => Scaffold.of(context).openDrawer(),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.menu_rounded, color: Colors.white),
                            ),
                          );
                        }),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Welcome back,',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Administrator',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Stats Grid inside Emerald Area
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: Responsive.isMobile(context) ? 2 : 4,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: Responsive.isMobile(context) ? 1.0 : 1.2,
                      children: [
                        _StatCard(
                          title: 'Total Users',
                          value: '${stats['total_users'] ?? 0}',
                          trend: '+12%',
                          icon: Icons.people_rounded,
                          iconColor: const Color(0xFF10B981),
                        ),
                        _StatCard(
                          title: 'Students',
                          value: '${stats['total_students'] ?? 0}',
                          trend: '+8%',
                          icon: Icons.school_rounded,
                          iconColor: const Color(0xFF10B981),
                        ),
                        _StatCard(
                          title: 'Teachers',
                          value: '${stats['total_teachers'] ?? 0}',
                          trend: '+5%',
                          icon: Icons.menu_book_rounded,
                          iconColor: const Color(0xFF8B5CF6),
                        ),
                        _StatCard(
                          title: 'Active Quizzes',
                          value: '${stats['total_quizzes'] ?? 0}',
                          trend: '+15%',
                          icon: Icons.auto_graph_rounded,
                          iconColor: const Color(0xFFF59E0B),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Below Header Content
              Padding(
                padding: const EdgeInsets.only(top: 24, bottom: 24),
                child: Column(
                  children: [
                    // Quick Actions Row
                    Center(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _QuickLink(
                              title: 'Users',
                              icon: Icons.people_alt_rounded,
                              onTap: () => onNavigateToTab(1),
                            ),
                            const SizedBox(width: 16),
                            _QuickLink(
                              title: 'Classes',
                              icon: Icons.class_rounded,
                              onTap: () => onNavigateToTab(2),
                            ),
                            const SizedBox(width: 16),
                            _QuickLink(
                              title: 'Reports',
                              icon: Icons.assessment_rounded,
                              onTap: () => onNavigateToTab(3),
                            ),
                            const SizedBox(width: 16),
                            _QuickLink(
                              title: 'Subjects',
                              icon: Icons.menu_book_rounded,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const SubjectManagementScreen()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Alerts Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          if ((stats['alerts'] as List?)?.isNotEmpty ?? false)
                            ... (stats['alerts'] as List).map((alert) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _AlertPill(
                                message: alert['message'] as String,
                                type: alert['type'] as String,
                                action: alert['action'] as String? ?? 'NONE',
                                onNavigateToTab: onNavigateToTab,
                              ),
                            )),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                    
                    Responsive(
                      mobile: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Column(
                          children: [
                            _buildQuizActivityChartContainer(),
                            const SizedBox(height: 24),
                            _buildPerformanceDonutChartContainer(),
                          ],
                        ),
                      ),
                      desktop: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildQuizActivityChartContainer()),
                            const SizedBox(width: 24),
                            Expanded(child: _buildPerformanceDonutChartContainer()),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Recent Activity
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Recent Activity',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _RecentActivityList(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuizActivityChartContainer() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quiz Activity',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 24),
          _QuizActivityChart(),
        ],
      ),
    );
  }

  Widget _buildPerformanceDonutChartContainer() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Student Performance',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 24),
          _PerformanceDonutChart(),
        ],
      ),
    );
  }
}
