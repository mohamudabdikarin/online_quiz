import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/utils/responsive.dart';
import 'package:mobile_app/core/utils/date_formatter.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_results_hub.dart';
import 'package:mobile_app/features/auth/presentation/auth_provider.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_provider.dart';
import 'package:mobile_app/features/teacher/presentation/quiz_list_screen.dart';
import 'package:mobile_app/features/teacher/presentation/create_quiz_screen.dart';
import 'package:mobile_app/features/teacher/presentation/live_monitoring_screen.dart';
import 'package:mobile_app/features/teacher/presentation/class_list_screen.dart';
import 'package:mobile_app/features/teacher/presentation/quiz_results_screen.dart';
import 'package:mobile_app/shared/widgets/app_drawer.dart';

class TeacherDashboardScreen extends ConsumerStatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  ConsumerState<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends ConsumerState<TeacherDashboardScreen> {
  void _onBottomNavTapped(int index) {
    if (index == ref.read(teacherTabIndexProvider)) return;
    ref.read(teacherTabIndexProvider.notifier).state = index;
  }
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(teacherProvider.notifier).fetchDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(teacherTabIndexProvider);
    // Keep user check
    final user = ref.watch(authProvider).user;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('User session lost. Please login again.')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const AppDrawer(),
      body: IndexedStack(
        index: currentIndex,
        children: [
          const _TeacherHomeView(),
          const CreateQuizScreen(isBottomTab: true),
          const QuizListScreen(isBottomTab: true),
          const TeacherResultsHub(isBottomTab: true),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(currentIndex),
    );
  }

  // ... _buildBottomNav and _buildNavItem methods remain here ...
  Widget _buildBottomNav(int currentIndex) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_rounded, 'Home', currentIndex == 0, 0),
            _buildNavItem(Icons.add_box_rounded, 'Create', currentIndex == 1, 1),
            _buildNavItem(Icons.monitor_rounded, 'Monitor', currentIndex == 2, 2),
            _buildNavItem(Icons.analytics_rounded, 'Grade', currentIndex == 3, 3),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isSelected, int index) {
    final color = isSelected ? const Color(0xFF6366F1) : const Color(0xFF64748B);
    return GestureDetector(
      onTap: () => _onBottomNavTapped(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherHomeView extends ConsumerWidget {
  const _TeacherHomeView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final state = ref.watch(teacherProvider);
    final stats = state.stats;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: RefreshIndicator(
          onRefresh: () => ref.read(teacherProvider.notifier).fetchDashboard(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                // Header Section with Stats
                Container(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 20,
                    left: 24,
                    right: 24,
                    bottom: 32,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(builder: (context) {
                            return IconButton(
                              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                              onPressed: () => Scaffold.of(context).openDrawer(),
                            );
                          }),
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.person_rounded, color: Colors.white),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Welcome back,',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16),
                      ),
                      Text(
                        'Prof. ${user?.name ?? ""}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Stats Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: Responsive.isMobile(context) ? 2 : (Responsive.isTablet(context) ? 2 : 4),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: Responsive.isMobile(context) ? 1.2 : (Responsive.isTablet(context) ? 2.0 : 1.35),
                        children: [
                          _buildStatCard(
                            context,
                            'Total Quizzes',
                            '${stats?['total_quizzes'] ?? 0}',
                            Icons.assignment_turned_in_rounded,
                            const Color(0xFF6366F1),
                            () => Navigator.push(context, MaterialPageRoute(builder: (context) => const QuizListScreen())),
                          ),
                          _buildStatCard(
                            context,
                            'Active Now',
                            '${state.quizzes.where((q) => q.status == 'active' || q.status == 'started').length}',
                            Icons.timer_rounded,
                            const Color(0xFF10B981),
                            () => Navigator.push(context, MaterialPageRoute(builder: (context) => const QuizListScreen())),
                          ),
                          _buildStatCard(
                            context,
                            'Total Students',
                            '${stats?['total_students'] ?? 0}',
                            Icons.people_alt_rounded,
                            const Color(0xFFF59E0B),
                            () {},
                          ),
                          _buildStatCard(
                            context,
                            'Avg Score',
                            '${stats?['avg_score'] ?? 0}%',
                            Icons.trending_up_rounded,
                            const Color(0xFFEC4899),
                            () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TeacherResultsHub())),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                              'Create Quiz',
                              Icons.add_rounded,
                              const Color(0xFF6366F1),
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const CreateQuizScreen()),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildActionButton(
                              'Monitor Live',
                              Icons.remove_red_eye_rounded,
                              const Color(0xFFF43F5E),
                              () {
                                final activeQuiz = state.quizzes.firstWhere(
                                  (q) => q.status == 'active' || q.status == 'started',
                                  orElse: () => state.quizzes.first,
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => LiveMonitoringScreen(
                                      quizId: activeQuiz.id,
                                      quizTitle: activeQuiz.title,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildActionButton(
                              'Classes',
                              Icons.people_alt_rounded,
                              const Color(0xFF10B981),
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const ClassListScreen()),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Active Quizzes Section
                      _buildSectionHeader('Active Quizzes', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const QuizListScreen()),
                        );
                      }),
                      const SizedBox(height: 16),
                      if (state.quizzes.any((q) => q.status == 'active' || q.status == 'started'))
                        ...state.quizzes
                            .where((q) => q.status == 'active' || q.status == 'started')
                            .take(3)
                            .map((q) => _buildQuizCard(context, ref, q))
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1).withValues(alpha: 0.05),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.celebration_rounded,
                                  color: Color(0xFF6366F1),
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'You\'re all caught up!',
                                style: TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'No quizzes are currently live. Ready to start another session?',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 14,
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      
                      const SizedBox(height: 32),
                      _buildSectionHeader('Pending Grading', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const TeacherResultsHub()),
                        );
                      }),
                      const SizedBox(height: 16),
                      Builder(builder: (context) {
                        final pendingQuizzes = state.quizzes.where((q) {
                          final total = q.additionalData?['total_submissions'] ?? 0;
                          final graded = q.additionalData?['graded_submissions'] ?? 0;
                          return total > 0 && graded < total;
                        }).toList();

                        if (pendingQuizzes.isEmpty) {
                          return _buildGradingEmptyState();
                        }

                        return Column(
                          children: pendingQuizzes.take(3).map((q) {
                            final total = q.additionalData?['total_submissions'] ?? 0;
                            final graded = q.additionalData?['graded_submissions'] ?? 0;
                            final percent = total > 0 ? graded / total : 0.0;
                            final timeAgo = DateFormatter.getTimeAgo(q.additionalData?['last_submission_at']);
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildGradingPlaceholder(
                                q.title,
                                '$graded/$total',
                                percent.toDouble(),
                                timeAgo,
                                () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TeacherQuizResultsScreen(
                                        quizId: q.id,
                                        quizTitle: q.title,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          }).toList(),
                        );
                      }),
                      const SizedBox(height: 80), // Space for bottom nav
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon, Color iconColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildActionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text('View All', style: TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildQuizCard(BuildContext context, WidgetRef ref, dynamic q) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveMonitoringScreen(
              quizId: q.id,
              quizTitle: q.title,
            ),
          ),
        );
      },
      child: Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      q.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      q.additionalData?['class_name'] ?? 'Multiple Classes',
                      style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Builder(builder: (context) {
                final String status = q.status.toLowerCase();
                Color color = const Color(0xFF64748B);
                String label = 'Inactive';
                
                if (status == 'started') {
                  color = const Color(0xFF10B981);
                  label = 'Live';
                } else if (status == 'active') {
                  color = const Color(0xFF6366F1);
                  label = 'Joinable';
                } else if (status == 'finished') {
                  color = const Color(0xFF64748B);
                  label = 'Finished';
                }

                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(radius: 3, backgroundColor: color),
                          const SizedBox(width: 6),
                          Text(
                            label, 
                            style: TextStyle(
                              color: color, 
                              fontSize: 11, 
                              fontWeight: FontWeight.bold
                            )
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 120),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => CreateQuizScreen(quiz: q)),
                          );
                        } else if (value == 'delete') {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Quiz'),
                              content: Text('Are you sure you want to delete "${q.title}" and all its results?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref.read(teacherProvider.notifier).deleteQuiz(q.id);
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 18, color: Color(0xFF64748B)),
                              SizedBox(width: 10),
                              Text('Edit Quiz', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFEF4444)),
                              SizedBox(width: 10),
                              Text('Delete Quiz', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFEF4444))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.people_outline_rounded, size: 16, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(
                    '${q.additionalData?['student_count'] ?? 0}', 
                    style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600)
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.access_time_rounded, size: 16, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(
                    '${q.durationMinutes} min', 
                    style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600)
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  q.roomCode ?? '...',
                  style: const TextStyle(color: Color(0xFF4F46E5), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

  Widget _buildGradingPlaceholder(String title, String progress, double percent, String timeLabel, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xFF1E293B),
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    progress,
                    style: const TextStyle(
                      color: Color(0xFFEA580C),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              timeLabel,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 10,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradingEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history_edu_rounded, color: Color(0xFFF59E0B), size: 24),
          ),
          const SizedBox(height: 16),
          const Text(
            'Everything Graded',
            style: TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'No pending submissions to review.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

