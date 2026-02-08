import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/landing_screen.dart';
import 'student_provider.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentState = ref.watch(studentProvider);
    final result = studentState.finalResult;

    if (studentState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (result == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No result data found.'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LandingScreen()),
                  (route) => false,
                ),
                child: const Text('Return to Home'),
              ),
            ],
          ),
        ),
      );
    }

    final score = double.tryParse(result['score']?.toString() ?? '0') ?? 0;
    final totalPoints = double.tryParse(result['total_points']?.toString() ?? '0') ?? 0;
    final correctAnswers = int.tryParse(result['correct_answers']?.toString() ?? '0') ?? 0;
    final totalQuestions = int.tryParse(result['total_questions']?.toString() ?? '0') ?? 0;
    final timeTaken = int.tryParse(result['time_taken_seconds']?.toString() ?? '0') ?? 0;
    final isTimeout = result['is_timeout'] == true;
    final rank = result['rank'] ?? 0;
    final answersDetail = (result['answers_detail'] as List?) ?? [];
    
    // Defensive: check for null a
    final pendingCount = answersDetail.where((a) => a != null && a is Map && a['is_correct'] == null).length;
    // Fix: Incorrect should not include pending
    final incorrectCount = totalQuestions - correctAnswers - pendingCount;
    
    // Calculate percentage for grade
    final percentage = totalPoints > 0 ? (score / totalPoints * 100) : 0;
    String grade = 'F';
    if (percentage >= 90) {
      grade = 'A';
    } else if (percentage >= 80) {
      grade = 'B';
    } else if (percentage >= 70) {
      grade = 'C';
    } else if (percentage >= 60) {
      grade = 'D';
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Premium Purple/Pink Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 20,
                bottom: 40,
                left: 20,
                right: 20,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x301E88E5),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: const Icon(Icons.emoji_events_rounded, size: 48, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Quiz Completed!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    score.toStringAsFixed(0),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -2,
                    ),
                  ),
                  Text(
                    'out of ${totalPoints.toStringAsFixed(0)} points',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildHeaderChip(grade, Colors.white, const Color(0xFF1E88E5)),
                      const SizedBox(width: 12),
                      _buildHeaderChip('${percentage.toStringAsFixed(0)}%', Colors.white.withValues(alpha: 0.2), Colors.white),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. Stats Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.3, // Taller cards to fix overflow
                    children: [
                      _buildInfoCard(
                        icon: Icons.check_circle_outline,
                        iconColor: const Color(0xFF10B981),
                        value: '$correctAnswers',
                        label: 'Correct',
                      ),
                      _buildInfoCard(
                        icon: Icons.cancel_outlined,
                        iconColor: const Color(0xFFEF4444),
                        value: '$incorrectCount',
                        label: 'Incorrect',
                      ),
                      _buildInfoCard(
                        icon: Icons.access_time_rounded,
                        iconColor: const Color(0xFF1E88E5),
                        value: _formatTime(timeTaken),
                        label: 'Time Taken',
                      ),
                      _buildInfoCard(
                        icon: Icons.leaderboard_outlined,
                        iconColor: const Color(0xFF1565C0),
                        value: '#$rank',
                        label: 'Your Rank',
                      ),
                    ],
                  ),
                  
                  // Show pending count alert if any
                  if (pendingCount > 0) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFBBF24)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Color(0xFFD97706)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$pendingCount answer(s) are pending review. Your score may update later.',
                              style: const TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // 3. Congratulation Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🎉 ', style: TextStyle(fontSize: 20)),
                        Expanded(
                          child: Text(
                            percentage >= 50 
                                ? 'Congratulations! You passed the quiz.'
                                : 'Keep practicing! You can do better.',
                            style: TextStyle(
                              color: const Color(0xFF065F46),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                  const Text(
                    'Answer Review',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Answer Review List
                  ...answersDetail.map((answer) => _buildAnswerReviewCard(answer, isTimeout)),

                  const SizedBox(height: 32),
                  
                  // 5. Back Button
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () {
                         // Reset state before leaving to prevent auto-redirect loop
                         ref.read(studentProvider.notifier).reset();
                         Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (context) => const LandingScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E88E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 4,
                        shadowColor: const Color(0xFF1E88E5).withValues(alpha: 0.3),
                      ),
                      child: const Text(
                        'Back to Dashboard',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderChip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03), // ignore: deprecated_member_use
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1), // ignore: deprecated_member_use
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerReviewCard(dynamic answer, bool isTimeout) {
    if (answer == null || answer is! Map) return const SizedBox.shrink();
    
    // is_correct can be true, false, or null (pending)
    final isCorrect = answer['is_correct']; 
    
    // Determine status properties
    Color borderColor;
    Color bgColor;
    IconData icon;
    Color iconColor;
    String statusText;

    if (isCorrect == true) {
      borderColor = const Color(0xFF34D399); // Green
      bgColor = const Color(0xFFECFDF5);
      icon = Icons.check_circle_outline;
      iconColor = const Color(0xFF10B981);
      statusText = 'Correct';
    } else if (isCorrect == false) {
      borderColor = const Color(0xFFF87171); // Red
      bgColor = const Color(0xFFFEF2F2);
      icon = Icons.cancel_outlined;
      iconColor = const Color(0xFFEF4444);
      statusText = 'Incorrect';
    } else {
      // Pending state (null)
      borderColor = const Color(0xFFFBBF24); // Amber
      bgColor = const Color(0xFFFFFBEB);
      icon = Icons.hourglass_top_rounded;
      iconColor = const Color(0xFFF59E0B);
      
      final bool isSkipped = answer['user_answer'] == null || answer['user_answer'].toString().isEmpty || answer['user_answer'] == 'Skipped';
      if (isSkipped && isTimeout) {
        statusText = 'Not Answered (Time Ended)';
        borderColor = const Color(0xFF64748B); // Slate
        bgColor = const Color(0xFFF8FAFC);
        icon = Icons.timer_off_rounded;
        iconColor = const Color(0xFF64748B);
      } else {
        statusText = 'Pending Review';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withOpacity(0.5), width: 1), // ignore: deprecated_member_use
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      answer['question_text'] ?? 'Unknown Question',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusText.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: iconColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                    children: [
                      const TextSpan(text: 'Your answer: '),
                      TextSpan(
                        text: (answer['user_answer'] == null || answer['user_answer'].toString().isEmpty) 
                            ? 'Not Answered' 
                            : '${answer['user_answer']}',
                        style: TextStyle(
                          color: isCorrect == true 
                              ? const Color(0xFF059669) 
                              : (isCorrect == false ? const Color(0xFFDC2626) : const Color(0xFFD97706)),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Only show correct answer if decided (false) to avoid spoilers or confusion
                // If it's correct (true), showing it is fine too, but usually key is to show correct if user got it wrong.
                // If pending (null), HIDE correct answer.
                if (isCorrect == false) ...[
                  const SizedBox(height: 4),
                  RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                    children: [
                      const TextSpan(text: 'Correct answer: '),
                      TextSpan(
                        text: '${answer['correct_answer']}',
                        style: const TextStyle(
                          color: Color(0xFF059669),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                ] else if (isCorrect == null) ...[
                   const SizedBox(height: 4),
                   const Text(
                     'Your grading is pending teacher review.',
                     style: TextStyle(
                       fontSize: 12,
                       fontStyle: FontStyle.italic,
                       color: Color(0xFF9CA3AF),
                     ),
                   ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
