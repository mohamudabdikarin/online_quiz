import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';
import 'dart:math';

import 'admin_provider.dart';
import 'user_management_screen.dart';
import 'class_management_screen.dart';
import '../data/report_export_service.dart';
import '../../../core/utils/responsive.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  final bool isBottomTab;
  const ReportsScreen({super.key, this.isBottomTab = false});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _selectedIndex = 3;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminProvider.notifier).fetchReports();
      ref.read(adminProvider.notifier).fetchStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    const themeColor = Color(0xFF10B981);
    const bgColor = Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              children: [
                _buildPremiumHeader(context, themeColor),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGlassSummaryCards(),
                      const SizedBox(height: 32),
                      Responsive(
                        mobile: Column(
                          children: [
                            _buildChartCard(
                              title: 'Average Score Trend',
                              subtitle: '6 months',
                              child: const _ScoreTrendChart(),
                            ),
                            const SizedBox(height: 24),
                            _buildChartCard(
                              title: 'Performance by Subject',
                              child: const _SubjectPerformanceChart(),
                            ),
                          ],
                        ),
                        desktop: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildChartCard(
                                title: 'Average Score Trend',
                                subtitle: '6 months',
                                child: const _ScoreTrendChart(),
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: _buildChartCard(
                                title: 'Performance by Subject',
                                child: const _SubjectPerformanceChart(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildChartCard(
                        title: 'Student Performance Distribution',
                        child: const _PerformanceDistributionChart(),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'Top Performers',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildTopPerformersList(),
                      const SizedBox(height: 32),
                      const Text(
                        'Export Reports',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildExportSection(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.isBottomTab ? null : _buildBottomNav(themeColor),
    );
  }

  Widget _buildPremiumHeader(BuildContext context, Color themeColor) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          center: Alignment(0.7, -0.6),
          radius: 1.5,
          colors: [
            Color(0xFF34D399),
            Color(0xFF10B981),
            Color(0xFF059669),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(50),
          bottomRight: Radius.circular(50),
        ),
        boxShadow: [
          BoxShadow(
            color: themeColor.withValues(alpha: 0.3),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        bottom: 50,
        left: 24,
        right: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!widget.isBottomTab)
                _buildIconButton(Icons.arrow_back_rounded, () => Navigator.pop(context))
              else
                const SizedBox(width: 48, height: 48), // Spacer
              const Text(
                'Reports',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(width: 48), // Maintenance of spacing/centering
            ],
          ),
          const SizedBox(height: 40),
          const Text(
            'Reports & Analytics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 14),
                const SizedBox(width: 8),
                Text(
                  'Comprehensive system-wide insights',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onTap) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1),
          ),
          child: GestureDetector(
            onTap: onTap,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassSummaryCards() {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    
    final avgScore = stats['avg_score'] ?? 0;
    final participation = stats['participation_rate'] ?? 0;
    
    return Row(
      children: [
        Expanded(child: _buildGlassCard('${stats['total_quizzes'] ?? 0}', 'Quizzes', '+12%', const Color(0xFF10B981))),
        const SizedBox(width: 12),
        Expanded(child: _buildGlassCard('$avgScore%', 'Avg Score', '+5%', const Color(0xFF10B981))),
        const SizedBox(width: 12),
        Expanded(child: _buildGlassCard('$participation%', 'Participation', '+8%', const Color(0xFFF59E0B))),
      ],
    );
  }

  Widget _buildGlassCard(String value, String title, String trend, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accentColor.withValues(alpha: 0.1), accentColor.withValues(alpha: 0.2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              title.contains('Quiz') ? Icons.waves_rounded : (title.contains('Score') ? Icons.lightbulb_outline_rounded : Icons.people_outline_rounded),
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              trend,
              style: const TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard({required String title, String? subtitle, required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  if (subtitle != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        subtitle,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF10B981), fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: Responsive.isMobile(context) ? 450 : 400,
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopPerformersList() {
    final reports = ref.watch(adminProvider.select((s) => s.reports));
    final performers = (reports['top_performers'] as List?) ?? [];
    
    final colors = [
      const Color(0xFFF59E0B),
      const Color(0xFF94A3B8),
      const Color(0xFFF97316),
      const Color(0xFF059669),
      const Color(0xFF10B981),
    ];

    if (performers.isEmpty) {
      return const Center(child: Text('No performers data available', style: TextStyle(color: Color(0xFF94A3B8))));
    }

    return Column(
      children: performers.asMap().entries.map((entry) {
        final index = entry.key;
        final p = entry.value as Map<String, dynamic>;
        
        return _buildPerformerRow({
          'rank': '#${index + 1}',
          'name': p['name'] ?? 'Unknown',
          'class': 'Top Student',
          'score': '${p['score']}%',
          'quizzes': '${p['quizzes']} quizzes',
          'color': colors[index % colors.length],
        });
      }).toList(),
    );
  }

  Widget _buildPerformerRow(Map<String, dynamic> p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [(p['color'] as Color).withValues(alpha: 0.15), (p['color'] as Color).withValues(alpha: 0.25)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              p['rank'] as String,
              style: TextStyle(color: (p['color'] as Color).withValues(alpha: 0.9), fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  p['name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1E293B), fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  p['class'] as String,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                p['score'] as String,
                style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF10B981), fontSize: 16),
              ),
              Text(
                p['quizzes'] as String,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExportSection() {
    final reports = ref.watch(adminProvider.select((s) => s.reports));
    
    if (Responsive.isMobile(context)) {
      return Column(
        children: [
          _buildExportCard(
            'Student Performance',
            'Detailed visual analysis',
            Icons.people_outline_rounded,
            const Color(0xFF10B981),
            () => _handleExport('Student Performance', reports['student_performance'] ?? []),
          ),
          _buildExportCard(
            'Quiz Metrics',
            'Completion & success rates',
            Icons.waves_rounded,
            const Color(0xFF10B981),
            () => _handleExport('Quiz Metrics', reports['quiz_metrics'] ?? []),
          ),
          _buildExportCard(
            'Teaching Insights',
            'Effectiveness heatmaps',
            Icons.school_rounded,
            const Color(0xFFF59E0B),
            () => _handleExport('Teaching Insights', reports['subject_performance'] ?? []),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildExportCard(
            'Student Performance',
            'Detailed analysis',
            Icons.people_outline_rounded,
            const Color(0xFF10B981),
            () => _handleExport('Student Performance', reports['student_performance'] ?? []),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildExportCard(
            'Quiz Metrics',
            'Success rates',
            Icons.waves_rounded,
            const Color(0xFF10B981),
            () => _handleExport('Quiz Metrics', reports['quiz_metrics'] ?? []),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildExportCard(
            'Teaching Insights',
            'Effectiveness',
            Icons.school_rounded,
            const Color(0xFFF59E0B),
            () => _handleExport('Teaching Insights', reports['subject_performance'] ?? []),
          ),
        ),
      ],
    );
  }

  Future<void> _handleExport(String type, List<dynamic> data) async {
    if (_isExporting) return;
    
    setState(() => _isExporting = true);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Text('Generating $type report...'),
          ],
        ),
        duration: const Duration(seconds: 1),
      ),
    );

    try {
      if (type == 'Student Performance') {
        await ReportExportService.exportStudentPerformance(data);
      } else if (type == 'Quiz Metrics') {
        await ReportExportService.exportQuizMetrics(data);
      } else {
        await ReportExportService.exportSubjectInsights(data);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$type report processed successfully'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Widget _buildExportCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: _isExporting ? null : onTap,
      child: Opacity(
        opacity: _isExporting ? 0.6 : 1.0,
        child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1E293B), fontSize: 15),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF94A3B8), size: 14),
            ),
          ],
        ),
      ),
    ),
  );
}


  Widget _buildBottomNav(Color themeColor) {
    return Container(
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
              onTap: () {
                setState(() => _selectedIndex = 0);
                Navigator.pop(context);
              },
            ),
            _BottomNavItem(
              icon: Icons.people_alt_rounded,
              label: 'Users',
              isSelected: _selectedIndex == 1,
              onTap: () {
                setState(() => _selectedIndex = 1);
                 Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const UserManagementScreen()),
                );
              },
            ),
            _BottomNavItem(
              icon: Icons.settings_suggest_rounded,
              label: 'Classes',
              isSelected: _selectedIndex == 2,
              onTap: () {
                setState(() => _selectedIndex = 2);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const ClassManagementScreen()),
                );
              },
            ),
            _BottomNavItem(
              icon: Icons.bar_chart_rounded,
              label: 'Reports',
              isSelected: _selectedIndex == 3,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
          ],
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
    const themeColor = Color(0xFF10B981);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? themeColor.withValues(alpha: 0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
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
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
              color: isSelected ? themeColor : const Color(0xFF94A3B8),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreTrendChart extends ConsumerWidget {
  const _ScoreTrendChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    final trend = (stats['activity_trend'] as List?) ?? [];

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 220, maxHeight: 220),
      child: CustomPaint(
        size: const Size(double.infinity, 220),
        painter: _PremiumLineChartPainter(
          data: trend.map((t) => (t['count'] as num).toDouble()).toList(),
          months: trend.isNotEmpty 
            ? trend.map((t) => t['month'] as String).toList() 
            : ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
        ),
      ),
    );
  }
}

class _PremiumLineChartPainter extends CustomPainter {
  final List<double> data;
  final List<String> months;

  _PremiumLineChartPainter({required this.data, required this.months});

  @override
  void paint(Canvas canvas, Size size) {
    // If no data, use a flat line or placeholder
    final displayData = data.isEmpty ? [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] : data;
    final displayMonths = months;
    
    final paint = Paint()
      ..color = const Color(0xFF6366F1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF6366F1).withValues(alpha: 0.2),
          const Color(0xFF6366F1).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final shadowPaint = Paint()
      ..color = const Color(0xFF6366F1).withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;

    const labelStyle = TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w700);
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    double maxVal = displayData.reduce(max);
    if (maxVal < 10) maxVal = 10;
    maxVal = (maxVal * 1.2).ceilToDouble(); // Add some padding on top
    
    // Use fixed spacing between points instead of spreading to fill width
    const double pointSpacing = 60.0;
    double getX(int index) => (index * pointSpacing) + 40;
    double getY(double val) => size.height - 45 - (val * (size.height - 70) / maxVal);

    // Draw grid & Y labels
    for (int i = 0; i <= 4; i++) {
       double val = (maxVal / 4) * i;
       double y = getY(val);
       canvas.drawLine(Offset(40, y), Offset(size.width, y), gridPaint);
       
       textPainter.text = TextSpan(text: val.toInt().toString(), style: labelStyle);
       textPainter.layout();
       textPainter.paint(canvas, Offset(12, y - 6));
    }

    // Path for line and shadow
    final path = Path();
    for (int i = 0; i < displayData.length; i++) {
      if (i == 0) {
        path.moveTo(getX(i), getY(displayData[i]));
      } else {
        path.lineTo(getX(i), getY(displayData[i]));
      }
    }

    // Path for filled area
    final fillPath = Path.from(path);
    fillPath.lineTo(getX(displayData.length - 1), size.height - 45);
    fillPath.lineTo(getX(0), size.height - 45);
    fillPath.close();

    // Draw Area
    canvas.drawPath(fillPath, areaPaint);

    // Draw Shadow for depth
    canvas.drawPath(path, shadowPaint);

    // Draw Main Line
    canvas.drawPath(path, paint);

    // Draw Labels & Points
    for (int i = 0; i < displayData.length; i++) {
      final center = Offset(getX(i), getY(displayData[i]));
      
      // Outer glow
      canvas.drawCircle(center, 8, Paint()..color = const Color(0xFF6366F1).withValues(alpha: 0.1));
      // White border
      canvas.drawCircle(center, 5, Paint()..color = Colors.white);
      // Indigo center
      canvas.drawCircle(center, 3, Paint()..color = const Color(0xFF6366F1));
      
      textPainter.text = TextSpan(text: displayMonths[i], style: labelStyle);
      textPainter.layout();
      textPainter.paint(canvas, Offset(getX(i) - 12, size.height - 25));
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class _SubjectPerformanceChart extends ConsumerWidget {
  const _SubjectPerformanceChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(adminProvider.select((s) => s.reports));
    final subjectData = (reports['subject_performance'] as List?) ?? [];
    
    final colorPalette = [
      const Color(0xFF10B981),
      const Color(0xFF3B82F6),
      const Color(0xFF6366F1),
      const Color(0xFFF59E0B),
    ];

    final subjects = subjectData.isNotEmpty 
      ? subjectData.asMap().entries.map((entry) => {
          'label': entry.value['label'],
          'value': (entry.value['value'] as num).toDouble(),
          'color': colorPalette[entry.key % colorPalette.length],
        }).toList()
      : [
          {'label': 'Math', 'value': 85.0, 'color': colorPalette[0]},
          {'label': 'Science', 'value': 65.0, 'color': colorPalette[1]},
          {'label': 'English', 'value': 45.0, 'color': colorPalette[2]},
        ];

    return SizedBox(
      height: 230, // Taller chart area
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: subjects.map((s) => _buildBar(s)).toList(),
        ),
      ),
    );
  }

  Widget _buildBar(Map<String, dynamic> s) {
    final double value = s['value'] as double;
    // Taller bars: 40px base + 1.4x scale
    final double barHeight = 40.0 + (value * 1.4).clamp(0.0, 140.0);
    final color = s['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(right: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '${value.toInt()}%',
            style: TextStyle(
              color: color, 
              fontSize: 12, 
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: 48,
            height: barHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.6)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 70, // More space for labels
            child: Text(
              s['label'] as String,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.visible,
              style: const TextStyle(
                fontSize: 11, 
                color: Color(0xFF64748B), 
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerformanceDistributionChart extends ConsumerWidget {
  const _PerformanceDistributionChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminProvider.select((s) => s.stats));
    final dist = stats['performance_distribution'] ?? {
      'excellent': 0,
      'good': 0,
      'average': 0,
      'below_avg': 0
    };

    final double excellent = (dist['excellent'] as num).toDouble();
    final double good = (dist['good'] as num).toDouble();
    final double average = (dist['average'] as num).toDouble();
    final double belowAvg = (dist['below_avg'] as num).toDouble();
    final double total = excellent + good + average + belowAvg;

    final categories = [
      {'label': 'Excellent', 'value': excellent, 'color': const Color(0xFF10B981)},
      {'label': 'Good', 'value': good, 'color': const Color(0xFF3B82F6)},
      {'label': 'Average', 'value': average, 'color': const Color(0xFFF59E0B)},
      {'label': 'Below Avg', 'value': belowAvg, 'color': const Color(0xFFEF4444)},
    ];

    return Responsive(
      mobile: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 160,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(130, 130),
                    painter: _DonutChartPainter(categories: categories, total: total),
                  ),
                  _buildTotalCounter(stats),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildLegend(categories, total),
        ],
      ),
      desktop: SizedBox(
        height: 180,
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Container(
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(140, 140),
                      painter: _DonutChartPainter(categories: categories, total: total),
                    ),
                    _buildTotalCounter(stats),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 5,
              child: _buildLegend(categories, total),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalCounter(Map<String, dynamic> stats) {
    return Column(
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
    );
  }

  Widget _buildLegend(List<Map<String, dynamic>> categories, double total) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: categories.map((cat) {
        final double val = cat['value'] as double;
        final int percent = total > 0 ? ((val / total) * 100).round() : 0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cat['color'] as Color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  cat['label'] as String,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> categories;
  final double total;

  _DonutChartPainter({required this.categories, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 14.0;
    
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (total == 0) {
      paint.color = const Color(0xFFF1F5F9);
      canvas.drawCircle(center, radius - strokeWidth / 2, paint);
      return;
    }

    double startAngle = -pi / 2;
    for (var cat in categories) {
      final double value = cat['value'] as double;
      if (value == 0) continue;
      
      final sweepAngle = (value / total) * 2 * pi;
      paint.color = cat['color'] as Color;
      
      // Draw glow
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 2
        ..strokeCap = StrokeCap.round
        ..color = (cat['color'] as Color).withValues(alpha: 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        glowPaint,
      );

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
