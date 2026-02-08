import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_provider.dart';
import 'package:mobile_app/features/teacher/presentation/create_quiz_screen.dart';
import 'package:mobile_app/features/teacher/presentation/manage_questions_screen.dart';

class LiveMonitoringScreen extends ConsumerStatefulWidget {
  final dynamic quizId;
  final String quizTitle;

  const LiveMonitoringScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  ConsumerState<LiveMonitoringScreen> createState() => _LiveMonitoringScreenState();
}

class _LiveMonitoringScreenState extends ConsumerState<LiveMonitoringScreen> {
  Timer? _refreshTimer;
  Timer? _uiTimer;
  Map<String, dynamic>? _data;
  bool _isInitialLoading = true;
  bool _hasShownFinishedDialog = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
    // Refresh every 5 seconds for "live" feel
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchData());
    // UI Tick every second to check for timer expiration
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        final remaining = _calculateRemainingTime();
        final status = _data?['status']?.toString().toLowerCase();
        
        // Show dialog if time hits zero OR status flips to finished while started
        if ((status == 'started' || status == 'finished') && 
            remaining == Duration.zero && 
            !_hasShownFinishedDialog) {
          _hasShownFinishedDialog = true;
          _showTimeUpDialog();
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _uiTimer?.cancel();
    super.dispose();
  }

  Duration _calculateRemainingTime() {
    if (_data == null) return Duration.zero;
    
    final status = _data?['status']?.toString().toLowerCase();
    
    if (status == 'finished') return Duration.zero;
    
    if (status != 'started') {
      return Duration(minutes: int.tryParse(_data?['remaining_minutes']?.toString() ?? '30') ?? 30);
    }

    final startStr = _data?['start_time'];
    final durationMin = int.tryParse(_data?['remaining_minutes']?.toString() ?? '30') ?? 30;
    
    if (startStr == null) return Duration(minutes: durationMin);
    
    final start = DateTime.tryParse(startStr);
    if (start == null) return Duration(minutes: durationMin);

    final end = start.add(Duration(minutes: durationMin));
    final now = DateTime.now();
    final diff = end.difference(now);
    
    return diff.isNegative ? Duration.zero : diff;
  }

  Future<void> _fetchData({bool manual = false}) async {
    if (manual) setState(() => _isRefreshing = true);
    debugPrint('🛑 [LiveMonitoring] Fetching data for quizId: ${widget.quizId}');
    
    try {
      final result = await ref.read(teacherProvider.notifier).fetchLiveProgress(widget.quizId);
      
      if (mounted) {
        setState(() {
          _data = result;
          
          if (_isInitialLoading) {
            final status = _data?['status']?.toString().toLowerCase();
            final remaining = _calculateRemainingTime();
            if (status == 'finished' || (status == 'started' && remaining == Duration.zero)) {
              _hasShownFinishedDialog = true;
            }
          }
          
          _isInitialLoading = false;
        });
      }
    } finally {
      if (mounted && manual) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _endQuiz() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildBeautifulDialog(
        title: 'End Quiz?',
        content: 'This will stop the quiz for all students. They will not be able to continue.',
        icon: Icons.stop_circle_rounded,
        confirmLabel: 'End Quiz',
        isDanger: true,
      ),
    );

    if (confirmed == true && mounted) {
      // Explicitly set to finished, don't just toggle
      await ref.read(teacherProvider.notifier).setQuizStatus(widget.quizId, 'finished');
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quiz session ended')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('🛑 [LiveMonitoring] Build called. Loading: $_isInitialLoading, Data: $_data');
    if (_isInitialLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final students = _data?['students'] as List? ?? [];
    final stats = _data?['stats'] as Map? ?? {};
    final remainingTime = _data?['remaining_minutes'] ?? 0;
    
    // Determine if quiz is finished (time up or inactive status)
    final String quizStatus = (_data?['status']?.toString() ?? 'inactive').toLowerCase();
    
    // Quiz is "finished" if explicitly set to 'finished' or if it was started and time ran out.
    // 'inactive' or 'draft' are pre-activation states, NOT finished states.
    final bool isFinished = quizStatus == 'finished' || (quizStatus == 'started' && remainingTime <= 0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildTopHeader(remainingTime, stats, isFinished, quizStatus),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Student Progress',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                      _isRefreshing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF6366F1),
                              ),
                            )
                          : TextButton(
                              onPressed: () => _fetchData(manual: true),
                              child: const Text(
                                'Refresh',
                                style: TextStyle(
                                  color: Color(0xFF6366F1),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildStudentList(students),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isFinished ? null : _buildControlBar(quizStatus),
    );
  }

  Widget _buildTopHeader(dynamic remainingTime, Map stats, bool isFinished, String status) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        left: 24,
        right: 24,
        bottom: 40,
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
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                ),
              ),
              _buildStatusBadgeExtended(isFinished, status),
            ],
          ),
          const SizedBox(height: 24),
          SelectableText(
            widget.quizTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          Text(
             _data?['class_name'] ?? 'General Class',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: _buildHeaderInfoCard(
                  'Room Code',
                   _data?['room_code'] ?? '...',
                   Icons.tag_rounded,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildHeaderInfoCard(
                  'Time Left',
                  _formatDuration(_calculateRemainingTime()),
                  Icons.access_time_filled_rounded,
                  isFinished: isFinished,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMiniStatCard('Active', stats['active']?.toString() ?? '0', Icons.people_rounded, const Color(0xFF10B981)),
              _buildMiniStatCard('Completed', stats['completed']?.toString() ?? '0', Icons.check_circle_rounded, const Color(0xFF6366F1)),
              _buildMiniStatCard('Not Started', stats['not_started']?.toString() ?? '0', Icons.info_rounded, const Color(0xFFF59E0B)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadgeExtended(bool isFinished, String status) {
    String statusText = 'Inactive';
    Color dotColor = Colors.white60;
    
    if (isFinished) {
      statusText = 'Finished';
    } else if (status == 'active') {
      statusText = 'Waiting Room';
      dotColor = const Color(0xFFF59E0B);
    } else if (status == 'started') {
      statusText = 'Live Exam';
      dotColor = const Color(0xFF10B981);
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                statusText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildManagementMenu(context, ref),
      ],
    );
  }

  Widget _buildControlBar(String status) {
    if (status == 'inactive' || status == 'draft') {
      return _buildActionButton(
        label: 'ACTIVATE JOIN ROOM',
        icon: Icons.power_settings_new_rounded,
        color: const Color(0xFF6366F1),
        onPressed: () => _updateStatus('active'),
      );
    } else if (status == 'active') {
       return _buildActionButton(
        label: '🔥 START QUIZ FOR ALL',
        icon: Icons.rocket_launch_rounded,
        color: const Color(0xFF10B981),
        onPressed: () => _updateStatus('started'),
      );
    } else {
       return _buildActionButton(
        label: 'END QUIZ SESSION',
        icon: Icons.cancel_outlined,
        color: const Color(0xFFEF4444),
        onPressed: () => _endQuiz(),
      );
    }
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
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
        child: SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 4,
              shadowColor: color.withValues(alpha: 0.3),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateStatus(String newStatus) async {
    final success = await ref.read(teacherProvider.notifier).setQuizStatus(widget.quizId, newStatus);
    
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status updated to ${newStatus.toUpperCase()}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update status'), backgroundColor: Colors.red),
        );
      }
    }
    
    _fetchData();
  }

  Future<void> _showTimeUpDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildBeautifulDialog(
        title: 'Quiz Finished!',
        content: 'The time limit for this quiz has been reached. All active student sessions are now being finalized.',
        icon: Icons.alarm_on_rounded,
        confirmLabel: 'Okay',
        onConfirm: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildManagementMenu(BuildContext context, WidgetRef ref) {
    // Find the quiz in the global state to get full object for editing
    final quizzes = ref.watch(teacherProvider).quizzes;
    final quiz = quizzes.where((q) => q.id == widget.quizId).firstOrNull;
    
    // Fallback status from local _data if quiz object not in provider list yet
    final String currentStatus = quiz?.status ?? (_data?['status']?.toString() ?? 'inactive');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onSelected: (value) => _handleMenuAction(value, quiz, ref),
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'edit',
            child: ListTile(
              leading: Icon(Icons.edit_outlined, size: 20, color: Color(0xFFA855F7)),
              title: Text('Edit Quiz'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
          const PopupMenuItem(
            value: 'questions',
            child: ListTile(
              leading: Icon(Icons.quiz_outlined, size: 20, color: Color(0xFFA855F7)),
              title: Text('Manage Questions'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
          PopupMenuItem(
            value: 'status',
            child: ListTile(
              leading: Icon(
                currentStatus == 'active' ? Icons.pause_circle_outline : Icons.play_circle_outline,
                size: 20,
                color: Color(0xFFA855F7),
              ),
              title: Text(currentStatus == 'active' ? 'Deactivate' : 'Activate'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
              title: Text('Delete Quiz', style: TextStyle(color: Colors.redAccent)),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String value, dynamic quiz, WidgetRef ref) async {
    if (value == 'edit' && quiz != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreateQuizScreen(quiz: quiz),
        ),
      );
    } else if (value == 'questions') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ManageQuestionsScreen(
            quizId: widget.quizId,
            quizTitle: widget.quizTitle,
          ),
        ),
      );
    } else if (value == 'status') {
       final String currentStatus = quiz?.status ?? (_data?['status']?.toString() ?? 'inactive');
       await ref.read(teacherProvider.notifier).toggleQuizStatus(widget.quizId, currentStatus);
       _fetchData(); // Refresh local state
    } else if (value == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _buildBeautifulDialog(
          title: 'Delete Quiz',
          content: 'Are you sure you want to delete this quiz? This cannot be undone.',
          icon: Icons.delete_forever_rounded,
          confirmLabel: 'Delete',
          isDanger: true,
        ),
      );
      if (confirmed == true && mounted) {
        await ref.read(teacherProvider.notifier).deleteQuiz(widget.quizId);
        if (mounted) Navigator.pop(context); // Go back to list
      }
    }
  }

  Widget _buildHeaderInfoCard(String label, String value, IconData icon, {bool isFinished = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white.withValues(alpha: 0.6), size: 14),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      width: (MediaQuery.of(context).size.width - 80) / 3,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStudentList(List students) {
    if (students.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Column(
            children: [
              Icon(Icons.people_outline, size: 60, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text(
                'No students active yet',
                style: TextStyle(color: Colors.grey[400]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: students.length,
      itemBuilder: (context, index) {
        final student = students[index];
        final rawStatus = (student['status'] ?? 'waiting').toString().toLowerCase();
        final totalQ = (student['total_questions'] as num?)?.toInt() ?? 0;
        final answeredQ = (student['answered_count'] as num?)?.toInt() ?? 0;
        
        // Fix 0/0 calculations
        final progress = totalQ > 0 ? (answeredQ / totalQ).clamp(0.0, 1.0) : 0.0;
        
        // Determine readable status and color
        String statusLabel = 'Waiting';
        Color statusColor = const Color(0xFFF59E0B); // Orange for waiting
        
        if (rawStatus == 'completed' || rawStatus == 'submitted' || rawStatus == 'graded') {
          statusLabel = 'Submitted';
          statusColor = const Color(0xFF6366F1); // Blue for done
        } else if (rawStatus == 'in_progress' || rawStatus == 'started') {
          statusLabel = 'In Progress';
          statusColor = const Color(0xFF10B981); // Green for taking exam
        } else if (rawStatus == 'blocked') {
          statusLabel = 'Blocked';
          statusColor = Colors.red;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SelectableText(
                    student['student_name'] ?? 'Unknown',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                   Text(
                    '$answeredQ/$totalQ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: totalQ > 0 && answeredQ >= totalQ ? const Color(0xFF6366F1) : const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   _buildStatusBadge(statusLabel, statusColor),
                   const Spacer(),
                   Text(
                    'Questions',
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Row(
                    children: [
                      const Icon(Icons.trending_up, size: 14, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 4),
                      Text(
                        '${(progress * 100).toInt()}% Complete',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Just now',
            style: TextStyle(
              color: const Color(0xFF94A3B8),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeautifulDialog({
    required String title,
    required String content,
    required    IconData icon,
    required String confirmLabel,
    VoidCallback? onConfirm,
    bool isDanger = false,
  }) {
    final primaryColor = isDanger ? const Color(0xFFEF4444) : const Color(0xFF6366F1);
    
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: primaryColor, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              content,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                if (!isDanger && confirmLabel == 'Okay') // Just one button for notifications
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onConfirm ?? () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        confirmLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  )
                else ...[
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onConfirm ?? () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        confirmLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inSeconds <= 0) return '00:00';
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
