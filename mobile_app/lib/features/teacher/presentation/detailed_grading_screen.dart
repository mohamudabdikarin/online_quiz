import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/utils/date_formatter.dart';
import 'teacher_provider.dart';

class DetailedGradingScreen extends ConsumerStatefulWidget {
  final dynamic resultId;
  final String studentName;

  const DetailedGradingScreen({
    super.key,
    required this.resultId,
    required this.studentName,
  });

  @override
  ConsumerState<DetailedGradingScreen> createState() => _DetailedGradingScreenState();
}

class _DetailedGradingScreenState extends ConsumerState<DetailedGradingScreen> {
  Map<String, dynamic>? _data;
  bool _isLoading = true;
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, double> _maxPoints = {}; // Track max points for validation
  double _currentTotalScore = 0.0;
  String? _errorMessage;

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double _toDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      // Using the data source/provider logic we verified works
      final data = await ref.read(teacherProvider.notifier).fetchStudentResultDetails(widget.resultId);
      if (mounted) {
        setState(() {
          _data = data;
          _isLoading = false;
          if (data != null) {
            final answersRaw = data['answers'] as List<dynamic>? ?? [];
            final answers = answersRaw.where((e) => e != null && e is Map).toList();
            
            double initialTotal = 0.0;
            for (var ans in answers) {
              final qId = (ans['question_id'] ?? '').toString();
              if (qId.isEmpty) continue;
              final max = _toDouble(ans['max_points'] ?? ans['points']);
              final pts = _toDouble(ans['points_awarded']);
              
              _maxPoints[qId] = max;
              final validPts = pts > max ? max : pts;
              initialTotal += validPts;

              // Initialize controller with clamped points
              _controllers[qId] = TextEditingController(text: validPts.toStringAsFixed(validPts % 1 == 0 ? 0 : 1));
            }
            _currentTotalScore = initialTotal;
          } else {
            _errorMessage = 'Attempt not found in database';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  void _updateTotalScore() {
    double total = 0.0;
    _controllers.forEach((qId, controller) {
      double val = double.tryParse(controller.text) ?? 0.0;
      final max = _maxPoints[qId] ?? 0.0;
      // Logical validation: Cap points awarded at max points
      if (val > max) val = max;
      total += val;
    });
    setState(() {
      _currentTotalScore = total;
    });
  }

  Future<void> _submitGrades() async {
    final Map<String, dynamic> grades = {};
    _controllers.forEach((qId, controller) {
      double val = double.tryParse(controller.text) ?? 0.0;
      final max = _maxPoints[qId] ?? 0.0;
      // Ensure we don't submit grades higher than max allowed
      grades[qId] = val > max ? max : val;
    });

    final success = await ref.read(teacherProvider.notifier).submitGrades(widget.resultId, grades);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Grades submitted successfully!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          _buildCustomHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _data == null
                    ? _buildErrorState()
                    : _buildContent(),
          ),
        ],
      ),
      bottomNavigationBar: _isLoading || _data == null ? null : _buildBottomBar(),
    );
  }

  Widget _buildCustomHeader() {
    final submittedAt = _data?['submitted_at'];
    final timeAgo = 'Submitted ${DateFormatter.getTimeAgo(submittedAt)}';

    return Container(
      width: double.infinity,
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
          colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Row(
              children: [
                const Icon(Icons.arrow_back, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Back to list',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            widget.studentName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            timeAgo,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded, size: 64, color: Colors.red[300]),
          const SizedBox(height: 16),
          const Text('Failed to load details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(_errorMessage ?? 'Unknown error', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(onPressed: _fetchDetails, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildContent() {
    // ROBUST LISTVIEW IMPLEMENTATION
    try {
      final answersRaw = _data!['answers'] as List<dynamic>? ?? [];
      final answers = answersRaw.where((e) => e != null && e is Map).toList();

      if (answers.isEmpty) {
        final status = (_data!['status'] ?? 'waiting').toString().toLowerCase();
        String message = "No answers submitted.";
        if (status == 'waiting') {
          message = "Student is currently in the waiting room and hasn't started the exam yet.";
        } else if (status == 'in_progress') {
          message = "Student is currently taking the exam. Answers will appear once they submit.";
        }
        
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.hourglass_empty_rounded, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: answers.length,
        itemBuilder: (context, index) {
          final ans = answers[index];
          final qId = ans['question_id']?.toString() ?? '';
          return _AnswerCard(
            answer: ans,
            index: index + 1,
            controller: _controllers[qId] ?? TextEditingController(),
            onChanged: (val) => _updateTotalScore(),
            safeToDouble: _toDouble,
            isTimeout: _data?['is_timeout'] == true,
          );
        },
      );
    } catch (e, stack) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Error rendering list: $e\n$stack', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
        ),
      );
    }
  }

  Widget _buildBottomBar() {
    try {
      final result = _data!;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15, offset: const Offset(0, -5)),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Score',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: _currentTotalScore.toStringAsFixed(_currentTotalScore % 1 == 0 ? 0 : 1),
                            style: const TextStyle(color: Color(0xFFA855F7), fontSize: 24, fontWeight: FontWeight.w900),
                          ),
                          TextSpan(
                            text: ' / ${result['total_points']}',
                            style: TextStyle(color: Colors.grey[400], fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: _submitGrades,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle_outline_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Submit Grade', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}

class _AnswerCard extends StatelessWidget {
  final dynamic answer;
  final int index;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final double Function(dynamic) safeToDouble;

  final bool isTimeout;
 
  const _AnswerCard({
    required this.answer,
    required this.index,
    required this.controller,
    required this.onChanged,
    required this.safeToDouble,
    required this.isTimeout,
  });

  @override
  Widget build(BuildContext context) {
    if (answer == null || answer is! Map) {
      return const SizedBox.shrink();
    }
    
    // SAFE PARSING
    final maxPts = safeToDouble(answer['max_points'] ?? answer['points']);
    final currentAwardedPts = double.tryParse(controller.text) ?? 0.0;
    final isShortAnswer = answer['question_type'] == 'short_answer';

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 400 + (index * 100)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 28),
        decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF64748B).withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: const Color(0xFFA855F7).withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Question Name and Points
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QUESTION $index',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFA855F7),
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          answer['question_text'] ?? '',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            letterSpacing: -0.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFA855F7).withValues(alpha: 0.1),
                          const Color(0xFFEC4899).withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFA855F7).withValues(alpha: 0.1)),
                    ),
                    child: Text(
                      '${currentAwardedPts.toStringAsFixed(currentAwardedPts % 1 == 0 ? 0 : 1)} / ${maxPts.toStringAsFixed(maxPts % 1 == 0 ? 0 : 1)} pts',
                      style: const TextStyle(
                        color: Color(0xFFA855F7),
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildComparison(context),
                  
                  if (isShortAnswer) ...[
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        const Icon(Icons.edit_note_rounded, color: Color(0xFF64748B), size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'Award Points',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      onChanged: (val) {
                        double entered = double.tryParse(val) ?? 0.0;
                        if (entered > maxPts) {
                          // Automatic Clamping for Logic
                          controller.text = maxPts.toStringAsFixed(maxPts % 1 == 0 ? 0 : 1);
                          controller.selection = TextSelection.fromPosition(
                            TextPosition(offset: controller.text.length),
                          );
                          onChanged(controller.text);
                        } else {
                          onChanged(val);
                        }
                      },
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter score (0 - $maxPts)',
                        hintStyle: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.w500),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        prefixIcon: const Icon(Icons.add_task_rounded, color: Color(0xFFA855F7), size: 20),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: Color(0xFFA855F7), width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildComparison(BuildContext context) {
    final studentAns = answer['answer'] ?? answer['student_answer'];
    final correctAns = answer['correct_answer_text'] ?? answer['correct_answer'];
    final isShortAnswer = answer['question_type'] == 'short_answer';
    final isCorrect = answer['is_correct']; 
    
    Color statusColor;
    IconData statusIcon;
    String labelText = 'STUDENT ANSWER';
    
    if (isCorrect == true) {
      statusColor = const Color(0xFF10B981);
      statusIcon = Icons.check_circle_rounded;
    } else if (isCorrect == false) {
      statusColor = const Color(0xFFEF4444);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = const Color(0xFFF59E0B);
      statusIcon = Icons.help_rounded; 
      labelText = 'PENDING REVIEW';
    }

    return Column(
      children: [
        _buildCompareBox(labelText, studentAns, statusColor, statusIcon),
        if (!isShortAnswer) ...[
          const SizedBox(height: 16),
          _buildCompareBox('CORRECT ANSWER (KEY)', correctAns, const Color(0xFF6366F1), Icons.verified_user_rounded),
        ],
      ],
    );
  }

  Widget _buildCompareBox(String label, dynamic value, Color color, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.1), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  (() {
                    final val = value?.toString() ?? '';
                    if (val.isEmpty || val == 'null') {
                      return isTimeout ? 'Not Answered (Time Ended)' : 'Not Answered';
                    }
                    return val;
                  })(),
                  style: TextStyle(
                    fontSize: 16, 
                    fontWeight: FontWeight.w700, 
                    color: (value == null || value.toString().isEmpty) 
                      ? const Color(0xFFEF4444) 
                      : const Color(0xFF1E293B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
