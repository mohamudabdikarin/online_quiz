import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_provider.dart';
import 'package:mobile_app/core/utils/date_formatter.dart';
import 'package:mobile_app/features/teacher/presentation/detailed_grading_screen.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_dashboard_screen.dart';
import 'package:mobile_app/features/teacher/presentation/create_quiz_screen.dart';
import 'package:mobile_app/features/teacher/presentation/quiz_list_screen.dart';

class TeacherQuizResultsScreen extends ConsumerStatefulWidget {
  final dynamic quizId;
  final String quizTitle;

  final int? classId;

  const TeacherQuizResultsScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
    this.classId,
  });

  @override
  ConsumerState<TeacherQuizResultsScreen> createState() => _TeacherQuizResultsScreenState();
}

class _TeacherQuizResultsScreenState extends ConsumerState<TeacherQuizResultsScreen> {
  List<dynamic> _results = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedFilter = 'All'; // All, Pending, Graded
  int _currentIndex = 3; // Fixed to 'Grade' tab

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    final results = widget.classId != null
        ? await ref.read(teacherProvider.notifier).fetchClassQuizResults(widget.classId!, widget.quizId)
        : await ref.read(teacherProvider.notifier).fetchResults(widget.quizId);
    if (mounted) {
      setState(() {
        _results = results;
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filteredResults {
    return _results.where((res) {
      final name = (res['student_name'] ?? '').toString().toLowerCase();
      final matchesSearch = name.contains(_searchQuery.toLowerCase());
      
      final status = (res['status'] ?? 'waiting').toString().toLowerCase();
      
      if (_selectedFilter == 'All') return matchesSearch;
      if (_selectedFilter == 'Pending') {
        // Pending grading: is submitted but NOT yet 'completed' or 'graded'
        return matchesSearch && (status == 'submitted');
      }
      if (_selectedFilter == 'Graded') {
        return matchesSearch && (status == 'completed' || status == 'graded');
      }
      return matchesSearch;
    }).toList();
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    
    // Quick navigation from results screen
    if (index == 0) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const TeacherDashboardScreen()),
        (route) => false,
      );
    } else if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateQuizScreen()));
    } else if (index == 2) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const QuizListScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // Premium Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              left: 24,
              right: 24,
              bottom: 40,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Back to quizzes',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  widget.quizTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildHeaderStat(Icons.people_alt_rounded, '${_results.length} Joined'),
                    const SizedBox(width: 16),
                    _buildHeaderStat(Icons.task_alt_rounded, 
                        '${_results.where((r) => r['status'] == 'submitted' || r['status'] == 'completed' || r['status'] == 'graded').length} Submitted'),
                  ],
                ),
              ],
            ),
          ),

          // Search and Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search students...',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 15),
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Filter Chips
                Row(
                  children: [
                    _buildFilterChip('All'),
                    const SizedBox(width: 12),
                    _buildFilterChip('Pending'),
                    const SizedBox(width: 12),
                    _buildFilterChip('Graded'),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
                : _filteredResults.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadResults,
                        color: const Color(0xFF6366F1),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          itemCount: _filteredResults.length,
                          itemBuilder: (context, index) {
                            return _ResultCard(
                              res: _filteredResults[index],
                              onReload: _loadResults,
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHeaderStat(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6366F1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: isSelected 
                  ? const Color(0xFF6366F1).withValues(alpha: 0.3)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF64748B),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[300]),
          ),
          const SizedBox(height: 24),
          const Text(
            'No matches found',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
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
            _buildNavItem(Icons.home_rounded, 'Home', _currentIndex == 0, 0),
            _buildNavItem(Icons.add_box_rounded, 'Create', _currentIndex == 1, 1),
            _buildNavItem(Icons.monitor_rounded, 'Monitor', _currentIndex == 2, 2),
            _buildNavItem(Icons.analytics_rounded, 'Grade', _currentIndex == 3, 3),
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

class _ResultCard extends StatelessWidget {
  final dynamic res;
  final VoidCallback onReload;

  const _ResultCard({required this.res, required this.onReload});

  @override
  Widget build(BuildContext context) {
    final status = (res['status'] ?? 'waiting').toString().toLowerCase();
    final isSubmitted = status == 'submitted' || status == 'completed' || status == 'graded';
    final isGraded = status == 'completed' || status == 'graded';
    final isInProgress = status == 'in_progress' || status == 'started';
    
    // Status styling
    Color statusColor;
    Color statusBg;
    String statusText;
    IconData? statusIcon;

    if (isGraded) {
      statusColor = const Color(0xFF10B981); // Green
      statusBg = const Color(0xFFF0FDF4);
      statusText = 'Graded';
      statusIcon = Icons.check_circle_rounded;
    } else if (status == 'submitted') {
      statusColor = const Color(0xFF6366F1); // Indigo
      statusBg = const Color(0xFFEEF2FF);
      statusText = 'Needs Grading';
      statusIcon = Icons.pending_actions_rounded;
    } else if (isInProgress) {
      statusColor = const Color(0xFFF59E0B); // Amber
      statusBg = const Color(0xFFFFF7ED);
      statusText = 'In Progress';
      statusIcon = Icons.timer_rounded;
    } else {
      statusColor = const Color(0xFF64748B); // Slate
      statusBg = const Color(0xFFF8FAFC);
      statusText = 'Waiting';
      statusIcon = Icons.hourglass_empty_rounded;
    }

    final timestamp = res['submitted_at'] ?? res['created_at'];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            if (res['result_id'] != null) {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DetailedGradingScreen(
                    resultId: res['result_id'],
                    studentName: res['student_name'] ?? 'Student',
                  ),
                ),
              );
              
              if (result == true) {
                onReload();
              }
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        res['student_name'] ?? 'Unknown Student',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isInProgress ? 'Started recently' : DateFormatter.getTimeAgo(timestamp),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSubmitted) const SizedBox(height: 8),
                    if (isSubmitted)
                      Text(
                        '${res['score'] ?? 0}/${res['total_points'] ?? 100}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: isGraded ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
